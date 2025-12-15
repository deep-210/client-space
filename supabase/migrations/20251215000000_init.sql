-- Enable UUID generation
create extension if not exists pgcrypto;

-- Utility: updated_at trigger
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- USERS (profiles)
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique,
  full_name text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_users_updated_at
before update on public.users
for each row execute function public.set_updated_at();

-- WORKSPACES (tenants)
create table if not exists public.workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text unique,
  plan text not null default 'free',
  created_by uuid not null references public.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_workspaces_updated_at
before update on public.workspaces
for each row execute function public.set_updated_at();

-- MEMBERSHIP (user <-> workspace) with role
create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  role text not null check (role in ('owner','admin','member','guest')),
  status text not null default 'active' check (status in ('invited','active','disabled')),
  invited_by uuid references public.users(id),
  created_at timestamptz not null default now(),
  unique (user_id, workspace_id)
);

create index if not exists idx_members_workspace_id on public.members(workspace_id);
create index if not exists idx_members_user_id on public.members(user_id);

-- LISTS
create table if not exists public.lists (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  name text not null,
  description text,
  ordering integer not null default 0,
  created_by uuid references public.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_lists_updated_at
before update on public.lists
for each row execute function public.set_updated_at();

create index if not exists idx_lists_workspace_id on public.lists(workspace_id);

-- TASKS
create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  list_id uuid references public.lists(id) on delete set null,
  title text not null,
  description text,
  status text not null default 'todo' check (status in ('todo','in_progress','done','archived')),
  ordering integer not null default 0,
  priority integer not null default 0,
  due_at timestamptz,
  created_by uuid not null references public.users(id),
  last_edited_by uuid not null references public.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_tasks_updated_at
before update on public.tasks
for each row execute function public.set_updated_at();

create index if not exists idx_tasks_workspace_id on public.tasks(workspace_id);
create index if not exists idx_tasks_list_id on public.tasks(list_id);
create index if not exists idx_tasks_due_at on public.tasks(due_at);
create index if not exists idx_tasks_status_ordering on public.tasks(workspace_id, status, ordering);

-- SUBTASKS
create table if not exists public.subtasks (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  title text not null,
  is_done boolean not null default false,
  ordering integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_subtasks_task_id on public.subtasks(task_id);

-- COMMENTS
create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  author_id uuid not null references public.users(id),
  body text not null,
  created_at timestamptz not null default now(),
  edited_at timestamptz
);

create index if not exists idx_comments_task_id on public.comments(task_id);

-- ATTACHMENTS
create table if not exists public.attachments (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  task_id uuid references public.tasks(id) on delete set null,
  uploader_id uuid references public.users(id),
  file_name text,
  content_type text,
  size_bytes bigint,
  storage_path text,
  created_at timestamptz not null default now()
);

create index if not exists idx_attachments_workspace_id on public.attachments(workspace_id);
create index if not exists idx_attachments_task_id on public.attachments(task_id);

-- === Row Level Security (RLS) ===

create or replace function public.is_workspace_member(w uuid)
returns boolean
language sql
stable
as $$
  select exists(
    select 1
    from public.members m
    where m.workspace_id = w
      and m.user_id = auth.uid()
      and m.status = 'active'
  );
$$;

create or replace function public.workspace_role(w uuid)
returns text
language sql
stable
as $$
  select m.role
  from public.members m
  where m.workspace_id = w
    and m.user_id = auth.uid()
    and m.status = 'active'
  limit 1;
$$;

create or replace function public.has_workspace_role(w uuid, roles text[])
returns boolean
language sql
stable
as $$
  select public.workspace_role(w) = any(roles);
$$;

-- USERS policies
alter table public.users enable row level security;

create policy "users: select self"
on public.users
for select
to authenticated
using (id = auth.uid());

create policy "users: insert self"
on public.users
for insert
to authenticated
with check (id = auth.uid());

create policy "users: update self"
on public.users
for update
to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- WORKSPACES policies
alter table public.workspaces enable row level security;

create policy "workspaces: select"
on public.workspaces
for select
to authenticated
using (public.is_workspace_member(id) or created_by = auth.uid());

create policy "workspaces: insert"
on public.workspaces
for insert
to authenticated
with check (created_by = auth.uid());

create policy "workspaces: update by admin"
on public.workspaces
for update
to authenticated
using (public.has_workspace_role(id, array['owner','admin']))
with check (public.has_workspace_role(id, array['owner','admin']));

create policy "workspaces: delete by owner"
on public.workspaces
for delete
to authenticated
using (public.has_workspace_role(id, array['owner']));

-- MEMBERS policies
alter table public.members enable row level security;

create policy "members: select within workspace"
on public.members
for select
to authenticated
using (public.is_workspace_member(workspace_id));

create policy "members: insert"
on public.members
for insert
to authenticated
with check (
  public.has_workspace_role(workspace_id, array['owner','admin'])
  or (
    user_id = auth.uid()
    and role = 'owner'
    and exists(
      select 1
      from public.workspaces w
      where w.id = workspace_id
        and w.created_by = auth.uid()
    )
  )
);

create policy "members: update by admin"
on public.members
for update
to authenticated
using (public.has_workspace_role(workspace_id, array['owner','admin']))
with check (public.has_workspace_role(workspace_id, array['owner','admin']));

create policy "members: delete by owner"
on public.members
for delete
to authenticated
using (public.has_workspace_role(workspace_id, array['owner']));

-- LISTS policies
alter table public.lists enable row level security;

create policy "lists: select"
on public.lists
for select
to authenticated
using (public.is_workspace_member(workspace_id));

create policy "lists: insert"
on public.lists
for insert
to authenticated
with check (
  public.is_workspace_member(workspace_id)
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
);

create policy "lists: update"
on public.lists
for update
to authenticated
using (
  public.is_workspace_member(workspace_id)
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
)
with check (
  public.is_workspace_member(workspace_id)
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
);

create policy "lists: delete"
on public.lists
for delete
to authenticated
using (public.has_workspace_role(workspace_id, array['owner','admin']));

-- TASKS policies
alter table public.tasks enable row level security;

create policy "tasks: select"
on public.tasks
for select
to authenticated
using (public.is_workspace_member(workspace_id));

create policy "tasks: insert"
on public.tasks
for insert
to authenticated
with check (
  public.is_workspace_member(workspace_id)
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
  and created_by = auth.uid()
  and last_edited_by = auth.uid()
);

create policy "tasks: update"
on public.tasks
for update
to authenticated
using (
  public.is_workspace_member(workspace_id)
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
)
with check (
  public.is_workspace_member(workspace_id)
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
);

create policy "tasks: delete"
on public.tasks
for delete
to authenticated
using (public.has_workspace_role(workspace_id, array['owner','admin']));

-- SUBTASKS policies
alter table public.subtasks enable row level security;

create policy "subtasks: select"
on public.subtasks
for select
to authenticated
using (
  exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.is_workspace_member(t.workspace_id)
  )
);

