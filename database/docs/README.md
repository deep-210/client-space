# Database Schema Documentation

## Overview

This PostgreSQL database schema implements a multi-tenant SaaS task manager with Row Level Security (RLS) policies. The schema is designed for scalability, security, and performance.

## Architecture Principles

### Multi-Tenancy
- **Workspace-based tenancy**: All tenant-specific data is scoped by `workspace_id`
- **Row Level Security**: PostgreSQL RLS ensures data isolation between tenants
- **Role-based access control**: Four role levels (owner, admin, member, guest) with different permissions

### Security
- **Data isolation**: RLS policies prevent cross-tenant access
- **Audit trail**: Comprehensive audit logging with partitioned storage
- **Foreign key constraints**: Referential integrity with appropriate CASCADE/SET NULL actions

### Performance
- **Strategic indexing**: Indexes on frequently queried columns
- **Partitioning**: Time-based partitioning for audit logs
- **Optimized queries**: Query patterns designed to leverage indexes

## Schema Tables

### Core Tables

| Table | Purpose | Key Relationships |
|-------|---------|-------------------|
| `users` | User accounts and profiles | 1:N with members, tasks, comments |
| `workspaces` | Tenant boundaries | 1:N with all workspace-scoped tables |
| `members` | Workspace membership + RBAC | N:1 with users and workspaces |
| `lists` | Task lists within workspaces | N:1 with workspaces |
| `tasks` | Main task entity | N:1 with lists and workspaces |
| `subtasks` | Hierarchical task breakdown | N:1 with tasks |
| `task_assignments` | Task ownership | N:1 with tasks and users |
| `comments` | Task discussions | N:1 with tasks and users |
| `attachments` | File management | N:1 with tasks and workspaces |
| `notifications` | User notifications | N:1 with users and workspaces |
| `audit_logs` | Security/compliance audit | N:1 with workspaces (partitioned) |

### Role-Based Access Control

```sql
-- Role hierarchy and permissions
owner:   Full workspace control (manage members, all data)
admin:   Data management + member management
member:  Create/modify tasks and content
guest:   Read-only access
```

## Row Level Security (RLS) Implementation

### RLS Setting Pattern
```sql
-- Enable RLS on all tenant tables
ALTER TABLE table_name ENABLE ROW LEVEL SECURITY;

-- Set current user context
SET app.current_user_id = 'user-uuid-here';

-- Query data (automatically filtered by RLS)
SELECT * FROM tasks WHERE workspace_id = 'workspace-uuid-here';
-- Returns only tasks user has access to
```

### RLS Policy Categories

1. **User Profile Policies**
   - Users can only view/modify their own profile
   - `users` table policies

2. **Workspace Access Policies**
   - Members can view workspaces they belong to
   - Owners/Admins can modify workspace settings
   - `workspaces` and `members` table policies

3. **Content Access Policies**
   - Members can access content in their workspaces
   - Permissions vary by role level
   - `lists`, `tasks`, `comments`, `attachments` policies

4. **Administrative Policies**
   - Service-level access for system operations
   - `notifications`, `audit_logs` policies

## Indexing Strategy

### Performance-Critical Indexes

```sql
-- Workspace filtering (most common query pattern)
CREATE INDEX idx_tasks_workspace_id ON tasks(workspace_id);
CREATE INDEX idx_lists_workspace_id ON lists(workspace_id);

-- Status and priority filtering
CREATE INDEX idx_tasks_status ON tasks(status);
CREATE INDEX idx_tasks_priority ON tasks(priority);
CREATE INDEX idx_tasks_workspace_status ON tasks(workspace_id, status);

-- Due date queries
CREATE INDEX idx_tasks_due_at ON tasks(due_at);
CREATE INDEX idx_tasks_workspace_due_at ON tasks(workspace_id, due_at);

-- User activity tracking
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, is_read);
CREATE INDEX idx_audit_logs_workspace_created ON audit_logs(workspace_id, created_at);
```

### Query Optimization Patterns

```sql
-- Efficient workspace + status filtering
SELECT * FROM tasks 
WHERE workspace_id = ? 
  AND status = 'in_progress'
ORDER BY priority DESC, due_at;

-- Efficient user notifications
SELECT * FROM notifications 
WHERE user_id = ? 
  AND is_read = false
ORDER BY created_at DESC;
```

## Scaling Considerations

### 1. Database Scaling

#### Read Replicas
```sql
-- Configure read replicas for heavy read workloads
-- Route analytics queries to replicas
-- Keep writes on primary
```

#### Connection Pooling
```sql
-- Use PgBouncer or similar for connection management
-- Typical pool sizes: 25-100 connections per instance
-- Monitor connection usage and adjust accordingly
```

### 2. Partitioning Strategy

#### Audit Logs (Already Implemented)
```sql
-- Time-based partitioning for audit_logs
-- Monthly partitions for data management
CREATE TABLE audit_logs_2024_04 PARTITION OF audit_logs
    FOR VALUES FROM ('2024-04-01') TO ('2024-05-01');

-- Automate partition creation
SELECT create_next_monthly_partition();
```

#### Potential Future Partitioning
```sql
-- Consider partitioning tasks table by workspace_id for very large workspaces
-- Or by created_at for time-based archiving
-- Only implement if query performance degrades significantly
```

