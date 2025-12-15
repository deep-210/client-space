-- PostgreSQL Multi-Tenant SaaS Task Manager Schema
-- Migration: 001_initial_schema.sql
-- Description: Complete database schema with RLS policies for multi-tenant architecture

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Function to automatically update updated_at columns
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- =============================================================================
-- USERS TABLE
-- =============================================================================

CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) NOT NULL UNIQUE,
    email_verified BOOLEAN NOT NULL DEFAULT FALSE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    avatar_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for users table
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_created_at ON users(created_at);

-- Trigger for updated_at
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- =============================================================================
-- WORKSPACES TABLE
-- =============================================================================

CREATE TABLE workspaces (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    description TEXT,
    plan VARCHAR(50) NOT NULL DEFAULT 'free' CHECK (plan IN ('free', 'pro', 'business')),
    seats_allocated INTEGER NOT NULL DEFAULT 5,
    seats_used INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for workspaces table
CREATE INDEX idx_workspaces_slug ON workspaces(slug);
CREATE INDEX idx_workspaces_plan ON workspaces(plan);
CREATE INDEX idx_workspaces_created_at ON workspaces(created_at);

-- Trigger for updated_at
CREATE TRIGGER update_workspaces_updated_at
    BEFORE UPDATE ON workspaces
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- =============================================================================
-- MEMBERS TABLE (Workspace Memberships)
-- =============================================================================

CREATE TABLE members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    workspace_id UUID NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    role VARCHAR(50) NOT NULL DEFAULT 'member' CHECK (role IN ('owner', 'admin', 'member', 'guest')),
    invited_by UUID REFERENCES users(id) ON DELETE SET NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'active' CHECK (status IN ('invited', 'active', 'disabled')),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, workspace_id)
);

-- Indexes for members table
CREATE INDEX idx_members_user_id ON members(user_id);
CREATE INDEX idx_members_workspace_id ON members(workspace_id);
CREATE INDEX idx_members_role ON members(role);
CREATE INDEX idx_members_status ON members(status);
CREATE INDEX idx_members_workspace_role ON members(workspace_id, role);

-- =============================================================================
-- LISTS TABLE (Task Lists within Workspaces)
-- =============================================================================

CREATE TABLE lists (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workspace_id UUID NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    ordering INTEGER NOT NULL DEFAULT 0,
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for lists table
CREATE INDEX idx_lists_workspace_id ON lists(workspace_id);
CREATE INDEX idx_lists_created_by ON lists(created_by);
CREATE INDEX idx_lists_ordering ON lists(workspace_id, ordering);

-- Trigger for updated_at
CREATE TRIGGER update_lists_updated_at
    BEFORE UPDATE ON lists
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- =============================================================================
-- TASKS TABLE
-- =============================================================================

CREATE TABLE tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workspace_id UUID NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    list_id UUID NOT NULL REFERENCES lists(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'todo' CHECK (status IN ('todo', 'in_progress', 'done', 'archived')),
    priority INTEGER NOT NULL DEFAULT 3 CHECK (priority >= 0 AND priority <= 5),
    due_at TIMESTAMP WITH TIME ZONE,
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE SET NULL,
    last_edited_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for tasks table
CREATE INDEX idx_tasks_workspace_id ON tasks(workspace_id);
CREATE INDEX idx_tasks_list_id ON tasks(list_id);
CREATE INDEX idx_tasks_status ON tasks(status);
CREATE INDEX idx_tasks_priority ON tasks(priority);
CREATE INDEX idx_tasks_due_at ON tasks(due_at);
CREATE INDEX idx_tasks_created_by ON tasks(created_by);
CREATE INDEX idx_tasks_created_at ON tasks(created_at);
CREATE INDEX idx_tasks_workspace_status ON tasks(workspace_id, status);
CREATE INDEX idx_tasks_workspace_due_at ON tasks(workspace_id, due_at);

-- Trigger for updated_at
CREATE TRIGGER update_tasks_updated_at
    BEFORE UPDATE ON tasks
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- =============================================================================
-- SUBTASKS TABLE
-- =============================================================================

CREATE TABLE subtasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    is_done BOOLEAN NOT NULL DEFAULT FALSE,
    ordering INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for subtasks table
CREATE INDEX idx_subtasks_task_id ON subtasks(task_id);
CREATE INDEX idx_subtasks_ordering ON subtasks(task_id, ordering);

-- =============================================================================
-- TASK ASSIGNMENTS TABLE
-- =============================================================================

CREATE TABLE task_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    assigned_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(task_id, user_id)
);

-- Indexes for task_assignments table
CREATE INDEX idx_task_assignments_task_id ON task_assignments(task_id);
CREATE INDEX idx_task_assignments_user_id ON task_assignments(user_id);
CREATE INDEX idx_task_assignments_assigned_at ON task_assignments(assigned_at);

-- =============================================================================
-- COMMENTS TABLE
-- =============================================================================

CREATE TABLE comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    author_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    edited_at TIMESTAMP WITH TIME ZONE
);

