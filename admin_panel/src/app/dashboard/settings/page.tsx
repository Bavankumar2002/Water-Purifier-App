"use client";

import React, { useState } from "react";
import { ShieldCheck, KeyRound, LogOut } from "lucide-react";
import { useAuth } from "@/providers/AuthProvider";
import { changeAdminPassword } from "@/lib/auth";
import { useToast } from "@/providers/ToastProvider";

export default function SettingsPage() {
  const { user, logout } = useAuth();
  const { toast } = useToast();

  const [currentPassword, setCurrentPassword] = useState("");
  const [newPassword, setNewPassword] = useState("");
  const [saving, setSaving] = useState(false);

  const handlePasswordChange = async (e: React.FormEvent) => {
    e.preventDefault();
    if (newPassword.length < 6) {
      toast({
        type: "error",
        title: "Invalid password",
        description: "New password must be at least 6 characters.",
      });
      return;
    }
    setSaving(true);
    try {
      await changeAdminPassword(currentPassword, newPassword);
      setCurrentPassword("");
      setNewPassword("");
      toast({ type: "success", title: "Password updated successfully" });
    } catch (err) {
      toast({
        type: "error",
        title: "Password update failed",
        description: err instanceof Error ? err.message : "Re-authenticate and retry",
      });
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6 max-w-3xl">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">Admin Settings</h1>
        <p className="text-sm text-slate-500">
          Manage your administrator profile, security, and role-based access.
        </p>
      </div>

      {/* Profile Card */}
      <div className="rounded-2xl bg-white p-6 border border-slate-200/80 shadow-xs flex items-center justify-between">
        <div className="flex items-center gap-4">
          <div className="h-14 w-14 rounded-2xl bg-sky-50 border border-sky-200 flex items-center justify-center text-sky-600">
            <ShieldCheck className="h-7 w-7" />
          </div>
          <div>
            <h2 className="text-base font-bold text-slate-900">
              {user?.name || "Admin User"}
            </h2>
            <p className="text-sm text-slate-500">{user?.email || "Not signed in"}</p>
            <span className="inline-block mt-1 px-2.5 py-0.5 rounded-full text-[11px] font-semibold bg-sky-50 text-sky-700 border border-sky-200 uppercase">
              Role: {user?.role || "admin"}
            </span>
          </div>
        </div>
        <button
          onClick={() => logout()}
          className="inline-flex items-center gap-2 rounded-xl border border-rose-200 bg-rose-50 hover:bg-rose-100 text-rose-700 px-4 py-2 text-sm font-semibold"
        >
          <LogOut className="h-4 w-4" />
          Logout
        </button>
      </div>

      {/* Password Management */}
      <div className="rounded-2xl bg-white p-6 border border-slate-200/80 shadow-xs">
        <h3 className="text-base font-semibold text-slate-900 mb-4 flex items-center gap-2">
          <KeyRound className="h-4 w-4 text-sky-600" />
          Change Password
        </h3>
        <form onSubmit={handlePasswordChange} className="space-y-4 max-w-md">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Current Password
            </label>
            <input
              type="password"
              required
              value={currentPassword}
              onChange={(e) => setCurrentPassword(e.target.value)}
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              New Password
            </label>
            <input
              type="password"
              required
              value={newPassword}
              onChange={(e) => setNewPassword(e.target.value)}
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
            />
          </div>
          <button
            type="submit"
            disabled={saving}
            className="rounded-xl bg-sky-600 hover:bg-sky-700 text-white px-5 py-2 text-sm font-semibold"
          >
            {saving ? "Updating..." : "Update Password"}
          </button>
        </form>
      </div>
    </div>
  );
}