### 3. Archiving Strategy

#### Data Lifecycle Management
```sql
-- Archive old audit logs (keep 2 years)
DELETE FROM audit_logs 
WHERE created_at < NOW() - INTERVAL '2 years';

-- Archive completed tasks older than 1 year
-- (Keep active and recently completed tasks)
```

#### Archival Tables
```sql
-- Create archival tables for historical data
CREATE TABLE tasks_archive (LIKE tasks INCLUDING ALL);
CREATE TABLE audit_logs_archive (LIKE audit_logs INCLUDING ALL);

-- Automated archival jobs
SELECT archive_old_data();
```

### 4. Monitoring and Maintenance

#### Key Metrics to Track
```sql
-- Table sizes and growth
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- Index usage statistics
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
ORDER BY idx_scan DESC;

-- RLS policy effectiveness
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM tasks WHERE workspace_id = 'xxx';
```

#### Maintenance Tasks
```sql
-- Regular maintenance routine
VACUUM ANALYZE;                    -- Update table statistics
REINDEX INDEXCONCURRENTLY idx_...; -- Rebuild fragmented indexes
SELECT create_monthly_partition(); -- Create audit log partitions
```

## Migration and Deployment

### 1. Initial Setup
```bash
# Run migrations
psql -h localhost -U postgres -d taskmanager -f database/migrations/001_initial_schema.sql

# Load test data
psql -h localhost -U postgres -d taskmanager -f database/seeds/001_test_data.sql
```

### 2. Application Integration

#### Setting User Context
```typescript
// TypeScript example
import { Pool } from 'pg';

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
});

async function queryAsUser(userId: string, query: string, params?: any[]) {
  const client = await pool.connect();
  try {
    // Set RLS context
    await client.query('SET app.current_user_id = $1', [userId]);
    
    // Execute query (automatically filtered by RLS)
    const result = await client.query(query, params);
    return result.rows;
  } finally {
    client.release();
  }
}

// Usage
const tasks = await queryAsUser(userId, 'SELECT * FROM tasks WHERE list_id = $1', [listId]);
```

#### Transaction Management
```typescript
async function createTaskWithAssignment(userId: string, taskData: any) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('SET app.current_user_id = $1', [userId]);
    
    // Create task (RLS policies apply)
    const taskResult = await client.query(
      'INSERT INTO tasks (workspace_id, list_id, title, created_by) VALUES ($1, $2, $3, $4) RETURNING id',
      [taskData.workspaceId, taskData.listId, taskData.title, userId]
    );
    
    // Assign task (RLS policies apply)
    await client.query(
      'INSERT INTO task_assignments (task_id, user_id) VALUES ($1, $2)',
      [taskResult.rows[0].id, taskData.assigneeId]
    );
    
    await client.query('COMMIT');
    return taskResult.rows[0];
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
```

### 3. Testing RLS Policies

#### Test Queries
```sql
-- Test as different users
SET app.current_user_id = '11111111-1111-1111-1111-111111111111'; -- Owner
SELECT * FROM tasks; -- Should see all tasks in workspace

SET app.current_user_id = '44444444-4444-4444-4444-444444444444'; -- Guest
SELECT * FROM tasks; -- Should see read-only data

-- Verify no cross-tenant access
SET app.current_user_id = 'user-from-other-workspace';
SELECT * FROM tasks; -- Should return empty result
```

## Security Best Practices

### 1. Application-Level Security
- Always set `app.current_user_id` before database queries
- Use parameterized queries to prevent SQL injection
- Validate user permissions at application level before database operations

### 2. Database Security
- Use dedicated service role for migrations and admin tasks
- Regular security updates for PostgreSQL
- Monitor audit logs for suspicious activity

### 3. Data Protection
- Encrypt sensitive data at rest
- Use SSL for database connections
- Regular backups with encryption

## Troubleshooting

### Common Issues

#### RLS Policy Blocking Access
```sql
-- Check current user context
SHOW app.current_user_id;

-- Test policy with specific user
SET app.current_user_id = 'user-uuid-here';
EXPLAIN (ANALYZE) SELECT * FROM table_name;

-- Temporarily disable RLS for testing (NEVER in production)
ALTER TABLE table_name DISABLE ROW LEVEL SECURITY;
```

#### Performance Issues
```sql
-- Check for missing indexes
SELECT query, calls, total_time, mean_time 
FROM pg_stat_statements 
ORDER BY mean_time DESC 
LIMIT 10;

-- Analyze query plans
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM tasks WHERE workspace_id = 'xxx';
```

## Future Enhancements

### Potential Improvements
1. **GraphQL schema generation** for API layer
2. **Real-time subscriptions** using PostgreSQL LISTEN/NOTIFY
3. **Advanced analytics** with materialized views
4. **Machine learning** integration for task predictions
5. **Multi-region replication** for global deployment

### Schema Evolution
- Use migration tools like `node-pg-migrate` or `Knex.js`
- Maintain backward compatibility
- Version control for schema changes
- Automated testing for migration scripts

---

This schema provides a solid foundation for a scalable, secure multi-tenant SaaS application. Regular monitoring, maintenance, and performance optimization will ensure optimal performance as the application grows.