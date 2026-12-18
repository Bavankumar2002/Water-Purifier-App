"use client";

import React, { useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { Droplets, Lock, Mail, AlertTriangle } from "lucide-react";
import { loginSchema, type LoginInput } from "@/schemas";
import { loginAdmin } from "@/lib/auth";
import { useAuth } from "@/providers/AuthProvider";
import { useToast } from "@/providers/ToastProvider";

export default function LoginPage() {
  const router = useRouter();
  const { user, isConfigured } = useAuth();
  const { toast } = useToast();
  const [submitting, setSubmitting] = useState(false);

  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<LoginInput>({
    resolver: zodResolver(loginSchema),
  });

  useEffect(() => {
    if (user) {
      router.replace("/dashboard");
    }
  }, [user, router]);

  const onSubmit = async (data: LoginInput) => {
    setSubmitting(true);
    try {
      await loginAdmin(data.email, data.password);
      toast({
        type: "success",
        title: "Welcome back",
        description: "Signed in to AquaPure Admin Console.",
      });
      router.replace("/dashboard");
    } catch (err) {
      toast({
        type: "error",
        title: "Sign-in failed",
        description: err instanceof Error ? err.message : "Invalid credentials",
      });
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-[#0a1628] via-[#0f203c] to-[#162d52] p-4">
      <div className="w-full max-w-md rounded-3xl bg-white p-8 shadow-2xl border border-slate-200">
        <div className="flex items-center gap-3 mb-6">
          <div className="h-12 w-12 rounded-2xl bg-sky-50 border border-sky-200 flex items-center justify-center">
            <Droplets className="h-6 w-6 text-sky-600" />
          </div>
          <div>
            <h1 className="text-xl font-bold text-slate-900">AquaPure Admin</h1>
            <p className="text-xs text-slate-500">
              Water Purifier E-Commerce & Service Platform
            </p>
          </div>
        </div>

        {!isConfigured && (
          <div className="mb-5 rounded-xl bg-amber-50 border border-amber-200 p-3.5 flex items-start gap-2.5 text-xs text-amber-800">
            <AlertTriangle className="h-4 w-4 text-amber-600 shrink-0 mt-0.5" />
            <div>
              <p className="font-semibold">Firebase environment not configured</p>
              <p className="mt-0.5">
                Copy <code className="font-mono">.env.example</code> to{" "}
                <code className="font-mono">.env.local</code> and add your Firebase
                project credentials.
              </p>
            </div>
          </div>
        )}

        <form onSubmit={handleSubmit(onSubmit)} className="space-y-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1.5">
              Admin Email
            </label>
            <div className="relative">
              <Mail className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
              <input
                type="email"
                placeholder="admin@aquapure.in"
                {...register("email")}
                className="w-full rounded-xl border border-slate-200 pl-10 pr-4 py-2.5 text-sm focus:border-sky-500 focus:outline-none focus:ring-2 focus:ring-sky-500/20"
              />
            </div>
            {errors.email && (
              <p className="text-xs text-rose-600 mt-1">{errors.email.message}</p>
            )}
          </div>

          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1.5">
              Password
            </label>
            <div className="relative">
              <Lock className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
              <input
                type="password"
                placeholder="••••••••"
                {...register("password")}
                className="w-full rounded-xl border border-slate-200 pl-10 pr-4 py-2.5 text-sm focus:border-sky-500 focus:outline-none focus:ring-2 focus:ring-sky-500/20"
              />
            </div>
            {errors.password && (
              <p className="text-xs text-rose-600 mt-1">
                {errors.password.message}
              </p>
            )}
          </div>

          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-xl bg-sky-600 hover:bg-sky-700 disabled:opacity-60 text-white font-semibold py-2.5 text-sm transition-colors shadow-sm"
          >
            {submitting ? "Signing in..." : "Sign In to Dashboard"}
          </button>
        </form>
      </div>
    </div>
  );
}