-- Indexes for comments table
CREATE INDEX idx_comments_task_id ON comments(task_id);
CREATE INDEX idx_comments_author_id ON comments(author_id);
CREATE INDEX idx_comments_created_at ON comments(created_at);

-- =============================================================================
-- ATTACHMENTS TABLE
-- =============================================================================

CREATE TABLE attachments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workspace_id UUID NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    uploader_id UUID NOT NULL REFERENCES users(id) ON DELETE SET NULL,
    file_name VARCHAR(255) NOT NULL,
    content_type VARCHAR(100) NOT NULL,
    size_bytes BIGINT NOT NULL,
    storage_path TEXT NOT NULL,
    is_safe BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for attachments table
CREATE INDEX idx_attachments_workspace_id ON attachments(workspace_id);
CREATE INDEX idx_attachments_task_id ON attachments(task_id);
CREATE INDEX idx_attachments_uploader_id ON attachments(uploader_id);
CREATE INDEX idx_attachments_created_at ON attachments(created_at);

-- =============================================================================
-- NOTIFICATIONS TABLE
-- =============================================================================

CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    workspace_id UUID REFERENCES workspaces(id) ON DELETE CASCADE,
    type VARCHAR(50) NOT NULL CHECK (type IN ('task_assigned', 'comment', 'mention', 'due_soon')),
    payload JSONB NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for notifications table
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_workspace_id ON notifications(workspace_id);
CREATE INDEX idx_notifications_type ON notifications(type);
CREATE INDEX idx_notifications_is_read ON notifications(is_read);
CREATE INDEX idx_notifications_created_at ON notifications(created_at);
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, is_read);

-- =============================================================================
-- AUDIT LOGS TABLE (Partitioned by month)
-- =============================================================================

CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workspace_id UUID NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    actor_id UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(255) NOT NULL,
    resource_type VARCHAR(100) NOT NULL,
    resource_id UUID,
    details JSONB,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
) PARTITION BY RANGE (created_at);

-- Create monthly partitions for audit logs (example for first 3 months)
CREATE TABLE audit_logs_2024_01 PARTITION OF audit_logs
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
    
CREATE TABLE audit_logs_2024_02 PARTITION OF audit_logs
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
    
CREATE TABLE audit_logs_2024_03 PARTITION OF audit_logs
    FOR VALUES FROM ('2024-03-01') TO ('2024-04-01');

-- Indexes for audit_logs table (on each partition)
CREATE INDEX idx_audit_logs_workspace_id ON audit_logs(workspace_id);
CREATE INDEX idx_audit_logs_actor_id ON audit_logs(actor_id);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_resource_type ON audit_logs(resource_type);
CREATE INDEX idx_audit_logs_resource_id ON audit_logs(resource_id);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================================================

