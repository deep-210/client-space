// Database utility functions for PostgreSQL with RLS support
// This module provides helper functions for working with the database schema

import { Pool, PoolClient, QueryResult, QueryResultRow } from 'pg';

export interface DatabaseConfig {
  host: string;
  port: number;
  database: string;
  user: string;
  password: string;
  ssl?: boolean;
}

export interface WorkspaceMember {
  id: string;
  user_id: string;
  workspace_id: string;
  role: 'owner' | 'admin' | 'member' | 'guest';
  invited_by?: string;
  status: 'invited' | 'active' | 'disabled';
  created_at: Date;
}

export interface TaskWithDetails {
  id: string;
  workspace_id: string;
  list_id: string;
  title: string;
  description?: string;
  status: 'todo' | 'in_progress' | 'done' | 'archived';
  priority: number;
  due_at?: Date;
  created_by: string;
  last_edited_by?: string;
  created_at: Date;
  updated_at: Date;
  // Joined fields
  list_name?: string;
  creator_name?: string;
  assignee_name?: string;
  subtask_count?: number;
  comment_count?: number;
}

export interface NotificationWithDetails {
  id: string;
  user_id: string;
  workspace_id?: string;
  type: 'task_assigned' | 'comment' | 'mention' | 'due_soon';
  payload: Record<string, unknown>;
  is_read: boolean;
  created_at: Date;
  workspace_name?: string;
}

export class DatabaseManager {
  private pool: Pool;

  constructor(config: DatabaseConfig) {
    this.pool = new Pool({
      host: config.host,
      port: config.port,
      database: config.database,
      user: config.user,
      password: config.password,
      ssl: config.ssl ? { rejectUnauthorized: false } : undefined,
      max: 20, // Maximum number of clients in the pool
      idleTimeoutMillis: 30000,
      connectionTimeoutMillis: 2000,
    });

    // Handle pool errors
    this.pool.on('error', (err) => {
      console.error('Unexpected error on idle client', err);
      process.exit(-1);
    });
  }

  /**
   * Get a database client with RLS context set for a specific user
   */
  async getClientForUser(userId: string): Promise<PoolClient> {
    const client = await this.pool.connect();
    
    try {
      // Set the RLS context for this user
      await client.query('SET app.current_user_id = $1', [userId]);
      return client;
    } catch (error) {
      client.release();
      throw error;
    }
  }

  /**
   * Execute a query with RLS context for a specific user
   */
  async queryAsUser<T extends QueryResultRow = QueryResultRow>(
    userId: string, 
    query: string, 
    params?: unknown[]
  ): Promise<QueryResult<T>> {
    const client = await this.getClientForUser(userId);
    try {
      const result = await client.query<T>(query, params);
      return result;
    } finally {
      client.release();
    }
  }

