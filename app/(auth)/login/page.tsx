import Link from "next/link";
import { Suspense } from "react";

import { LoginForm } from "../../../components/auth/LoginForm";

export default function LoginPage() {
  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col gap-2">
        <h1 className="text-2xl font-semibold tracking-tight">Log in</h1>
        <p className="text-sm text-zinc-500 dark:text-zinc-400">
          Welcome back. Log in to your workspaces.
        </p>
      </div>

      <Suspense
        fallback={
          <div className="rounded-md border border-zinc-200 bg-white px-4 py-3 text-sm text-zinc-500 dark:border-zinc-800 dark:bg-zinc-950 dark:text-zinc-400">
            Loading…
          </div>
        }
      >
        <LoginForm />
      </Suspense>

      <p className="text-sm text-zinc-500 dark:text-zinc-400">
        Don&apos;t have an account?{" "}
        <Link className="text-zinc-900 underline dark:text-zinc-50" href="/signup">
          Sign up
        </Link>
      </p>
    </div>
  );
}