create policy "subtasks: insert"
on public.subtasks
for insert
to authenticated
with check (
  exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.has_workspace_role(t.workspace_id, array['owner','admin','member'])
  )
);

create policy "subtasks: update"
on public.subtasks
for update
to authenticated
using (
  exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.has_workspace_role(t.workspace_id, array['owner','admin','member'])
  )
)
with check (
  exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.has_workspace_role(t.workspace_id, array['owner','admin','member'])
  )
);

create policy "subtasks: delete"
on public.subtasks
for delete
to authenticated
using (
  exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.has_workspace_role(t.workspace_id, array['owner','admin'])
  )
);

-- COMMENTS policies
alter table public.comments enable row level security;

create policy "comments: select"
on public.comments
for select
to authenticated
using (
  exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.is_workspace_member(t.workspace_id)
  )
);

create policy "comments: insert"
on public.comments
for insert
to authenticated
with check (
  author_id = auth.uid()
  and exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.has_workspace_role(t.workspace_id, array['owner','admin','member'])
  )
);

create policy "comments: update"
on public.comments
for update
to authenticated
using (author_id = auth.uid())
with check (author_id = auth.uid());

create policy "comments: delete"
on public.comments
for delete
to authenticated
using (
  author_id = auth.uid()
  or exists(
    select 1
    from public.tasks t
    where t.id = task_id
      and public.has_workspace_role(t.workspace_id, array['owner','admin'])
  )
);

-- ATTACHMENTS policies
alter table public.attachments enable row level security;

create policy "attachments: select"
on public.attachments
for select
to authenticated
using (public.is_workspace_member(workspace_id));

create policy "attachments: insert"
on public.attachments
for insert
to authenticated
with check (
  uploader_id = auth.uid()
  and public.has_workspace_role(workspace_id, array['owner','admin','member'])
);

create policy "attachments: delete"
on public.attachments
for delete
to authenticated
using (
  uploader_id = auth.uid()
  or public.has_workspace_role(workspace_id, array['owner','admin'])
);
