"use client";

import { useDroppable } from "@dnd-kit/core";
import clsx from "clsx";

import type { BoardStatus, Task } from "../../lib/types";
import { TaskCard } from "./TaskCard";

type Props = {
  status: BoardStatus;
  label: string;
  tasks: Task[];
  onTaskClick: (id: string) => void;
};

export function TaskColumn({ status, label, tasks, onTaskClick }: Props) {
  const { isOver, setNodeRef } = useDroppable({
    id: status,
    data: { type: "column", status },
  });

  return (
    <div
      ref={setNodeRef}
      className={clsx(
        "flex flex-col rounded-lg border border-zinc-200 bg-white p-3 dark:border-zinc-800 dark:bg-zinc-950",
        isOver && "ring-2 ring-zinc-900/20 dark:ring-zinc-50/20",
      )}
    >
      <div className="mb-3 flex items-center justify-between">
        <h2 className="text-sm font-semibold">{label}</h2>
        <span className="text-xs text-zinc-500 dark:text-zinc-400">
          {tasks.length}
        </span>
      </div>

      <div className="flex flex-col gap-2">
        {tasks.map((task) => (
          <TaskCard key={task.id} task={task} onClick={() => onTaskClick(task.id)} />
        ))}

        {tasks.length === 0 ? (
          <div className="rounded-md border border-dashed border-zinc-200 px-3 py-4 text-center text-xs text-zinc-500 dark:border-zinc-800 dark:text-zinc-400">
            Drop tasks here
          </div>
        ) : null}
      </div>
    </div>
  );
}
