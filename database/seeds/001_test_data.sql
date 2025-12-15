-- Test Data Seeding Script
-- This script creates sample data for testing the multi-tenant task manager

-- =============================================================================
-- TEST USERS
-- =============================================================================

-- User 1: Workspace Owner
INSERT INTO users (id, email, email_verified, password_hash, full_name, avatar_url) VALUES
('11111111-1111-1111-1111-111111111111', 'owner@demo.com', true, '$2b$10$hash1', 'Demo Owner', 'https://api.dicebear.com/7.x/avataaars/svg?seed=owner');

-- User 2: Workspace Admin  
INSERT INTO users (id, email, email_verified, password_hash, full_name, avatar_url) VALUES
('22222222-2222-2222-2222-222222222222', 'admin@demo.com', true, '$2b$10$hash2', 'Demo Admin', 'https://api.dicebear.com/7.x/avataaars/svg?seed=admin');

-- User 3: Workspace Member
INSERT INTO users (id, email, email_verified, password_hash, full_name, avatar_url) VALUES
('33333333-3333-3333-3333-333333333333', 'member@demo.com', true, '$2b$10$hash3', 'Demo Member', 'https://api.dicebear.com/7.x/avataaars/svg?seed=member');

-- User 4: Guest (limited access)
INSERT INTO users (id, email, email_verified, password_hash, full_name, avatar_url) VALUES
('44444444-4444-4444-4444-444444444444', 'guest@demo.com', true, '$2b$10$hash4', 'Demo Guest', 'https://api.dicebear.com/7.x/avataaars/svg?seed=guest');

-- =============================================================================
-- DEMO WORKSPACE
-- =============================================================================

INSERT INTO workspaces (id, name, slug, description, plan, seats_allocated, seats_used) VALUES
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Demo Workspace', 'demo-workspace', 'A sample workspace for testing the multi-tenant task manager', 'pro', 10, 4);

-- =============================================================================
-- WORKSPACE MEMBERSHIPS
-- =============================================================================

