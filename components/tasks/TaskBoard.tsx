"use client";

import {
  DndContext,
  DragOverlay,
  KeyboardSensor,
  PointerSensor,
  closestCenter,
  useSensor,
  useSensors,
  type DragEndEvent,
  type DragStartEvent,
} from "@dnd-kit/core";
import {
  SortableContext,
  sortableKeyboardCoordinates,
  verticalListSortingStrategy,
} from "@dnd-kit/sortable";
import { useEffect, useMemo, useState } from "react";
import useSWR from "swr";

import { createSupabaseBrowserClient } from "../../lib/supabase/browser";
import type { BoardStatus, Task } from "../../lib/types";
import { TaskCard } from "./TaskCard";
import { TaskColumn } from "./TaskColumn";
import { TaskDetailModal } from "./TaskDetailModal";

const STATUSES: Array<{ id: BoardStatus; label: string }> = [
  { id: "todo", label: "To do" },
  { id: "in_progress", label: "In progress" },
  { id: "done", label: "Done" },
];

function isBoardStatus(status: string): status is BoardStatus {
  return status === "todo" || status === "in_progress" || status === "done";
}

type Props = {
  workspaceId: string;
};

type DragEntityData =
  | { type: "column"; status: BoardStatus }
  | { type: "task"; task: Task };

