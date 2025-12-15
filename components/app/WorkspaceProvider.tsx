"use client";

import { createContext, useContext, useMemo, useState } from "react";

import { createSupabaseBrowserClient } from "../../lib/supabase/browser";
import type { Workspace, WorkspaceRole } from "../../lib/types";

type ProviderStatus = "loading" | "ready";

type WorkspaceState = {
  status: ProviderStatus;
  workspaces: Array<{ workspace: Workspace; role: WorkspaceRole }>;
  selectedWorkspaceId: string | null;
  setSelectedWorkspaceId: (id: string) => void;
  refresh: () => Promise<void>;
};

const WorkspaceContext = createContext<WorkspaceState | null>(null);

type ProviderProps = {
  children: React.ReactNode;
  initialWorkspaces: WorkspaceState["workspaces"];
};

export function WorkspaceProvider({ children, initialWorkspaces }: ProviderProps) {
  const [status, setStatus] = useState<ProviderStatus>("ready");
  const [workspaces, setWorkspaces] = useState<WorkspaceState["workspaces"]>(
    initialWorkspaces,
  );
  const [selectedWorkspaceId, setSelectedWorkspaceId] = useState<string | null>(
    initialWorkspaces[0]?.workspace.id ?? null,
  );

  async function refresh() {
    setStatus("loading");

    const supabase = createSupabaseBrowserClient();
    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      setWorkspaces([]);
      setSelectedWorkspaceId(null);
      setStatus("ready");
      return;
    }

    const memberRows = await supabase
      .from("members")
      .select("role, workspace:workspaces(id, name, slug, plan)")
      .eq("user_id", user.id);

    if (memberRows.error) {
      setStatus("ready");
      return;
    }

    const mapped = (memberRows.data ?? []).flatMap((row) => {
      if (!row.workspace) return [];
      return [
        {
          workspace: row.workspace as unknown as Workspace,
          role: row.role as WorkspaceRole,
        },
      ];
    });

    setWorkspaces(mapped);
    setSelectedWorkspaceId((prev) => prev ?? mapped[0]?.workspace.id ?? null);
    setStatus("ready");
  }

  const value = useMemo<WorkspaceState>(
    () => ({
      status,
      workspaces,
      selectedWorkspaceId,
      setSelectedWorkspaceId,
      refresh,
    }),
    [selectedWorkspaceId, status, workspaces],
  );

  return (
    <WorkspaceContext.Provider value={value}>
      {children}
    </WorkspaceContext.Provider>
  );
}

export function useWorkspace() {
  const ctx = useContext(WorkspaceContext);
  if (!ctx) throw new Error("useWorkspace must be used within WorkspaceProvider");
  return ctx;
}
