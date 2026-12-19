import { Head, Link, useForm } from "@inertiajs/react";
import type { FormEvent } from "react";

export default function NewSession({
  deployment_version,
}: {
  deployment_version: string;
}) {
  const { data, setData, post, processing, errors } = useForm({
    email_address: "",
    password: "",
  });

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    post("/session");
  }

  return (
    <>
      <div className="fixed right-4 top-4 z-50 rounded-full bg-emerald-700 px-3 py-1.5 text-xs font-semibold text-white shadow-sm">
        Deployment: {deployment_version}
      </div>
      <Head title="Sign in | JobScout" />

      <main className="flex min-h-screen items-center justify-center bg-white px-4">
        <div className="w-full max-w-lg rounded-2xl bg-white p-4 shadow-[0_10px_35px_rgba(15,23,42,0.07)] sm:p-8">
          <div className="mb-8">
            <div className="mb-4 flex items-center gap-2">
              <span
                aria-hidden="true"
                className="flex size-9 items-center justify-center rounded-xl bg-[#ff4b2b] text-base font-semibold text-slate-950"
              >
                J
              </span>
              <span className="text-base font-semibold text-slate-900">
                JobScout
              </span>
            </div>
            <h1 className="text-4xl font-bold leading-tight tracking-tight text-slate-900">
              Welcome to JobScout
            </h1>
            <p className="mt-3 text-base leading-6 text-slate-500">
              Aggregate matches across 15 job boards for San Francisco, CA
            </p>
          </div>

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label
                htmlFor="email_address"
                className="mb-2 block text-xs font-medium text-slate-900"
              >
                Email address
              </label>

              <input
                id="email_address"
                type="email"
                autoComplete="email"
                required
                value={data.email_address}
                placeholder="jordan@studio.io"
                onChange={(event) =>
                  setData("email_address", event.target.value)
                }
                className="w-full rounded-xl bg-[#f2f4f6] px-4 py-3 text-sm text-slate-900 outline-none placeholder:text-[#767b80] focus-visible:ring-2 focus-visible:ring-[#ff4b2b]"
              />

              {errors.email_address && (
                <p className="mt-1 text-sm text-red-600">
                  {errors.email_address}
                </p>
              )}
            </div>

            <div>
              <div className="mb-1.5 flex items-center justify-between">
                <label
                  htmlFor="password"
                  className="text-xs font-medium text-slate-900"
                >
                  Password
                </label>

                <Link
                  href="/passwords/new"
                  className="text-xs text-slate-600 underline underline-offset-2 hover:text-slate-900"
                >
                  Forgot password?
                </Link>
              </div>

              <input
                id="password"
                type="password"
                autoComplete="current-password"
                required
                value={data.password}
                placeholder="Enter your password"
                onChange={(event) => setData("password", event.target.value)}
                className="w-full rounded-xl bg-[#f2f4f6] px-4 py-3 text-sm text-slate-900 outline-none placeholder:text-[#767b80] focus-visible:ring-2 focus-visible:ring-[#ff4b2b]"
              />

              {errors.password && (
                <p className="mt-1 text-sm text-red-600">{errors.password}</p>
              )}
            </div>

            <button
              type="submit"
              disabled={processing}
              className="w-full rounded-full bg-[#ff4b2b] px-4 py-3 text-sm font-semibold text-slate-950 transition-colors hover:bg-[#ed4022] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#ff4b2b] disabled:cursor-not-allowed disabled:opacity-60"
            >
              {processing ? "Signing in..." : "Sign in"}
            </button>
          </form>

          <div className="my-8 flex items-center gap-3 text-xs text-slate-500">
            <span className="h-px flex-1 bg-slate-200" />
            <span>or</span>
            <span className="h-px flex-1 bg-slate-200" />
          </div>

          <div className="space-y-3">
            <button
              type="button"
              disabled
              title="Apple sign-in is not configured"
              className="flex w-full cursor-not-allowed items-center justify-center gap-2 rounded-full border border-slate-200 px-4 py-3 text-sm font-semibold text-slate-900"
            >
              <svg
                aria-hidden="true"
                viewBox="0 0 16 16"
                className="size-4"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.7"
              >
                <rect x="4.5" y="1.5" width="7" height="13" rx="1.4" />
                <path d="M7 12.3h2" />
              </svg>
              Continue with Apple
            </button>
            <button
              type="button"
              disabled
              title="Google sign-in is not configured"
              className="flex w-full cursor-not-allowed items-center justify-center gap-2 rounded-full border border-slate-200 px-4 py-3 text-sm font-semibold text-slate-900"
            >
              <svg
                aria-hidden="true"
                viewBox="0 0 16 16"
                className="size-4"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.6"
              >
                <circle cx="8" cy="8" r="6.25" />
                <circle cx="8" cy="6" r="2" />
                <path d="M4.6 12.2c.5-1.5 1.7-2.3 3.4-2.3s2.9.8 3.4 2.3" />
              </svg>
              Continue with Google
            </button>
          </div>

          <p className="mt-8 border-t border-slate-200 pt-3 text-xs text-slate-500">
            Tracking 0 active applications · 84% skill fit across 12 target
            roles
          </p>
        </div>
      </main>
    </>
  );
}