export function TaskBoard({ workspaceId }: Props) {
  const [activeTaskId, setActiveTaskId] = useState<string | null>(null);
  const [selectedTaskId, setSelectedTaskId] = useState<string | null>(null);

  const sensors = useSensors(
    useSensor(PointerSensor, { activationConstraint: { distance: 4 } }),
    useSensor(KeyboardSensor, {
      coordinateGetter: sortableKeyboardCoordinates,
    }),
  );

  const {
    data: tasks = [],
    isLoading,
    mutate,
  } = useSWR(
    ["tasks", workspaceId],
    async () => {
      const supabase = createSupabaseBrowserClient();

      const { data } = await supabase
        .from("tasks")
        .select(
          "id, workspace_id, list_id, title, description, status, ordering, priority, due_at, created_at, updated_at",
        )
        .eq("workspace_id", workspaceId);

      return (data ?? []) as Task[];
    },
    { keepPreviousData: true },
  );

  const tasksByStatus = useMemo(() => {
    const grouped: Record<BoardStatus, Task[]> = {
      todo: [],
      in_progress: [],
      done: [],
    };

    for (const task of tasks) {
      if (isBoardStatus(task.status)) {
        grouped[task.status].push(task);
      }
    }

    for (const status of STATUSES) {
      grouped[status.id].sort((a, b) => a.ordering - b.ordering);
    }

    return grouped;
  }, [tasks]);

  const activeTask = useMemo(
    () => tasks.find((t) => t.id === activeTaskId) ?? null,
    [activeTaskId, tasks],
  );

  useEffect(() => {
    const supabase = createSupabaseBrowserClient();
    const channel = supabase
      .channel(`workspace:${workspaceId}`)
      .on(
        "postgres_changes",
        {
          event: "*",
          schema: "public",
          table: "tasks",
          filter: `workspace_id=eq.${workspaceId}`,
        },
        (payload) => {
          void mutate((prev = []) => {
            if (payload.eventType === "INSERT") {
              return [...prev, payload.new as Task];
            }

            if (payload.eventType === "UPDATE") {
              return prev.map((t) => (t.id === payload.new.id ? (payload.new as Task) : t));
            }

            if (payload.eventType === "DELETE") {
              return prev.filter((t) => t.id !== payload.old.id);
            }

            return prev;
          }, { revalidate: false });
        },
      )
      .subscribe();

    return () => {
      void supabase.removeChannel(channel);
    };
  }, [mutate, workspaceId]);

  async function persistOrdering(statuses: BoardStatus[], nextTasks: Task[]) {
    const supabase = createSupabaseBrowserClient();

    const updates: Array<PromiseLike<unknown>> = [];

    for (const status of statuses) {
      const items = nextTasks
        .filter((t) => t.status === status)
        .sort((a, b) => a.ordering - b.ordering);

      items.forEach((task, idx) => {
        updates.push(
          supabase
            .from("tasks")
            .update({ status: task.status, ordering: idx })
            .eq("id", task.id),
        );
      });
    }

    if (updates.length > 0) {
      await Promise.all(updates);
    }
  }

  async function createTask() {
    const supabase = createSupabaseBrowserClient();

    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) return;

    const nextOrdering = tasksByStatus.todo.length;

    const { data: inserted, error } = await supabase
      .from("tasks")
      .insert({
        workspace_id: workspaceId,
        title: "New task",
        status: "todo",
        ordering: nextOrdering,
        created_by: user.id,
        last_edited_by: user.id,
      })
      .select(
        "id, workspace_id, list_id, title, description, status, ordering, priority, due_at, created_at, updated_at",
      )
      .single();

    if (!error && inserted) {
      await mutate((prev = []) => [...prev, inserted as Task], { revalidate: false });
      setSelectedTaskId(inserted.id);
    }
  }

  function onDragStart(event: DragStartEvent) {
    setActiveTaskId(String(event.active.id));
  }

  function onDragEnd(event: DragEndEvent) {
    setActiveTaskId(null);

    const activeId = String(event.active.id);
    const overId = event.over?.id ? String(event.over.id) : null;
    if (!overId) return;

    const overData = event.over?.data.current as DragEntityData | undefined;

    const targetStatus: BoardStatus | null =
      overData?.type === "column"
        ? overData.status
        : overData?.type === "task"
          ? isBoardStatus(overData.task.status)
            ? overData.task.status
            : null
          : null;

    if (!targetStatus) return;

    void mutate(
      (prev = []) => {
        const next = [...prev];

        const activeIndex = next.findIndex((t) => t.id === activeId);
        if (activeIndex === -1) return prev;

        const activeTask = next[activeIndex];
        if (!isBoardStatus(activeTask.status)) return prev;

        const fromStatus = activeTask.status;

        const fromList = next
          .filter((t) => t.status === fromStatus)
          .sort((a, b) => a.ordering - b.ordering);
        const toList = next
          .filter((t) => t.status === targetStatus)
          .sort((a, b) => a.ordering - b.ordering);

        const overTask = next.find((t) => t.id === overId) ?? null;

        const toIndex = overTask
          ? toList.findIndex((t) => t.id === overTask.id)
          : toList.length;

        const withoutActive = next.filter((t) => t.id !== activeId);

        const newFrom = fromList.filter((t) => t.id !== activeId);
        const newActive: Task = { ...activeTask, status: targetStatus };

        const newTo = [...toList.filter((t) => t.id !== activeId)];
        newTo.splice(toIndex, 0, newActive);

        const recomposed: Task[] = [];

        for (const status of STATUSES.map((s) => s.id)) {
          if (fromStatus === targetStatus && status === targetStatus) {
            recomposed.push(...newTo.map((t, idx) => ({ ...t, ordering: idx })));
            continue;
          }

          if (status === fromStatus) {
            recomposed.push(...newFrom.map((t, idx) => ({ ...t, ordering: idx })));
            continue;
          }

          if (status === targetStatus) {
            recomposed.push(...newTo.map((t, idx) => ({ ...t, ordering: idx })));
            continue;
          }

          recomposed.push(
            ...withoutActive
              .filter((t) => t.status === status)
              .sort((a, b) => a.ordering - b.ordering),
          );
        }

        recomposed.push(...withoutActive.filter((t) => !isBoardStatus(t.status)));

        void persistOrdering(
          fromStatus === targetStatus ? [targetStatus] : [fromStatus, targetStatus],
          recomposed,
        );

        return recomposed;
      },
      { revalidate: false },
    );
  }

  return (
    <div className="flex flex-col gap-4">
      <div className="flex items-center justify-between">
        <div className="text-sm text-zinc-500 dark:text-zinc-400">
          Workspace:{" "}
          <span className="font-medium text-zinc-900 dark:text-zinc-50">
            {workspaceId}
          </span>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={createTask}
            className="rounded-md bg-zinc-900 px-3 py-1.5 text-sm font-medium text-white hover:bg-zinc-800 dark:bg-zinc-50 dark:text-zinc-900 dark:hover:bg-zinc-200"
          >
            New task
          </button>
          <button
            type="button"
            onClick={() => void mutate()}
            className="rounded-md border border-zinc-300 bg-white px-3 py-1.5 text-sm hover:bg-zinc-50 dark:border-zinc-800 dark:bg-zinc-950 dark:hover:bg-zinc-900"
          >
            Refresh
          </button>
        </div>
      </div>

      {isLoading ? (
        <div className="flex min-h-[60vh] items-center justify-center text-sm text-zinc-500">
          Loading tasks…
        </div>
      ) : (
        <DndContext
          sensors={sensors}
          collisionDetection={closestCenter}
          onDragStart={onDragStart}
          onDragEnd={onDragEnd}
        >
          <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
            {STATUSES.map((status) => (
              <SortableContext
                key={status.id}
                items={tasksByStatus[status.id].map((t) => t.id)}
                strategy={verticalListSortingStrategy}
              >
                <TaskColumn
                  status={status.id}
                  label={status.label}
                  tasks={tasksByStatus[status.id]}
                  onTaskClick={(id) => setSelectedTaskId(id)}
                />
              </SortableContext>
            ))}
          </div>

          <DragOverlay>
            {activeTask ? (
              <div className="w-72">
                <TaskCard task={activeTask} overlay />
              </div>
            ) : null}
          </DragOverlay>
        </DndContext>
      )}

      {selectedTaskId ? (
        <TaskDetailModal
          taskId={selectedTaskId}
          workspaceId={workspaceId}
          onClose={() => setSelectedTaskId(null)}
        />
      ) : null}
    </div>
  );
}
