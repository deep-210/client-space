export type WorkspaceRole = "owner" | "admin" | "member" | "guest";

export type TaskStatus = "todo" | "in_progress" | "done" | "archived";

export type BoardStatus = Exclude<TaskStatus, "archived">;

export type Workspace = {
  id: string;
  name: string;
  slug: string | null;
  plan: string;
};

export type MemberWorkspaceRow = {
  role: WorkspaceRole;
  workspace: Workspace;
};

export type Task = {
  id: string;
  workspace_id: string;
  list_id: string | null;
  title: string;
  description: string | null;
  status: TaskStatus;
  ordering: number;
  priority: number;
  due_at: string | null;
  created_at: string;
  updated_at: string;
};

export type Subtask = {
  id: string;
  task_id: string;
  title: string;
  is_done: boolean;
  ordering: number;
  created_at: string;
};

export type Comment = {
  id: string;
  task_id: string;
  author_id: string;
  body: string;
  created_at: string;
  edited_at: string | null;
};

export type Attachment = {
  id: string;
  workspace_id: string;
  task_id: string | null;
  uploader_id: string | null;
  file_name: string | null;
  content_type: string | null;
  size_bytes: number | null;
  storage_path: string | null;
  created_at: string;
};
