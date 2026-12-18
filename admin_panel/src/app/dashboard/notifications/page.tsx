"use client";

import React from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { Bell, Send } from "lucide-react";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import { createNotification } from "@/lib/firestore";
import { notificationSchema, type NotificationInput } from "@/schemas";
import type { AppNotification, AppUser } from "@/types";
import { StatusBadge } from "@/components/ui/Badge";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { formatDate } from "@/lib/utils";
import { useToast } from "@/providers/ToastProvider";

export default function NotificationsPage() {
  const { data: notifications, loading } =
    useFirestoreCollection<AppNotification>("notifications");
  const { data: users } = useFirestoreCollection<AppUser>("users");
  const { toast } = useToast();

  const {
    register,
    handleSubmit,
    reset,
    formState: { errors, isSubmitting },
  } = useForm<NotificationInput>({
    resolver: zodResolver(notificationSchema),
    defaultValues: {
      userId: "all",
      targetRole: "all",
      type: "promotion",
    },
  });

  const onSend = async (data: NotificationInput) => {
    try {
      await createNotification({
        userId: data.userId,
        targetRole: data.targetRole,
        title: data.title,
        body: data.body,
        type: data.type,
        referenceId: data.referenceId || "",
      });
      toast({
        type: "success",
        title: "Notification Sent",
        description: "Saved to Firestore and dispatched via FCM.",
      });
      reset({
        userId: "all",
        targetRole: "all",
        type: "promotion",
        title: "",
        body: "",
        referenceId: "",
      });
    } catch (err) {
      toast({
        type: "error",
        title: "Failed to send",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">
          Notification Management
        </h1>
        <p className="text-sm text-slate-500">
          Send order updates, service alerts, and announcements to customers & dealers.
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Send Form */}
        <div className="rounded-2xl bg-white p-6 border border-slate-200/80 shadow-xs h-fit">
          <h2 className="text-base font-semibold text-slate-900 mb-4 flex items-center gap-2">
            <Send className="h-4 w-4 text-sky-600" />
            Dispatch Notification
          </h2>
          <form onSubmit={handleSubmit(onSend)} className="space-y-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Recipient
              </label>
              <select
                {...register("userId")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              >
                <option value="all">All Users (Broadcast)</option>
                {users
                  .filter((u) => u.role !== "admin")
                  .map((u) => (
                    <option key={u.id} value={u.id}>
                      {u.name} ({u.role})
                    </option>
                  ))}
              </select>
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Audience
                </label>
                <select
                  {...register("targetRole")}
                  className="w-full rounded-xl border border-slate-200 px-3 py-2 text-sm"
                >
                  <option value="all">All</option>
                  <option value="customer">Customer</option>
                  <option value="dealer">Dealer</option>
                </select>
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Type
                </label>
                <select
                  {...register("type")}
                  className="w-full rounded-xl border border-slate-200 px-3 py-2 text-sm"
                >
                  <option value="order_update">Order Update</option>
                  <option value="service_update">Service Update</option>
                  <option value="dealer_status">Dealer Status</option>
                  <option value="promotion">Promotion</option>
                  <option value="system">System</option>
                </select>
              </div>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Title
              </label>
              <input
                {...register("title")}
                placeholder="Order Shipped!"
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
              {errors.title && (
                <p className="text-xs text-rose-600 mt-1">{errors.title.message}</p>
              )}
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Message Body
              </label>
              <textarea
                rows={3}
                {...register("body")}
                placeholder="Your AquaPure RO purifier has been dispatched..."
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
              {errors.body && (
                <p className="text-xs text-rose-600 mt-1">{errors.body.message}</p>
              )}
            </div>

            <button
              type="submit"
              disabled={isSubmitting}
              className="w-full rounded-xl bg-sky-600 hover:bg-sky-700 text-white py-2.5 text-sm font-semibold"
            >
              {isSubmitting ? "Sending..." : "Send Notification"}
            </button>
          </form>
        </div>

        {/* Notification History */}
        <div className="lg:col-span-2 rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
          <div className="px-6 py-4 border-b border-slate-100">
            <h2 className="text-base font-semibold text-slate-900">
              Recent Notifications
            </h2>
          </div>
          {loading ? (
            <TableSkeleton rows={5} cols={4} />
          ) : notifications.length === 0 ? (
            <EmptyState
              icon={Bell}
              title="No notifications sent yet"
              description="Order updates and broadcast alerts will appear here."
            />
          ) : (
            <div className="divide-y divide-slate-100">
              {notifications.slice(0, 20).map((n) => (
                <div key={n.id} className="px-6 py-4 hover:bg-sky-50/30">
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="text-sm font-semibold text-slate-900">
                        {n.title}
                      </p>
                      <p className="text-xs text-slate-600 mt-0.5">{n.body}</p>
                    </div>
                    <StatusBadge status={n.type} />
                  </div>
                  <div className="flex items-center gap-3 mt-2 text-[11px] text-slate-400">
                    <span>Target: {n.targetRole}</span>
                    <span>•</span>
                    <span>{formatDate(n.createdAt)}</span>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
