-- RLS Policy Testing and Validation Script
-- This script tests the Row Level Security policies and validates the schema

-- =============================================================================
-- TEST SETUP - Create test users and workspace for validation
-- =============================================================================

-- Create test users if they don't exist
DO $$ 
BEGIN
    -- Test User 1 (Owner)
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = 'test-user-1') THEN
        INSERT INTO users (id, email, email_verified, password_hash, full_name) VALUES
        ('test-user-1', 'owner@test.com', true, 'test-hash', 'Test Owner');
    END IF;
    
    -- Test User 2 (Admin)
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = 'test-user-2') THEN
        INSERT INTO users (id, email, email_verified, password_hash, full_name) VALUES
        ('test-user-2', 'admin@test.com', true, 'test-hash', 'Test Admin');
    END IF;
    
    -- Test User 3 (Member)
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = 'test-user-3') THEN
        INSERT INTO users (id, email, email_verified, password_hash, full_name) VALUES
        ('test-user-3', 'member@test.com', true, 'test-hash', 'Test Member');
    END IF;
    
    -- Test User 4 (Guest)
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = 'test-user-4') THEN
        INSERT INTO users (id, email, email_verified, password_hash, full_name) VALUES
        ('test-user-4', 'guest@test.com', true, 'test-hash', 'Test Guest');
    END IF;
END $$;

-- Create test workspace
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM workspaces WHERE id = 'test-workspace') THEN
        INSERT INTO workspaces (id, name, slug, description, plan, seats_allocated, seats_used) VALUES
        ('test-workspace', 'Test Workspace', 'test-workspace', 'Test workspace for RLS validation', 'pro', 10, 4);
    END IF;
END $$;

-- Create workspace memberships
DO $$
BEGIN
    -- Owner membership
    IF NOT EXISTS (SELECT 1 FROM members WHERE user_id = 'test-user-1' AND workspace_id = 'test-workspace') THEN
        INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
        ('test-user-1', 'test-workspace', 'owner', 'test-user-1', 'active');
    END IF;
    
    -- Admin membership
    IF NOT EXISTS (SELECT 1 FROM members WHERE user_id = 'test-user-2' AND workspace_id = 'test-workspace') THEN
        INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
        ('test-user-2', 'test-workspace', 'admin', 'test-user-1', 'active');
    END IF;
    
    -- Member membership
    IF NOT EXISTS (SELECT 1 FROM members WHERE user_id = 'test-user-3' AND workspace_id = 'test-workspace') THEN
        INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
        ('test-user-3', 'test-workspace', 'member', 'test-user-2', 'active');
    END IF;
    
    -- Guest membership
    IF NOT EXISTS (SELECT 1 FROM members WHERE user_id = 'test-user-4' AND workspace_id = 'test-workspace') THEN
        INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
        ('test-user-4', 'test-workspace', 'guest', 'test-user-2', 'active');
    END IF;
END $$;

-- Create test list
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM lists WHERE id = 'test-list-1') THEN
        INSERT INTO lists (id, workspace_id, name, description, ordering, created_by) VALUES
        ('test-list-1', 'test-workspace', 'Test List', 'Test list for RLS validation', 1, 'test-user-1');
    END IF;
END $$;

-- Create test tasks
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tasks WHERE id = 'test-task-1') THEN
        INSERT INTO tasks (id, workspace_id, list_id, title, description, status, priority, created_by) VALUES
        ('test-task-1', 'test-workspace', 'test-list-1', 'Test Task 1', 'Test task for RLS validation', 'todo', 3, 'test-user-1');
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM tasks WHERE id = 'test-task-2') THEN
        INSERT INTO tasks (id, workspace_id, list_id, title, description, status, priority, created_by) VALUES
        ('test-task-2', 'test-workspace', 'test-list-1', 'Test Task 2', 'Another test task', 'in_progress', 5, 'test-user-2');
    END IF;
END $$;

-- =============================================================================
-- RLS POLICY TESTS
-- =============================================================================

\echo '=========================================='
\echo 'RLS POLICY VALIDATION TESTS'
\echo '=========================================='

-- Test 1: User Profile Access (Users can only see their own profile)
\echo ''
\echo 'TEST 1: User Profile Access Control'
\echo 'Expected: User can only see their own profile'

-- Set context to test-user-1
SET app.current_user_id = 'test-user-1';

