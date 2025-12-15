"use client";

import Link from "next/link";
import { useEffect, useMemo, useState } from "react";

import { createSupabaseBrowserClient } from "../../lib/supabase/browser";
import type { Workspace, WorkspaceRole } from "../../lib/types";
import { WorkspaceProvider, useWorkspace } from "./WorkspaceProvider";

type AppShellProps = {
  children: React.ReactNode;
  initialWorkspaces: Array<{ workspace: Workspace; role: WorkspaceRole }>;
};

function Shell({ children }: Readonly<{ children: React.ReactNode }>) {
  const { workspaces, selectedWorkspaceId, setSelectedWorkspaceId, status } =
    useWorkspace();

  const [isSigningOut, setIsSigningOut] = useState(false);

  const workspaceOptions = useMemo(
    () =>
      workspaces.map((w) => ({
        id: w.workspace.id,
        label: w.workspace.name,
      })),
    [workspaces],
  );

  async function signOut() {
    setIsSigningOut(true);
    const supabase = createSupabaseBrowserClient();
    await supabase.auth.signOut();
    window.location.assign("/");
  }

  useEffect(() => {
    document.title = "Superlist PWA";
  }, []);

  return (
    <div className="min-h-screen bg-zinc-50 text-zinc-900 dark:bg-black dark:text-zinc-50">
      <header className="sticky top-0 z-10 border-b border-zinc-200 bg-white/80 backdrop-blur dark:border-zinc-800 dark:bg-black/60">
        <div className="mx-auto flex max-w-6xl items-center justify-between gap-3 px-4 py-3">
          <Link href="/app" className="text-sm font-semibold tracking-tight">
            Superlist
          </Link>

          <div className="flex items-center gap-2">
            <select
              value={selectedWorkspaceId ?? ""}
              onChange={(e) => setSelectedWorkspaceId(e.target.value)}
              disabled={status !== "ready"}
              className="rounded-md border border-zinc-300 bg-white px-2 py-1.5 text-sm dark:border-zinc-800 dark:bg-zinc-950"
            >
              {workspaceOptions.map((opt) => (
                <option key={opt.id} value={opt.id}>
                  {opt.label}
                </option>
              ))}
            </select>

            <button
              type="button"
              onClick={signOut}
              disabled={isSigningOut}
              className="rounded-md border border-zinc-300 bg-white px-3 py-1.5 text-sm hover:bg-zinc-50 disabled:opacity-50 dark:border-zinc-800 dark:bg-zinc-950 dark:hover:bg-zinc-900"
            >
              Sign out
            </button>
          </div>
        </div>
      </header>

      <main className="mx-auto max-w-6xl px-4 py-6">{children}</main>
    </div>
  );
}

export function AppShell({ children, initialWorkspaces }: AppShellProps) {
  return (
    <WorkspaceProvider initialWorkspaces={initialWorkspaces}>
      <Shell>{children}</Shell>
    </WorkspaceProvider>
  );
}