-- Owner role
INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
('11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'owner', '11111111-1111-1111-1111-111111111111', 'active');

-- Admin role
INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
('22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'admin', '11111111-1111-1111-1111-111111111111', 'active');

-- Member role
INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
('33333333-3333-3333-3333-333333333333', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'member', '22222222-2222-2222-2222-222222222222', 'active');

-- Guest role
INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
('44444444-4444-4444-4444-444444444444', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'guest', '22222222-2222-2222-2222-222222222222', 'active');

-- =============================================================================
-- TASK LISTS
-- =============================================================================

-- Product Development List
INSERT INTO lists (id, workspace_id, name, description, ordering, created_by) VALUES
('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Product Development', 'Features and improvements for our product', 1, '11111111-1111-1111-1111-111111111111');

-- Marketing List  
INSERT INTO lists (id, workspace_id, name, description, ordering, created_by) VALUES
('cccccccc-cccc-cccc-cccc-cccccccccccc', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Marketing', 'Marketing campaigns and content creation', 2, '22222222-2222-2222-2222-222222222222');

-- Operations List
INSERT INTO lists (id, workspace_id, name, description, ordering, created_by) VALUES
('dddddddd-dddd-dddd-dddd-dddddddddddd', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Operations', 'Daily operations and maintenance tasks', 3, '11111111-1111-1111-1111-111111111111');

-- =============================================================================
-- TASKS
-- =============================================================================

-- Product Development Tasks
INSERT INTO tasks (id, workspace_id, list_id, title, description, status, priority, due_at, created_by, last_edited_by) VALUES
('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Implement user authentication', 'Add secure login/logout functionality with JWT tokens', 'in_progress', 5, '2024-01-15 17:00:00+00', '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111'),
('ffffffff-ffff-ffff-ffff-ffffffffffff', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Design API endpoints', 'Create RESTful API documentation for mobile app', 'todo', 4, '2024-01-20 12:00:00+00', '11111111-1111-1111-1111-111111111111', NULL),
('gggggggg-gggg-gggg-gggg-gggggggggggg', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Database optimization', 'Optimize slow queries and add missing indexes', 'done', 3, '2024-01-10 09:00:00+00', '22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222');

-- Marketing Tasks
INSERT INTO tasks (id, workspace_id, list_id, title, description, status, priority, due_at, created_by, last_edited_by) VALUES
('hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'Launch social media campaign', 'Create content for Twitter, LinkedIn, and Instagram', 'in_progress', 4, '2024-01-18 14:00:00+00', '22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222'),
('iiiiiiii-iiii-iiii-iiii-iiiiiiiiiiii', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'Blog post about features', 'Write comprehensive blog post about new features', 'todo', 2, '2024-01-25 10:00:00+00', '22222222-2222-2222-2222-222222222222', NULL);

-- Operations Tasks
INSERT INTO tasks (id, workspace_id, list_id, title, description, status, priority, due_at, created_by, last_edited_by) VALUES
('jjjjjjjj-jjjj-jjjj-jjjj-jjjjjjjjjjjj', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'Server maintenance', 'Apply security patches and restart services', 'todo', 5, '2024-01-12 02:00:00+00', '11111111-1111-1111-1111-111111111111', NULL),
('kkkkkkkk-kkkk-kkkk-kkkk-kkkkkkkkkkkk', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'Update documentation', 'Review and update internal documentation', 'in_progress', 2, '2024-01-22 16:00:00+00', '33333333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333');

-- =============================================================================
-- SUBTASKS
-- =============================================================================

-- Subtasks for authentication task
INSERT INTO subtasks (id, task_id, title, is_done, ordering) VALUES
('11111111-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'Set up JWT middleware', true, 1),
('22222222-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'Create login endpoint', false, 2),
('33333333-cccc-cccc-cccc-cccccccccccc', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'Add password reset flow', false, 3);

-- Subtasks for social media campaign
INSERT INTO subtasks (id, task_id, title, is_done, ordering) VALUES
('44444444-dddd-dddd-dddd-dddddddddddd', 'hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', 'Design Instagram graphics', true, 1),
('55555555-eeee-eeee-eeee-eeeeeeeeeeee', 'hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', 'Write Twitter threads', false, 2),
('66666666-ffff-ffff-ffff-ffffffffffff', 'hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', 'Schedule LinkedIn posts', false, 3);

-- =============================================================================
-- TASK ASSIGNMENTS
-- =============================================================================

-- Assign authentication task to member
INSERT INTO task_assignments (task_id, user_id) VALUES
('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '33333333-3333-3333-3333-333333333333');

-- Assign API design task to admin
INSERT INTO task_assignments (task_id, user_id) VALUES
('ffffffff-ffff-ffff-ffff-ffffffffffff', '22222222-2222-2222-2222-222222222222');

-- Assign social media campaign to member
INSERT INTO task_assignments (task_id, user_id) VALUES
('hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', '33333333-3333-3333-3333-333333333333');

-- Assign documentation task to member
INSERT INTO task_assignments (task_id, user_id) VALUES
('kkkkkkkk-kkkk-kkkk-kkkk-kkkkkkkkkkkk', '33333333-3333-3333-3333-333333333333');

-- =============================================================================
-- COMMENTS
-- =============================================================================

-- Comments on authentication task
INSERT INTO comments (task_id, author_id, body, created_at, edited_at) VALUES
('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '33333333-3333-3333-3333-333333333333', 'Starting on this implementation today. Will update progress by end of day.', '2024-01-08 09:30:00+00', NULL),
('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '22222222-2222-2222-2222-222222222222', 'Great! Let me know if you need any clarification on the requirements.', '2024-01-08 10:15:00+00', NULL),
('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '33333333-3333-3333-3333-333333333333', 'JWT middleware is complete. Moving on to the login endpoint now.', '2024-01-08 15:45:00+00', '2024-01-08 15:50:00+00');

-- Comments on social media campaign
INSERT INTO comments (task_id, author_id, body, created_at, edited_at) VALUES
('hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', '22222222-2222-2222-2222-222222222222', 'Let''s make sure all graphics align with our brand guidelines.', '2024-01-09 11:20:00+00', NULL),
('hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', '33333333-3333-3333-3333-333333333333', 'Instagram graphics are done! Ready for review.', '2024-01-09 16:30:00+00', NULL);

-- =============================================================================
-- ATTACHMENTS
-- =============================================================================

INSERT INTO attachments (workspace_id, task_id, uploader_id, file_name, content_type, size_bytes, storage_path, is_safe) VALUES
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '11111111-1111-1111-1111-111111111111', 'auth-flow-diagram.png', 'image/png', 245760, '/attachments/auth-flow-diagram.png', true),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', '22222222-2222-2222-2222-222222222222', 'social-media-template.psd', 'application/x-photoshop', 5242880, '/attachments/social-media-template.psd', true);

-- =============================================================================
-- NOTIFICATIONS
-- =============================================================================

INSERT INTO notifications (user_id, workspace_id, type, payload, is_read, created_at) VALUES
('33333333-3333-3333-3333-333333333333', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'task_assigned', '{"task_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "task_title": "Implement user authentication", "assigned_by": "Demo Owner"}', false, '2024-01-08 09:00:00+00'),
('22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'comment', '{"task_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "comment_id": "11111111-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "author": "Demo Member"}', true, '2024-01-08 10:15:00+00'),
('33333333-3333-3333-3333-333333333333', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'due_soon', '{"task_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "task_title": "Implement user authentication", "due_date": "2024-01-15T17:00:00Z"}', false, '2024-01-12 08:00:00+00'),
('22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'mention', '{"task_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "comment_id": "22222222-bbbb-bbbb-bbbb-bbbbbbbbbbbb", "mentioned_by": "Demo Member"}', false, '2024-01-08 10:16:00+00');

-- =============================================================================
-- AUDIT LOGS
-- =============================================================================

INSERT INTO audit_logs (workspace_id, actor_id, action, resource_type, resource_id, details, created_at) VALUES
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'CREATE_WORKSPACE', 'workspace', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '{"name": "Demo Workspace", "plan": "pro"}', '2024-01-01 10:00:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'INVITE_USER', 'member', '22222222-2222-2222-2222-222222222222', '{"email": "admin@demo.com", "role": "admin"}', '2024-01-02 14:30:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'INVITE_USER', 'member', '33333333-3333-3333-3333-333333333333', '{"email": "member@demo.com", "role": "member"}', '2024-01-03 09:15:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'CREATE_TASK', 'task', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '{"title": "Implement user authentication", "priority": 5}', '2024-01-08 08:45:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '33333333-3333-3333-3333-333333333333', 'UPDATE_TASK', 'task', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '{"status": "in_progress", "progress": "JWT middleware complete"}', '2024-01-08 15:45:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'ASSIGN_TASK', 'task_assignment', NULL, '{"task_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "user_id": "33333333-3333-3333-3333-333333333333"}', '2024-01-08 09:00:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '33333333-3333-3333-3333-333333333333', 'ADD_COMMENT', 'comment', '11111111-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '{"task_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "body": "Starting on this implementation today..."}', '2024-01-08 09:30:00+00'),
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'CREATE_TASK', 'task', 'hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh', '{"title": "Launch social media campaign", "priority": 4}', '2024-01-09 10:30:00+00');

-- =============================================================================
-- TEST QUERIES (for validation)
-- =============================================================================

-- These queries can be used to test the schema and seed data

-- 1. Test workspace membership and roles
/*
SELECT 
    u.full_name,
    u.email,
    w.name as workspace_name,
    m.role,
    m.status
FROM users u
JOIN members m ON u.id = m.user_id
JOIN workspaces w ON m.workspace_id = w.id
ORDER BY m.role, u.full_name;
*/

-- 2. Test tasks by workspace with list information
/*
SELECT 
    t.title as task_title,
    t.status,
    t.priority,
    l.name as list_name,
    u.full_name as creator,
    ta.user_id as assignee_id,
    assignee.full_name as assignee
FROM tasks t
JOIN lists l ON t.list_id = l.id
JOIN workspaces w ON t.workspace_id = w.id
JOIN users u ON t.created_by = u.id
LEFT JOIN task_assignments ta ON t.id = ta.task_id
LEFT JOIN users assignee ON ta.user_id = assignee.id
WHERE w.slug = 'demo-workspace'
ORDER BY t.created_at DESC;
*/

-- 3. Test task filtering (workspace + list + status)
/*
SELECT 
    t.title,
    t.status,
    t.priority,
    l.name as list_name
FROM tasks t
JOIN lists l ON t.list_id = l.id
JOIN workspaces w ON t.workspace_id = w.id
WHERE w.slug = 'demo-workspace'
    AND l.name = 'Product Development'
    AND t.status = 'in_progress'
ORDER BY t.priority DESC, t.created_at;
*/

-- 4. Test notifications for a user
/*
SELECT 
    n.type,
    n.payload,
    n.is_read,
    n.created_at,
    w.name as workspace_name
FROM notifications n
JOIN workspaces w ON n.workspace_id = w.id
WHERE n.user_id = '33333333-3333-3333-3333-333333333333'
ORDER BY n.created_at DESC;
*/

-- 5. Test audit logs for a workspace
/*
SELECT 
    al.action,
    al.resource_type,
    al.details,
    al.created_at,
    actor.full_name as actor_name
FROM audit_logs al
JOIN workspaces w ON al.workspace_id = w.id
LEFT JOIN users actor ON al.actor_id = actor.id
WHERE w.slug = 'demo-workspace'
ORDER BY al.created_at DESC
LIMIT 10;
*/