"use client";

import clsx from "clsx";
import { useEffect, useMemo, useState } from "react";

import { createSupabaseBrowserClient } from "../../lib/supabase/browser";
import type { Attachment, Comment, Subtask, Task } from "../../lib/types";

type Props = {
  workspaceId: string;
  taskId: string;
  onClose: () => void;
};

export function TaskDetailModal({ workspaceId, taskId, onClose }: Props) {
  const [task, setTask] = useState<Task | null>(null);
  const [subtasks, setSubtasks] = useState<Subtask[]>([]);
  const [comments, setComments] = useState<Comment[]>([]);
  const [attachments, setAttachments] = useState<Attachment[]>([]);

  const [newComment, setNewComment] = useState("");
  const [newSubtask, setNewSubtask] = useState("");

  const [isBusy, setIsBusy] = useState(false);

  const title = useMemo(
    () => (task?.title ? `Task: ${task.title}` : "Task"),
    [task?.title],
  );

  async function load() {
    const supabase = createSupabaseBrowserClient();

    const { data: taskRow } = await supabase
      .from("tasks")
      .select(
        "id, workspace_id, list_id, title, description, status, ordering, priority, due_at, created_at, updated_at",
      )
      .eq("id", taskId)
      .single();

    setTask((taskRow ?? null) as Task | null);

    const { data: subtaskRows } = await supabase
      .from("subtasks")
      .select("id, task_id, title, is_done, ordering, created_at")
      .eq("task_id", taskId)
      .order("ordering", { ascending: true });

    setSubtasks((subtaskRows ?? []) as Subtask[]);

    const { data: commentRows } = await supabase
      .from("comments")
      .select("id, task_id, author_id, body, created_at, edited_at")
      .eq("task_id", taskId)
      .order("created_at", { ascending: true });

    setComments((commentRows ?? []) as Comment[]);

    const { data: attachmentRows } = await supabase
      .from("attachments")
      .select(
        "id, workspace_id, task_id, uploader_id, file_name, content_type, size_bytes, storage_path, created_at",
      )
      .eq("workspace_id", workspaceId)
      .eq("task_id", taskId)
      .order("created_at", { ascending: false });

    setAttachments((attachmentRows ?? []) as Attachment[]);
  }

  useEffect(() => {
    void load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [taskId]);

  useEffect(() => {
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") onClose();
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [onClose]);

  async function toggleSubtask(id: string, isDone: boolean) {
    const supabase = createSupabaseBrowserClient();
    setSubtasks((prev) => prev.map((s) => (s.id === id ? { ...s, is_done: isDone } : s)));
    await supabase.from("subtasks").update({ is_done: isDone }).eq("id", id);
  }

  async function addSubtask() {
    if (!newSubtask.trim()) return;

    setIsBusy(true);

    const supabase = createSupabaseBrowserClient();
    const ordering = Math.max(-1, ...subtasks.map((s) => s.ordering)) + 1;

    const { data: inserted } = await supabase
      .from("subtasks")
      .insert({ task_id: taskId, title: newSubtask.trim(), ordering })
      .select("id, task_id, title, is_done, ordering, created_at")
      .single();

    if (inserted) {
      setSubtasks((prev) => [...prev, inserted as Subtask]);
      setNewSubtask("");
    }

    setIsBusy(false);
  }

  async function addComment() {
    if (!newComment.trim()) return;

    setIsBusy(true);

    const supabase = createSupabaseBrowserClient();

    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      setIsBusy(false);
      return;
    }

    const { data: inserted } = await supabase
      .from("comments")
      .insert({ task_id: taskId, author_id: user.id, body: newComment.trim() })
      .select("id, task_id, author_id, body, created_at, edited_at")
      .single();

    if (inserted) {
      setComments((prev) => [...prev, inserted as Comment]);
      setNewComment("");
    }

    setIsBusy(false);
  }

  async function uploadAttachment(file: File) {
    setIsBusy(true);

    const supabase = createSupabaseBrowserClient();

    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      setIsBusy(false);
      return;
    }

    const path = `${workspaceId}/${taskId}/${Date.now()}-${file.name}`;

    const upload = await supabase.storage.from("attachments").upload(path, file, {
      contentType: file.type,
      upsert: false,
    });

    if (!upload.error) {
      const { data: inserted } = await supabase
        .from("attachments")
        .insert({
          workspace_id: workspaceId,
          task_id: taskId,
          uploader_id: user.id,
          file_name: file.name,
          content_type: file.type,
          size_bytes: file.size,
          storage_path: path,
        })
        .select(
          "id, workspace_id, task_id, uploader_id, file_name, content_type, size_bytes, storage_path, created_at",
        )
        .single();

      if (inserted) {
        setAttachments((prev) => [inserted as Attachment, ...prev]);
      }
    }

    setIsBusy(false);
  }

  return (
    <div className="fixed inset-0 z-50 flex items-start justify-center bg-black/40 px-4 py-10">
      <div
        className="absolute inset-0"
        role="button"
        tabIndex={-1}
        aria-label="Close modal"
        onClick={onClose}
      />

      <div className="relative w-full max-w-2xl rounded-xl border border-zinc-200 bg-white p-5 shadow-xl dark:border-zinc-800 dark:bg-zinc-950">
        <div className="flex items-start justify-between gap-4">
          <div>
            <div className="text-xs text-zinc-500 dark:text-zinc-400">{title}</div>
            <h2 className="mt-1 text-lg font-semibold">
              {task?.title ?? "Loading…"}
            </h2>
          </div>

          <button
            type="button"
            onClick={onClose}
            className="rounded-md border border-zinc-300 bg-white px-2.5 py-1 text-sm hover:bg-zinc-50 dark:border-zinc-800 dark:bg-zinc-950 dark:hover:bg-zinc-900"
          >
            Close
          </button>
        </div>

        <div className="mt-4 grid grid-cols-1 gap-6 md:grid-cols-2">
          <section className="flex flex-col gap-2">
            <h3 className="text-sm font-semibold">Details</h3>
            <p className="text-sm text-zinc-600 dark:text-zinc-300">
              {task?.description ?? "No description yet."}
            </p>

            <div className="mt-3 rounded-md border border-zinc-200 bg-zinc-50 p-3 text-xs text-zinc-600 dark:border-zinc-800 dark:bg-black dark:text-zinc-300">
              <div className="flex items-center justify-between">
                <span>Status</span>
                <span className="font-medium">{task?.status ?? "—"}</span>
              </div>
              <div className="mt-2 flex items-center justify-between">
                <span>Due</span>
                <span className="font-medium">
                  {task?.due_at ? new Date(task.due_at).toLocaleString() : "—"}
                </span>
              </div>
            </div>

            <h3 className="mt-4 text-sm font-semibold">Attachments</h3>
            <label className="flex flex-col gap-1 text-xs text-zinc-500 dark:text-zinc-400">
              Upload
              <input
                disabled={isBusy}
                type="file"
                onChange={(e) => {
                  const file = e.target.files?.[0];
                  if (file) void uploadAttachment(file);
                  e.currentTarget.value = "";
                }}
                className="block w-full text-sm"
              />
            </label>
            <ul className="mt-1 flex flex-col gap-2">
              {attachments.map((a) => (
                <li
                  key={a.id}
                  className="rounded-md border border-zinc-200 bg-white px-3 py-2 text-xs dark:border-zinc-800 dark:bg-zinc-950"
                >
                  <div className="font-medium text-zinc-900 dark:text-zinc-50">
                    {a.file_name ?? a.storage_path}
                  </div>
                  <div className="text-zinc-500 dark:text-zinc-400">
                    {a.content_type ?? "file"}
                    {a.size_bytes ? ` • ${Math.round(a.size_bytes / 1024)} KB` : null}
                  </div>
                </li>
              ))}
              {attachments.length === 0 ? (
                <li className="text-xs text-zinc-500 dark:text-zinc-400">
                  No attachments
                </li>
              ) : null}
            </ul>
          </section>

          <section className="flex flex-col gap-3">
            <div>
              <h3 className="text-sm font-semibold">Subtasks</h3>
              <div className="mt-2 flex gap-2">
                <input
                  className="flex-1 rounded-md border border-zinc-300 bg-white px-3 py-2 text-sm outline-none focus:ring-2 focus:ring-zinc-900/20 dark:border-zinc-800 dark:bg-zinc-950 dark:focus:ring-zinc-50/20"
                  placeholder="Add a subtask"
                  value={newSubtask}
                  onChange={(e) => setNewSubtask(e.target.value)}
                />
                <button
                  type="button"
                  disabled={isBusy}
                  onClick={addSubtask}
                  className="rounded-md border border-zinc-300 bg-white px-3 py-2 text-sm hover:bg-zinc-50 disabled:opacity-50 dark:border-zinc-800 dark:bg-zinc-950 dark:hover:bg-zinc-900"
                >
                  Add
                </button>
              </div>
              <div className="mt-3 flex flex-col gap-2">
                {subtasks.map((s) => (
                  <label
                    key={s.id}
                    className="flex items-center gap-2 rounded-md border border-zinc-200 bg-white px-3 py-2 text-sm dark:border-zinc-800 dark:bg-zinc-950"
                  >
                    <input
                      type="checkbox"
                      checked={s.is_done}
                      onChange={(e) => void toggleSubtask(s.id, e.target.checked)}
                    />
                    <span className={clsx(s.is_done && "line-through opacity-60")}>
                      {s.title}
                    </span>
                  </label>
                ))}
                {subtasks.length === 0 ? (
                  <div className="text-xs text-zinc-500 dark:text-zinc-400">
                    No subtasks
                  </div>
                ) : null}
              </div>
            </div>

            <div>
              <h3 className="text-sm font-semibold">Comments</h3>
              <div className="mt-2 flex flex-col gap-2">
                {comments.map((c) => (
                  <div
                    key={c.id}
                    className="rounded-md border border-zinc-200 bg-white px-3 py-2 text-sm dark:border-zinc-800 dark:bg-zinc-950"
                  >
                    <div className="text-xs text-zinc-500 dark:text-zinc-400">
                      {new Date(c.created_at).toLocaleString()}
                    </div>
                    <div className="mt-1 whitespace-pre-wrap">{c.body}</div>
                  </div>
                ))}
                {comments.length === 0 ? (
                  <div className="text-xs text-zinc-500 dark:text-zinc-400">
                    No comments
                  </div>
                ) : null}
              </div>

              <div className="mt-3 flex flex-col gap-2">
                <textarea
                  className="min-h-[80px] rounded-md border border-zinc-300 bg-white px-3 py-2 text-sm outline-none focus:ring-2 focus:ring-zinc-900/20 dark:border-zinc-800 dark:bg-zinc-950 dark:focus:ring-zinc-50/20"
                  value={newComment}
                  onChange={(e) => setNewComment(e.target.value)}
                  placeholder="Write a comment…"
                />
                <button
                  type="button"
                  disabled={isBusy}
                  onClick={addComment}
                  className="rounded-md bg-zinc-900 px-3 py-2 text-sm font-medium text-white hover:bg-zinc-800 disabled:opacity-50 dark:bg-zinc-50 dark:text-zinc-900 dark:hover:bg-zinc-200"
                >
                  Comment
                </button>
              </div>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