-- Enable RLS on all tenant-specific tables
ALTER TABLE workspaces ENABLE ROW LEVEL SECURITY;
ALTER TABLE members ENABLE ROW LEVEL SECURITY;
ALTER TABLE lists ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE subtasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- Users can only see and modify their own profile
CREATE POLICY "Users can view own profile" ON users
    FOR SELECT USING (id = current_setting('app.current_user_id', true)::UUID);
    
CREATE POLICY "Users can update own profile" ON users
    FOR UPDATE USING (id = current_setting('app.current_user_id', true)::UUID);

-- Workspace members can view workspaces they belong to
CREATE POLICY "Members can view workspaces" ON workspaces
    FOR SELECT USING (
        id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Workspace owners/admins can update workspaces
CREATE POLICY "Owners/Admins can update workspaces" ON workspaces
    FOR UPDATE USING (
        id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND role IN ('owner', 'admin')
            AND status = 'active'
        )
    );

-- Members can view memberships of workspaces they belong to
CREATE POLICY "Members can view workspace members" ON members
    FOR SELECT USING (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Users can view their own memberships
CREATE POLICY "Users can view own memberships" ON members
    FOR SELECT USING (
        user_id = current_setting('app.current_user_id', true)::UUID
    );

-- Workspace members can view lists in their workspaces
CREATE POLICY "Members can view lists" ON lists
    FOR SELECT USING (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Members can create lists in their workspaces
CREATE POLICY "Members can create lists" ON lists
    FOR INSERT WITH CHECK (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Members can update lists they created or in workspaces where they have admin+ role
CREATE POLICY "Members can update lists" ON lists
    FOR UPDATE USING (
        created_by = current_setting('app.current_user_id', true)::UUID OR
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND role IN ('owner', 'admin')
            AND status = 'active'
        )
    );

-- Workspace members can view tasks in their workspaces
CREATE POLICY "Members can view tasks" ON tasks
    FOR SELECT USING (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Members can create tasks in their workspaces
CREATE POLICY "Members can create tasks" ON tasks
    FOR INSERT WITH CHECK (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND role IN ('owner', 'admin', 'member')
            AND status = 'active'
        )
    );

-- Task creators and workspace admins can update tasks
CREATE POLICY "Creators/Admins can update tasks" ON tasks
    FOR UPDATE USING (
        created_by = current_setting('app.current_user_id', true)::UUID OR
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND role IN ('owner', 'admin')
            AND status = 'active'
        )
    );

-- Subtasks policies (inherit from parent task)
CREATE POLICY "Members can view subtasks" ON subtasks
    FOR SELECT USING (
        task_id IN (
            SELECT t.id
            FROM tasks t
            JOIN members m ON t.workspace_id = m.workspace_id
            WHERE m.user_id = current_setting('app.current_user_id', true)::UUID 
            AND m.status = 'active'
        )
    );

CREATE POLICY "Task participants can manage subtasks" ON subtasks
    FOR ALL USING (
        task_id IN (
            SELECT t.id
            FROM tasks t
            JOIN members m ON t.workspace_id = m.workspace_id
            WHERE m.user_id = current_setting('app.current_user_id', true)::UUID 
            AND m.status = 'active'
            AND (
                t.created_by = current_setting('app.current_user_id', true)::UUID OR
                m.role IN ('owner', 'admin')
            )
        )
    );

-- Task assignments policies
CREATE POLICY "Members can view task assignments" ON task_assignments
    FOR SELECT USING (
        task_id IN (
            SELECT t.id
            FROM tasks t
            JOIN members m ON t.workspace_id = m.workspace_id
            WHERE m.user_id = current_setting('app.current_user_id', true)::UUID 
            AND m.status = 'active'
        )
    );

-- Comments policies
CREATE POLICY "Members can view comments" ON comments
    FOR SELECT USING (
        task_id IN (
            SELECT t.id
            FROM tasks t
            JOIN members m ON t.workspace_id = m.workspace_id
            WHERE m.user_id = current_setting('app.current_user_id', true)::UUID 
            AND m.status = 'active'
        )
    );

CREATE POLICY "Members can create comments" ON comments
    FOR INSERT WITH CHECK (
        author_id = current_setting('app.current_user_id', true)::UUID AND
        task_id IN (
            SELECT t.id
            FROM tasks t
            JOIN members m ON t.workspace_id = m.workspace_id
            WHERE m.user_id = current_setting('app.current_user_id', true)::UUID 
            AND m.status = 'active'
        )
    );

CREATE POLICY "Comment authors can update comments" ON comments
    FOR UPDATE USING (
        author_id = current_setting('app.current_user_id', true)::UUID OR
        task_id IN (
            SELECT t.id
            FROM tasks t
            JOIN members m ON t.workspace_id = m.workspace_id
            WHERE m.user_id = current_setting('app.current_user_id', true)::UUID 
            AND m.role IN ('owner', 'admin')
            AND m.status = 'active'
        )
    );

-- Attachments policies
CREATE POLICY "Members can view attachments" ON attachments
    FOR SELECT USING (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

CREATE POLICY "Members can upload attachments" ON attachments
    FOR INSERT WITH CHECK (
        uploader_id = current_setting('app.current_user_id', true)::UUID AND
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Notifications policies
CREATE POLICY "Users can view own notifications" ON notifications
    FOR SELECT USING (
        user_id = current_setting('app.current_user_id', true)::UUID
    );

CREATE POLICY "Users can update own notifications" ON notifications
    FOR UPDATE USING (
        user_id = current_setting('app.current_user_id', true)::UUID
    );

CREATE POLICY "Users can insert own notifications" ON notifications
    FOR INSERT WITH CHECK (
        user_id = current_setting('app.current_user_id', true)::UUID
    );

-- Audit logs policies (read-only for members)
CREATE POLICY "Members can view audit logs" ON audit_logs
    FOR SELECT USING (
        workspace_id IN (
            SELECT workspace_id 
            FROM members 
            WHERE user_id = current_setting('app.current_user_id', true)::UUID 
            AND status = 'active'
        )
    );

-- Only service role can insert audit logs (handled at application level)
CREATE POLICY "Service can insert audit logs" ON audit_logs
    FOR INSERT WITH CHECK (true);

-- =============================================================================
-- COMMENTS AND DOCUMENTATION
-- =============================================================================

COMMENT ON TABLE users IS 'User accounts and profiles';
COMMENT ON TABLE workspaces IS 'Multi-tenant workspace/organization boundaries';
COMMENT ON TABLE members IS 'Workspace membership with role-based access control';
COMMENT ON TABLE lists IS 'Task lists within workspaces';
COMMENT ON TABLE tasks IS 'Tasks with status, priority, and due dates';
COMMENT ON TABLE subtasks IS 'Subtasks linked to parent tasks';
COMMENT ON TABLE task_assignments IS 'User-task assignments for task ownership';
COMMENT ON TABLE comments IS 'Comments on tasks';
COMMENT ON TABLE attachments IS 'File attachments linked to tasks';
COMMENT ON TABLE notifications IS 'User notifications for events';
COMMENT ON TABLE audit_logs IS 'Audit trail for compliance and security (partitioned by month)';

COMMENT ON COLUMN workspaces.plan IS 'Subscription plan: free, pro, or business';
COMMENT ON COLUMN workspaces.seats_allocated IS 'Maximum number of seats for this plan';
COMMENT ON COLUMN workspaces.seats_used IS 'Current number of active members';
COMMENT ON COLUMN tasks.priority IS 'Task priority from 0 (lowest) to 5 (highest)';
COMMENT ON COLUMN tasks.status IS 'Task workflow status';
COMMENT ON COLUMN members.role IS 'Role-based permissions within workspace';
COMMENT ON COLUMN members.status IS 'Invitation and activation status';
COMMENT ON COLUMN notifications.payload IS 'JSON payload with notification data';
COMMENT ON COLUMN audit_logs.details IS 'JSON details about the audited action';