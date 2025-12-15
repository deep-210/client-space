"use client";

import { TaskBoard } from "../../../components/tasks/TaskBoard";
import { useWorkspace } from "../../../components/app/WorkspaceProvider";

export default function AppPage() {
  const { selectedWorkspaceId, status } = useWorkspace();

  if (status === "loading") {
    return (
      <div className="flex min-h-[60vh] items-center justify-center text-sm text-zinc-500">
        Loading…
      </div>
    );
  }

  if (!selectedWorkspaceId) {
    return (
      <div className="flex min-h-[60vh] items-center justify-center text-sm text-zinc-500">
        No workspace found.
      </div>
    );
  }

  return <TaskBoard workspaceId={selectedWorkspaceId} />;
}
