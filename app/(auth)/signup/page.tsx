import Link from "next/link";

import { SignupForm } from "../../../components/auth/SignupForm";

export default function SignupPage() {
  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col gap-2">
        <h1 className="text-2xl font-semibold tracking-tight">Create your account</h1>
        <p className="text-sm text-zinc-500 dark:text-zinc-400">
          Get started with a new workspace.
        </p>
      </div>

      <SignupForm />

      <p className="text-sm text-zinc-500 dark:text-zinc-400">
        Already have an account?{" "}
        <Link className="text-zinc-900 underline dark:text-zinc-50" href="/login">
          Log in
        </Link>
      </p>
    </div>
  );
}