-- Should return 1 row (the user's own profile)
SELECT 
    'User 1 can see own profile' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM users 
WHERE id = 'test-user-1';

-- Should return 0 rows (cannot see other users' profiles)
SELECT 
    'User 1 cannot see other users' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
FROM users 
WHERE id = 'test-user-2';

-- Test 2: Workspace Access Control
\echo ''
\echo 'TEST 2: Workspace Access Control'
\echo 'Expected: Users can only see workspaces they are members of'

-- Set context to test-user-1 (owner)
SET app.current_user_id = 'test-user-1';
SELECT 
    'Owner can see workspace' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM workspaces 
WHERE id = 'test-workspace';

-- Test 3: Task Access Control by Role
\echo ''
\echo 'TEST 3: Task Access Control by Role'
\echo 'Expected: All roles can view, but only appropriate roles can modify'

-- Test Owner access
SET app.current_user_id = 'test-user-1'; -- Owner
SELECT 
    'Owner can view tasks' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END as status
FROM tasks 
WHERE workspace_id = 'test-workspace';

-- Test Member access
SET app.current_user_id = 'test-user-3'; -- Member
SELECT 
    'Member can view tasks' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END as status
FROM tasks 
WHERE workspace_id = 'test-workspace';

-- Test Guest access
SET app.current_user_id = 'test-user-4'; -- Guest
SELECT 
    'Guest can view tasks' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END as status
FROM tasks 
WHERE workspace_id = 'test-workspace';

-- Test 4: Cross-Tenant Isolation
\echo ''
\echo 'TEST 4: Cross-Tenant Isolation'
\echo 'Expected: User from one workspace cannot see data from another workspace'

-- Create a second workspace for isolation testing
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM workspaces WHERE id = 'other-workspace') THEN
        INSERT INTO workspaces (id, name, slug, description, plan, seats_allocated, seats_used) VALUES
        ('other-workspace', 'Other Workspace', 'other-workspace', 'Other tenant workspace', 'free', 5, 1);
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM members WHERE user_id = 'test-user-2' AND workspace_id = 'other-workspace') THEN
        INSERT INTO members (user_id, workspace_id, role, invited_by, status) VALUES
        ('test-user-2', 'other-workspace', 'owner', 'test-user-2', 'active');
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM lists WHERE id = 'other-list') THEN
        INSERT INTO lists (id, workspace_id, name, description, ordering, created_by) VALUES
        ('other-list', 'other-workspace', 'Other List', 'Other tenant list', 1, 'test-user-2');
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tasks WHERE id = 'other-task') THEN
        INSERT INTO tasks (id, workspace_id, list_id, title, description, status, priority, created_by) VALUES
        ('other-task', 'other-workspace', 'other-list', 'Other Task', 'Other tenant task', 'todo', 2, 'test-user-2');
    END IF;
END $$;

-- Test as user from test-workspace - should not see other-workspace data
SET app.current_user_id = 'test-user-1';
SELECT 
    'User cannot see other workspace tasks' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
FROM tasks 
WHERE workspace_id = 'other-workspace';

-- Test 5: Permission-Based Operations
\echo ''
\echo 'TEST 5: Permission-Based Operations'
\echo 'Expected: Different roles have appropriate access levels'

-- Test creating tasks (Member role should be able to create)
SET app.current_user_id = 'test-user-3'; -- Member
DO $$
DECLARE
    new_task_id UUID;
BEGIN
    BEGIN
        INSERT INTO tasks (workspace_id, list_id, title, description, created_by) 
        VALUES ('test-workspace', 'test-list-1', 'New Task by Member', 'Task created by member role', 'test-user-3')
        RETURNING id INTO new_task_id;
        
        RAISE NOTICE 'Member can create tasks: PASS';
        DELETE FROM tasks WHERE id = new_task_id; -- Cleanup
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'Member cannot create tasks: FAIL';
    END;
END $$;

-- Test creating tasks (Guest role should NOT be able to create)
SET app.current_user_id = 'test-user-4'; -- Guest
DO $$
DECLARE
    new_task_id UUID;
BEGIN
    BEGIN
        INSERT INTO tasks (workspace_id, list_id, title, description, created_by) 
        VALUES ('test-workspace', 'test-list-1', 'New Task by Guest', 'Task created by guest role', 'test-user-4')
        RETURNING id INTO new_task_id;
        
        RAISE NOTICE 'Guest can create tasks: FAIL';
        DELETE FROM tasks WHERE id = new_task_id; -- Cleanup
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'Guest cannot create tasks: PASS';
    END;
END $$;

-- Test 6: List Filtering Queries
\echo ''
\echo 'TEST 6: Complex Query Filtering'
\echo 'Expected: Complex queries respect workspace boundaries'

SET app.current_user_id = 'test-user-1'; -- Owner
SELECT 
    'Complex query filtered by workspace' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END as status
FROM tasks t
JOIN lists l ON t.list_id = l.id
JOIN workspaces w ON t.workspace_id = w.id
WHERE w.slug = 'test-workspace'
  AND t.status = 'todo'
ORDER BY t.priority DESC;

-- Test 7: Comments and Subtasks Access
\echo ''
\echo 'TEST 7: Related Entity Access'
\echo 'Expected: Comments and subtasks inherit parent task access control'