  /**
   * Execute a transaction with RLS context
   */
  async transactionAsUser<T>(
    userId: string,
    callback: (client: PoolClient) => Promise<T>
  ): Promise<T> {
    const client = await this.getClientForUser(userId);
    
    try {
      await client.query('BEGIN');
      const result = await callback(client);
      await client.query('COMMIT');
      return result;
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  /**
   * Get workspace members with their user information
   */
  async getWorkspaceMembers(userId: string, workspaceId: string): Promise<WorkspaceMember[]> {
    const result = await this.queryAsUser<WorkspaceMember>(
      userId,
      `
      SELECT 
        m.*,
        u.full_name as user_name,
        u.email as user_email
      FROM members m
      JOIN users u ON m.user_id = u.id
      WHERE m.workspace_id = $1 AND m.status = 'active'
      ORDER BY 
        CASE m.role 
          WHEN 'owner' THEN 1 
          WHEN 'admin' THEN 2 
          WHEN 'member' THEN 3 
          WHEN 'guest' THEN 4 
        END,
        u.full_name
      `,
      [workspaceId]
    );

    return result.rows;
  }

  /**
   * Get tasks for a workspace with filtering and sorting
   */
  async getTasks(
    userId: string,
    workspaceId: string,
    options: {
      listId?: string;
      status?: string;
      priority?: number;
      assigneeId?: string;
      limit?: number;
      offset?: number;
      orderBy?: 'priority' | 'due_at' | 'created_at' | 'updated_at';
      orderDirection?: 'ASC' | 'DESC';
    } = {}
  ): Promise<TaskWithDetails[]> {
    const {
      listId,
      status,
      priority,
      assigneeId,
      limit = 50,
      offset = 0,
      orderBy = 'priority',
      orderDirection = 'DESC'
    } = options;

    const params: unknown[] = [workspaceId];
    let whereClause = 'WHERE t.workspace_id = $1';

    if (listId) {
      params.push(listId);
      whereClause += ` AND t.list_id = $${params.length}`;
    }

    if (status) {
      params.push(status);
      whereClause += ` AND t.status = $${params.length}`;
    }

    if (priority !== undefined) {
      params.push(priority);
      whereClause += ` AND t.priority = $${params.length}`;
    }

    if (assigneeId) {
      params.push(assigneeId);
      whereClause += ` AND EXISTS (
        SELECT 1 FROM task_assignments ta 
        WHERE ta.task_id = t.id AND ta.user_id = $${params.length}
      )`;
    }

    // Add ORDER BY clause with proper column names
    const orderByColumn = orderBy === 'due_at' ? 't.due_at' : 
                         orderBy === 'created_at' ? 't.created_at' :
                         orderBy === 'updated_at' ? 't.updated_at' : 't.priority';

    params.push(limit);
    params.push(offset);

    const result = await this.queryAsUser<TaskWithDetails>(
      userId,
      `
      SELECT 
        t.*,
        l.name as list_name,
        creator.full_name as creator_name,
        assignee.full_name as assignee_name,
        (
          SELECT COUNT(*) 
          FROM subtasks st 
          WHERE st.task_id = t.id
        ) as subtask_count,
        (
          SELECT COUNT(*) 
          FROM comments c 
          WHERE c.task_id = t.id
        ) as comment_count
      FROM tasks t
      JOIN lists l ON t.list_id = l.id
      JOIN users creator ON t.created_by = creator.id
      LEFT JOIN task_assignments ta ON t.id = ta.task_id
      LEFT JOIN users assignee ON ta.user_id = assignee.id
      ${whereClause}
      ORDER BY ${orderByColumn} ${orderDirection}, t.created_at DESC
      LIMIT $${params.length - 1} OFFSET $${params.length}
      `,
      params
    );

    return result.rows;
  }

  /**
   * Get user notifications with filtering
   */
  async getNotifications(
    userId: string,
    options: {
      workspaceId?: string;
      type?: string;
      isRead?: boolean;
      limit?: number;
      offset?: number;
    } = {}
  ): Promise<NotificationWithDetails[]> {
    const { workspaceId, type, isRead, limit = 20, offset = 0 } = options;
    
    const params: unknown[] = [userId];
    let whereClause = 'WHERE n.user_id = $1';

    if (workspaceId) {
      params.push(workspaceId);
      whereClause += ` AND n.workspace_id = $${params.length}`;
    }

    if (type) {
      params.push(type);
      whereClause += ` AND n.type = $${params.length}`;
    }

    if (isRead !== undefined) {
      params.push(isRead);
      whereClause += ` AND n.is_read = $${params.length}`;
    }

    params.push(limit);
    params.push(offset);

    const result = await this.queryAsUser<NotificationWithDetails>(
      userId,
      `
      SELECT 
        n.*,
        w.name as workspace_name
      FROM notifications n
      LEFT JOIN workspaces w ON n.workspace_id = w.id
      ${whereClause}
      ORDER BY n.created_at DESC
      LIMIT $${params.length - 1} OFFSET $${params.length}
      `,
      params
    );

    return result.rows;
  }

  /**
   * Create a task with automatic workspace validation
   */
  async createTask(
    userId: string,
    taskData: {
      workspaceId: string;
      listId: string;
      title: string;
      description?: string;
      status?: 'todo' | 'in_progress' | 'done' | 'archived';
      priority?: number;
      dueAt?: Date;
      assigneeId?: string;
    }
  ): Promise<TaskWithDetails> {
    return this.transactionAsUser(userId, async (client) => {
      // Insert the task
      const taskResult = await client.query<TaskWithDetails>(
        `
        INSERT INTO tasks (
          workspace_id, list_id, title, description, status, priority, 
          due_at, created_by, last_edited_by
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $8)
        RETURNING *
        `,
        [
          taskData.workspaceId,
          taskData.listId,
          taskData.title,
          taskData.description,
          taskData.status || 'todo',
          taskData.priority || 3,
          taskData.dueAt,
          userId
        ]
      );

      const newTask = taskResult.rows[0];

      // Assign task if assignee specified
      if (taskData.assigneeId) {
        await client.query(
          'INSERT INTO task_assignments (task_id, user_id) VALUES ($1, $2)',
          [newTask.id, taskData.assigneeId]
        );

        // Create notification for assignee
        await client.query(
          `
          INSERT INTO notifications (user_id, workspace_id, type, payload)
          VALUES ($1, $2, 'task_assigned', $3)
          `,
          [
            taskData.assigneeId,
            taskData.workspaceId,
            JSON.stringify({
              task_id: newTask.id,
              task_title: newTask.title,
              assigned_by: userId
            })
          ]
        );
      }

      return newTask;
    });
  }

  /**
   * Mark notifications as read
   */
  async markNotificationsAsRead(
    userId: string,
    notificationIds: string[]
  ): Promise<void> {
    if (notificationIds.length === 0) return;

    await this.queryAsUser(
      userId,
      `
      UPDATE notifications 
      SET is_read = true 
      WHERE user_id = $1 AND id = ANY($2)
      `,
      [userId, notificationIds]
    );
  }

  /**
   * Get workspace statistics
   */
  async getWorkspaceStats(userId: string, workspaceId: string) {
    const result = await this.queryAsUser(
      userId,
      `
      SELECT 
        COUNT(CASE WHEN t.status = 'todo' THEN 1 END) as todo_tasks,
        COUNT(CASE WHEN t.status = 'in_progress' THEN 1 END) as in_progress_tasks,
        COUNT(CASE WHEN t.status = 'done' THEN 1 END) as done_tasks,
        COUNT(CASE WHEN t.due_at < NOW() AND t.status != 'done' THEN 1 END) as overdue_tasks,
        COUNT(CASE WHEN t.due_at BETWEEN NOW() AND NOW() + INTERVAL '7 days' 
                   AND t.status != 'done' THEN 1 END) as due_soon_tasks,
        COUNT(DISTINCT m.user_id) as member_count
      FROM workspaces w
      LEFT JOIN tasks t ON w.id = t.workspace_id
      LEFT JOIN members m ON w.id = m.workspace_id AND m.status = 'active'
      WHERE w.id = $1
      GROUP BY w.id
      `,
      [workspaceId]
    );

    return result.rows[0];
  }

  /**
   * Check if user has specific role in workspace
   */
  async checkUserRole(userId: string, workspaceId: string, requiredRoles: string[]): Promise<boolean> {
    const result = await this.queryAsUser(
      userId,
      `
      SELECT 1 
      FROM members 
      WHERE user_id = $1 
        AND workspace_id = $2 
        AND role = ANY($3) 
        AND status = 'active'
      `,
      [userId, workspaceId, requiredRoles]
    );

    return result.rows.length > 0;
  }

  /**
   * Log an audit event
   */
  async logAuditEvent(
    actorId: string,
    workspaceId: string,
    action: string,
    resourceType: string,
    resourceId?: string,
    details?: Record<string, unknown>
  ): Promise<void> {
    // Note: This should typically be called with service-level access
    // not RLS-protected access, so we use a different approach
    const client = await this.pool.connect();
    try {
      await client.query(
        `
        INSERT INTO audit_logs (workspace_id, actor_id, action, resource_type, resource_id, details)
        VALUES ($1, $2, $3, $4, $5, $6)
        `,
        [workspaceId, actorId, action, resourceType, resourceId, details ? JSON.stringify(details) : null]
      );
    } finally {
      client.release();
    }
  }

  /**
   * Close the database pool
   */
  async close(): Promise<void> {
    await this.pool.end();
  }
}

// Utility functions for common database operations
export class QueryBuilder {
  /**
   * Build a task query with common filters
   */
  static buildTaskQuery(filters: {
    workspaceId?: string;
    listId?: string;
    status?: string;
    priority?: number;
    assigneeId?: string;
    dueFrom?: Date;
    dueTo?: Date;
    search?: string;
  }) {
    const conditions: string[] = [];
    const params: unknown[] = [];
    let paramCount = 0;

    if (filters.workspaceId) {
      paramCount++;
      conditions.push(`t.workspace_id = $${paramCount}`);
      params.push(filters.workspaceId);
    }

    if (filters.listId) {
      paramCount++;
      conditions.push(`t.list_id = $${paramCount}`);
      params.push(filters.listId);
    }

    if (filters.status) {
      paramCount++;
      conditions.push(`t.status = $${paramCount}`);
      params.push(filters.status);
    }

    if (filters.priority !== undefined) {
      paramCount++;
      conditions.push(`t.priority = $${paramCount}`);
      params.push(filters.priority);
    }

    if (filters.assigneeId) {
      paramCount++;
      conditions.push(`EXISTS (
        SELECT 1 FROM task_assignments ta 
        WHERE ta.task_id = t.id AND ta.user_id = $${paramCount}
      )`);
      params.push(filters.assigneeId);
    }

    if (filters.dueFrom) {
      paramCount++;
      conditions.push(`t.due_at >= $${paramCount}`);
      params.push(filters.dueFrom);
    }

    if (filters.dueTo) {
      paramCount++;
      conditions.push(`t.due_at <= $${paramCount}`);
      params.push(filters.dueTo);
    }

    if (filters.search) {
      paramCount++;
      conditions.push(`(t.title ILIKE $${paramCount} OR t.description ILIKE $${paramCount})`);
      params.push(`%${filters.search}%`);
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
    
    return {
      query: `
        SELECT t.*, l.name as list_name, creator.full_name as creator_name
        FROM tasks t
        JOIN lists l ON t.list_id = l.id
        JOIN users creator ON t.created_by = creator.id
        ${whereClause}
        ORDER BY t.priority DESC, t.created_at DESC
      `,
      params
    };
  }
}

// Export default database manager
export default DatabaseManager;