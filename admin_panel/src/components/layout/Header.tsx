"use client";

import React from "react";
import { Menu, ShieldCheck } from "lucide-react";
import { useAuth } from "@/providers/AuthProvider";

export function Header({ onMenuClick }: { onMenuClick: () => void }) {
  const { user } = useAuth();

  return (
    <header className="h-16 bg-white border-b border-slate-200/80 px-4 lg:px-8 flex items-center justify-between sticky top-0 z-30">
      <div className="flex items-center gap-3">
        <button
          onClick={onMenuClick}
          className="lg:hidden rounded-lg p-2 text-slate-600 hover:bg-slate-100"
          aria-label="Toggle Menu"
        >
          <Menu className="h-5 w-5" />
        </button>
        <div className="hidden sm:flex items-center gap-2 text-xs font-medium text-sky-700 bg-sky-50 border border-sky-200 px-3 py-1 rounded-full">
          <span className="h-2 w-2 rounded-full bg-emerald-500 animate-pulse" />
          Live Firestore Sync Active
        </div>
      </div>

      <div className="flex items-center gap-3">
        <div className="text-right hidden sm:block">
          <p className="text-sm font-semibold text-slate-900">
            {user?.name || "Administrator"}
          </p>
          <p className="text-xs text-slate-500">{user?.email || "admin@aquapure.in"}</p>
        </div>
        <div className="h-9 w-9 rounded-full bg-sky-100 border border-sky-200 flex items-center justify-center text-sky-700">
          <ShieldCheck className="h-5 w-5" />
        </div>
      </div>
    </header>
  );
}
