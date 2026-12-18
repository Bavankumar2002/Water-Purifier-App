"use client";

import React, { useState, useMemo } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { Wrench, Search, CheckCircle, XCircle, Sliders } from "lucide-react";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import { updateServiceBooking } from "@/lib/firestore";
import { serviceUpdateSchema, type ServiceUpdateInput } from "@/schemas";
import type { ServiceBooking, ServiceStatus } from "@/types";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { formatDate } from "@/lib/utils";
import { useToast } from "@/providers/ToastProvider";

export default function ServicesPage() {
  const { data: bookings, loading } =
    useFirestoreCollection<ServiceBooking>("service_bookings");
  const { toast } = useToast();

  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [selected, setSelected] = useState<ServiceBooking | null>(null);

  const {
    register,
    handleSubmit,
    reset,
    formState: { isSubmitting },
  } = useForm<ServiceUpdateInput>({
    resolver: zodResolver(serviceUpdateSchema),
  });

  const filtered = useMemo(() => {
    return bookings.filter((b) => {
      const q = search.toLowerCase();
      const matchesSearch =
        (b.bookingRef || b.id).toLowerCase().includes(q) ||
        b.userName.toLowerCase().includes(q) ||
        b.productName.toLowerCase().includes(q);
      const matchesStatus =
        statusFilter === "all" || b.status === statusFilter;
      return matchesSearch && matchesStatus;
    });
  }, [bookings, search, statusFilter]);

  const quickStatus = async (b: ServiceBooking, status: ServiceStatus) => {
    try {
      await updateServiceBooking(b.id, { status });
      toast({
        type: "success",
        title: `Service ${status}`,
        description: `Booking ${b.bookingRef || b.id} updated.`,
      });
    } catch (err) {
      toast({
        type: "error",
        title: "Update failed",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  const openManage = (b: ServiceBooking) => {
    setSelected(b);
    reset({
      status: b.status,
      technicianName: b.technicianName || "",
      technicianPhone: b.technicianPhone || "",
      adminNotes: b.adminNotes || "",
    });
  };

  const onSave = async (data: ServiceUpdateInput) => {
    if (!selected) return;
    try {
      await updateServiceBooking(selected.id, data);
      toast({ type: "success", title: "Service booking updated" });
      setSelected(null);
    } catch (err) {
      toast({
        type: "error",
        title: "Update failed",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">
          Service & Installation Bookings
        </h1>
        <p className="text-sm text-slate-500">
          Approve or reject installation, repair, and filter replacement bookings.
        </p>
      </div>

      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by booking ref, customer, or product..."
            className="w-full rounded-xl border border-slate-200 bg-white pl-10 pr-4 py-2.5 text-sm"
          />
        </div>
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-xl border border-slate-200 bg-white px-4 py-2.5 text-sm"
        >
          <option value="all">All Statuses</option>
          <option value="pending">Pending</option>
          <option value="approved">Approved</option>
          <option value="in_progress">In Progress</option>
          <option value="completed">Completed</option>
          <option value="rejected">Rejected</option>
        </select>
      </div>

      <div className="rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
        {loading ? (
          <TableSkeleton rows={5} cols={6} />
        ) : filtered.length === 0 ? (
          <EmptyState
            icon={Wrench}
            title="No service bookings found"
            description="Installation and repair requests from the Flutter app will appear here."
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-slate-50/80 text-xs uppercase text-slate-500">
                <tr>
                  <th className="px-6 py-3 font-semibold">Booking Ref</th>
                  <th className="px-6 py-3 font-semibold">Customer</th>
                  <th className="px-6 py-3 font-semibold">Service & Product</th>
                  <th className="px-6 py-3 font-semibold">Schedule</th>
                  <th className="px-6 py-3 font-semibold">Status</th>
                  <th className="px-6 py-3 font-semibold text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filtered.map((b) => (
                  <tr key={b.id} className="hover:bg-sky-50/40">
                    <td className="px-6 py-3.5 font-mono text-xs font-semibold text-slate-900">
                      {b.bookingRef || b.id}
                    </td>
                    <td className="px-6 py-3.5">
                      <p className="font-medium text-slate-900">{b.userName}</p>
                      <p className="text-xs text-slate-500">{b.userPhone}</p>
                    </td>
                    <td className="px-6 py-3.5">
                      <p className="font-medium text-slate-900 capitalize">
                        {b.serviceType.replace("_", " ")}
                      </p>
                      <p className="text-xs text-slate-500">{b.productName}</p>
                    </td>
                    <td className="px-6 py-3.5 text-xs text-slate-600">
                      <p>{b.preferredDate}</p>
                      <p className="text-slate-400">{b.preferredSlot}</p>
                    </td>
                    <td className="px-6 py-3.5">
                      <StatusBadge status={b.status} />
                    </td>
                    <td className="px-6 py-3.5 text-right space-x-1">
                      {b.status === "pending" && (
                        <>
                          <button
                            onClick={() => quickStatus(b, "approved")}
                            className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 hover:bg-emerald-100 text-emerald-700 px-2.5 py-1 text-xs font-semibold"
                          >
                            <CheckCircle className="h-3.5 w-3.5" />
                            Approve
                          </button>
                          <button
                            onClick={() => quickStatus(b, "rejected")}
                            className="inline-flex items-center gap-1 rounded-lg bg-rose-50 hover:bg-rose-100 text-rose-700 px-2.5 py-1 text-xs font-semibold"
                          >
                            <XCircle className="h-3.5 w-3.5" />
                            Reject
                          </button>
                        </>
                      )}
                      <button
                        onClick={() => openManage(b)}
                        className="inline-flex items-center gap-1 rounded-lg text-sky-700 hover:bg-sky-50 px-2.5 py-1 text-xs font-semibold"
                      >
                        <Sliders className="h-3.5 w-3.5" />
                        Manage
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <Modal
        open={Boolean(selected)}
        onClose={() => setSelected(null)}
        title={`Manage Service ${selected?.bookingRef || ""}`}
        subtitle={`Requested ${formatDate(selected?.createdAt)}`}
        maxWidth="max-w-lg"
      >
        {selected && (
          <form onSubmit={handleSubmit(onSave)} className="space-y-4">
            <div className="bg-slate-50 rounded-xl p-3.5 text-xs space-y-1">
              <p className="font-semibold text-slate-900">
                Address: {selected.address}
              </p>
              <p className="text-slate-600">
                Issue: {selected.issueDescription || "Standard service request"}
              </p>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Status
              </label>
              <select
                {...register("status")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              >
                <option value="pending">Pending</option>
                <option value="approved">Approved</option>
                <option value="in_progress">In Progress</option>
                <option value="completed">Completed</option>
                <option value="rejected">Rejected</option>
                <option value="cancelled">Cancelled</option>
              </select>
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Technician Name
                </label>
                <input
                  {...register("technicianName")}
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
                  placeholder="Ramesh Kumar"
                />
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Technician Phone
                </label>
                <input
                  {...register("technicianPhone")}
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
                  placeholder="+91 98765 43210"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Admin Notes
              </label>
              <textarea
                rows={2}
                {...register("adminNotes")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setSelected(null)}
                className="rounded-xl border border-slate-200 px-4 py-2 text-sm font-semibold text-slate-600"
              >
                Cancel
              </button>
              <button
                type="submit"
                disabled={isSubmitting}
                className="rounded-xl bg-sky-600 text-white px-5 py-2 text-sm font-semibold"
              >
                {isSubmitting ? "Updating..." : "Save Changes"}
              </button>
            </div>
          </form>
        )}
      </Modal>
    </div>
  );
}
