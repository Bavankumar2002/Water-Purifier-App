"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { useAuth } from "@/providers/AuthProvider";
import { Droplets } from "lucide-react";

export default function HomePage() {
  const { user, loading } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (!loading) {
      router.replace(user ? "/dashboard" : "/login");
    }
  }, [user, loading, router]);

  return (
    <div className="min-h-screen flex flex-col items-center justify-center bg-[#f4f8fc]">
      <div className="h-14 w-14 rounded-2xl bg-sky-500/10 border border-sky-200 flex items-center justify-center animate-pulse">
        <Droplets className="h-7 w-7 text-sky-600" />
      </div>
      <p className="text-sm text-slate-500 mt-3 font-medium">
        Loading AquaPure Admin Console...
      </p>
    </div>
  );
}
