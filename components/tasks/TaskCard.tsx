"use client";

import { useSortable } from "@dnd-kit/sortable";
import { CSS } from "@dnd-kit/utilities";
import clsx from "clsx";

import type { Task } from "../../lib/types";

type Props = {
  task: Task;
  overlay?: boolean;
  onClick?: () => void;
};

export function TaskCard({ task, overlay, onClick }: Props) {
  const { attributes, listeners, setNodeRef, transform, transition, isDragging } =
    useSortable({
      id: task.id,
      data: { type: "task", task },
      disabled: overlay,
    });

  return (
    <button
      type="button"
      ref={setNodeRef}
      style={{
        transform: CSS.Transform.toString(transform),
        transition,
      }}
      onClick={onClick}
      className={clsx(
        "w-full rounded-md border border-zinc-200 bg-white px-3 py-2 text-left shadow-sm hover:bg-zinc-50 dark:border-zinc-800 dark:bg-zinc-950 dark:hover:bg-zinc-900",
        isDragging && "opacity-60",
        overlay && "cursor-grabbing",
      )}
      {...attributes}
      {...listeners}
    >
      <div className="text-sm font-medium text-zinc-900 dark:text-zinc-50">
        {task.title}
      </div>
      {task.description ? (
        <div className="mt-1 line-clamp-2 text-xs text-zinc-500 dark:text-zinc-400">
          {task.description}
        </div>
      ) : null}
      <div className="mt-2 flex items-center justify-between text-[11px] text-zinc-500 dark:text-zinc-400">
        <span>{task.status.replaceAll("_", " ")}</span>
        {task.due_at ? <span>Due {new Date(task.due_at).toLocaleDateString()}</span> : null}
      </div>
    </button>
  );
}