-- Create test comment
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM comments WHERE id = 'test-comment') THEN
        INSERT INTO comments (id, task_id, author_id, body) VALUES
        ('test-comment', 'test-task-1', 'test-user-2', 'Test comment for validation');
    END IF;
END $$;

SET app.current_user_id = 'test-user-3'; -- Member
SELECT 
    'Member can view comments on accessible tasks' as test_case,
    COUNT(*) as result_count,
    CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM comments c
JOIN tasks t ON c.task_id = t.id
WHERE t.workspace_id = 'test-workspace';

-- =============================================================================
-- PERFORMANCE TESTS
-- =============================================================================

\echo ''
\echo '=========================================='
\echo 'PERFORMANCE TESTS'
\echo '=========================================='

-- Test index usage
SET app.current_user_id = 'test-user-1';

\echo ''
\echo 'Testing index usage for workspace queries...'
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM tasks 
WHERE workspace_id = 'test-workspace' 
  AND status = 'in_progress'
ORDER BY priority DESC;

\echo ''
\echo 'Testing index usage for due date queries...'
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM tasks 
WHERE workspace_id = 'test-workspace' 
  AND due_at IS NOT NULL
  AND due_at < NOW() + INTERVAL '7 days'
ORDER BY due_at;

-- =============================================================================
-- SCHEMA VALIDATION
-- =============================================================================

\echo ''
\echo '=========================================='
\echo 'SCHEMA VALIDATION'
\echo '=========================================='

-- Check that all required tables exist
SELECT 
    'Table existence check' as validation_type,
    COUNT(*) as table_count,
    CASE WHEN COUNT(*) = 11 THEN 'PASS' ELSE 'FAIL' END as status
FROM information_schema.tables 
WHERE table_schema = 'public' 
  AND table_type = 'BASE TABLE'
  AND table_name IN (
    'users', 'workspaces', 'members', 'lists', 'tasks', 
    'subtasks', 'task_assignments', 'comments', 'attachments', 
    'notifications', 'audit_logs'
  );

-- Check RLS is enabled on tenant tables
SELECT 
    'RLS enablement check' as validation_type,
    COUNT(*) as rls_enabled_count,
    CASE WHEN COUNT(*) = 10 THEN 'PASS' ELSE 'FAIL' END as status
FROM pg_tables 
WHERE schemaname = 'public' 
  AND rowsecurity = true
  AND tablename IN (
    'workspaces', 'members', 'lists', 'tasks', 
    'subtasks', 'task_assignments', 'comments', 'attachments', 
    'notifications', 'audit_logs'
  );

-- Check foreign key constraints
SELECT 
    'Foreign key constraints check' as validation_type,
    COUNT(*) as fk_count,
    CASE WHEN COUNT(*) >= 15 THEN 'PASS' ELSE 'FAIL' END as status
FROM information_schema.table_constraints tc
JOIN information_schema.constraint_column_usage ccu ON tc.constraint_name = ccu.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY' 
  AND tc.table_schema = 'public';

-- Check indexes exist on key columns
SELECT 
    'Critical indexes check' as validation_type,
    COUNT(*) as index_count,
    CASE WHEN COUNT(*) >= 20 THEN 'PASS' ELSE 'FAIL' END as status
FROM pg_indexes 
WHERE schemaname = 'public' 
  AND indexname LIKE 'idx_%'
  AND tablename IN (
    'users', 'workspaces', 'members', 'lists', 'tasks', 
    'subtasks', 'task_assignments', 'comments', 'attachments', 
    'notifications', 'audit_logs'
  );

-- =============================================================================
-- CLEANUP TEST DATA (Optional)
-- =============================================================================

\echo ''
\echo '=========================================='
\echo 'CLEANUP OPTIONS'
\echo '=========================================='
\echo 'To clean up test data, run:'
\echo ''
\echo '-- Remove test workspace and all related data'
\echo 'DELETE FROM tasks WHERE workspace_id = ''test-workspace'';'
\echo 'DELETE FROM lists WHERE workspace_id = ''test-workspace'';'
\echo 'DELETE FROM members WHERE workspace_id = ''test-workspace'';'
\echo 'DELETE FROM workspaces WHERE id = ''test-workspace'';'
\echo ''
\echo '-- Remove test users'
\echo 'DELETE FROM users WHERE id IN (''test-user-1'', ''test-user-2'', ''test-user-3'', ''test-user-4'');'
\echo ''
\echo '-- Remove other tenant data'
\echo 'DELETE FROM tasks WHERE workspace_id = ''other-workspace'';'
\echo 'DELETE FROM lists WHERE workspace_id = ''other-workspace'';'
\echo 'DELETE FROM members WHERE workspace_id = ''other-workspace'';'
\echo 'DELETE FROM workspaces WHERE id = ''other-workspace'';'

\echo ''
\echo '=========================================='
\echo 'RLS VALIDATION COMPLETE'
\echo '=========================================='