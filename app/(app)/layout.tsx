import { redirect } from "next/navigation";

import { AppShell } from "../../components/app/AppShell";
import { createSupabaseServerClient } from "../../lib/supabase/server";
import type { Workspace, WorkspaceRole } from "../../lib/types";

export default async function AppLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  const supabase = await createSupabaseServerClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect("/login");
  }

  await supabase.from("users").upsert(
    {
      id: user.id,
      email: user.email,
      full_name: (user.user_metadata?.full_name as string | undefined) ?? null,
      avatar_url: (user.user_metadata?.avatar_url as string | undefined) ?? null,
    },
    { onConflict: "id" },
  );

  const fetchWorkspaces = async () =>
    supabase
      .from("members")
      .select("role, workspace:workspaces(id, name, slug, plan)")
      .eq("user_id", user.id);

  let memberRows = await fetchWorkspaces();

  if (!memberRows.error && (memberRows.data ?? []).length === 0) {
    const workspaceName =
      (user.user_metadata?.workspace_name as string | undefined) ??
      "My Workspace";

    const { data: workspace } = await supabase
      .from("workspaces")
      .insert({ name: workspaceName, created_by: user.id })
      .select("id")
      .single();

    if (workspace) {
      await supabase.from("members").insert({
        workspace_id: workspace.id,
        user_id: user.id,
        role: "owner",
        status: "active",
      });

      memberRows = await fetchWorkspaces();
    }
  }

  const initialWorkspaces = (memberRows.data ?? []).flatMap((row) => {
    if (!row.workspace) return [];
    return [
      {
        workspace: row.workspace as unknown as Workspace,
        role: row.role as WorkspaceRole,
      },
    ];
  });

  return <AppShell initialWorkspaces={initialWorkspaces}>{children}</AppShell>;
}
