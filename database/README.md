# Database Schema and RLS Policies

This directory contains the complete PostgreSQL database schema for the multi-tenant SaaS task manager application.

## Quick Start

1. **Setup Database:**
   ```bash
   # Run the setup script
   ./database/setup.sh setup
   
   # Or manually:
   # 1. Create database
   createdb taskmanager
   
   # 2. Run migration
   psql -d taskmanager -f database/migrations/001_initial_schema.sql
   
   # 3. Load test data (optional)
   psql -d taskmanager -f database/seeds/001_test_data.sql
   ```

2. **Test RLS Policies:**
   ```bash
   psql -d taskmanager -f database/test_rls.sql
   ```

## Directory Structure

```
database/
├── migrations/
│   └── 001_initial_schema.sql      # Complete database schema with RLS
├── seeds/
│   └── 001_test_data.sql           # Test data for development
├── docs/
│   └── README.md                   # Detailed documentation
├── utils.ts                        # TypeScript utilities for database operations
├── test_rls.sql                    # RLS policy validation script
└── setup.sh                        # Database setup automation script
```

## Features

### ✅ Complete Schema
- **11 tables** with proper relationships
- **UUID primary keys** for all tables
- **Foreign key constraints** with appropriate CASCADE/SET NULL
- **Automatic timestamps** with triggers

### ✅ Row Level Security (RLS)
- **Multi-tenant isolation** by workspace_id
- **Role-based access control** (owner/admin/member/guest)
- **10 RLS-enabled tables** with comprehensive policies
- **User context management** via `app.current_user_id`

### ✅ Performance Optimization
- **20+ strategic indexes** on frequently queried columns
- **Composite indexes** for complex queries
- **Partitioned audit logs** by month for scalability

### ✅ Testing & Validation
- **Comprehensive test data** with 4 user roles
- **RLS policy validation** scripts
- **Performance testing** queries

### ✅ Application Integration
- **TypeScript utilities** for database operations
- **RLS context management** helpers
- **Common query patterns** optimized for the schema

## Core Tables

| Table | Purpose | Key Features |
|-------|---------|-------------|
| `users` | User accounts | Email verification, profile data |
| `workspaces` | Tenant boundaries | Plan management, seat allocation |
| `members` | Workspace membership | Role-based access control |
| `lists` | Task organization | Workspace-scoped lists |
| `tasks` | Main task entity | Status, priority, due dates |
| `subtasks` | Task breakdown | Hierarchical relationships |
| `task_assignments` | Task ownership | User-task relationships |
| `comments` | Task discussions | Author tracking, editing |
| `attachments` | File management | Storage paths, safety checks |
| `notifications` | User alerts | JSON payloads, read status |
| `audit_logs` | Security trail | Partitioned by date |

## Role-Based Access Control

```sql
-- Role hierarchy and permissions
owner:   Full workspace control (manage members, all data)
admin:   Data management + member management  
member:  Create/modify tasks and content
guest:   Read-only access
```

## Environment Variables

```bash
# Database configuration
DB_HOST=localhost
DB_PORT=5432
DB_NAME=taskmanager
DB_USER=postgres
DB_PASSWORD=your_password
```

## Example Usage

```typescript
import DatabaseManager from './database/utils';

// Initialize database manager
const db = new DatabaseManager({
  host: process.env.DB_HOST!,
  port: parseInt(process.env.DB_PORT!),
  database: process.env.DB_NAME!,
  user: process.env.DB_USER!,
  password: process.env.DB_PASSWORD!
});

// Get tasks for a user (automatically filtered by RLS)
const tasks = await db.getTasks(userId, workspaceId, {
  status: 'in_progress',
  priority: 4,
  orderBy: 'due_at'
});

// Create a new task with RLS validation
const newTask = await db.createTask(userId, {
  workspaceId,
  listId,
  title: 'New Feature',
  description: 'Implement user authentication',
  priority: 5,
  assigneeId: assigneeUserId
});
```

## Testing the Schema

The `test_rls.sql` script validates:

1. **User Profile Access** - Users can only see their own profile
2. **Workspace Isolation** - Cross-tenant data access prevention  
3. **Role-Based Permissions** - Different access levels by role
4. **Query Performance** - Index utilization and optimization
5. **Schema Integrity** - Foreign keys, constraints, and indexes

## Scaling Considerations

### Current Optimizations
- ✅ Strategic indexing for common queries
- ✅ Time-based partitioning for audit logs
- ✅ RLS policies for security and performance

### Future Enhancements
- 🔄 Read replica configuration
- 🔄 Connection pooling (PgBouncer)
- 🔄 Automated archival jobs
- 🔄 Advanced analytics with materialized views

## Documentation

For detailed information about:
- **Schema design decisions** → `database/docs/README.md`
- **RLS policy details** → See migration file comments
- **API integration examples** → `database/utils.ts`
- **Performance tuning** → `database/docs/README.md`

## Support

- **Setup Issues**: Check `database/setup.sh` logs
- **RLS Problems**: Run `database/test_rls.sql`
- **Performance**: Review index usage in `database/docs/README.md`

---

This database schema provides a solid, scalable foundation for a multi-tenant SaaS application with enterprise-grade security and performance features.