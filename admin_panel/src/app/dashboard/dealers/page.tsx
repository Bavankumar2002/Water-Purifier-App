"use client";

import React, { useState, useMemo } from "react";
import { Building2, CheckCircle, XCircle, Eye, Search } from "lucide-react";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import { updateDealerStatus } from "@/lib/firestore";
import type { Dealer, DealerStatus } from "@/types";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { formatDate } from "@/lib/utils";
import { useToast } from "@/providers/ToastProvider";

export default function DealersPage() {
  const { data: dealers, loading } = useFirestoreCollection<Dealer>("dealers");
  const { toast } = useToast();
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [selectedDealer, setSelectedDealer] = useState<Dealer | null>(null);

  const filtered = useMemo(() => {
    return dealers.filter((d) => {
      const q = search.toLowerCase();
      const matchesSearch =
        d.businessName.toLowerCase().includes(q) ||
        d.contactPerson.toLowerCase().includes(q) ||
        d.gstNumber.toLowerCase().includes(q);
      const matchesStatus =
        statusFilter === "all" || d.status === statusFilter;
      return matchesSearch && matchesStatus;
    });
  }, [dealers, search, statusFilter]);

  const handleStatus = async (
    dealer: Dealer,
    status: DealerStatus,
    reason?: string
  ) => {
    try {
      await updateDealerStatus(dealer.id, status, reason);
      if (selectedDealer?.id === dealer.id) {
        setSelectedDealer({ ...dealer, status });
      }
      toast({
        type: "success",
        title: `Dealer ${status}`,
        description: `${dealer.businessName} is now ${status}.`,
      });
    } catch (err) {
      toast({
        type: "error",
        title: "Failed to update dealer",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">Dealer Management</h1>
        <p className="text-sm text-slate-500">
          Review dealer registrations, verify GST details, and approve wholesale access.
        </p>
      </div>

      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search business name, contact person, or GST..."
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
          <option value="rejected">Rejected</option>
          <option value="suspended">Suspended</option>
        </select>
      </div>

      <div className="rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
        {loading ? (
          <TableSkeleton rows={5} cols={5} />
        ) : filtered.length === 0 ? (
          <EmptyState
            icon={Building2}
            title="No dealer registrations found"
            description="Dealers registering via the Flutter mobile app will appear here for approval."
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-slate-50/80 text-xs uppercase text-slate-500">
                <tr>
                  <th className="px-6 py-3 font-semibold">Business</th>
                  <th className="px-6 py-3 font-semibold">GST / License</th>
                  <th className="px-6 py-3 font-semibold">Location</th>
                  <th className="px-6 py-3 font-semibold">Status</th>
                  <th className="px-6 py-3 font-semibold text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filtered.map((d) => (
                  <tr key={d.id} className="hover:bg-sky-50/40">
                    <td className="px-6 py-3.5">
                      <p className="font-semibold text-slate-900">
                        {d.businessName}
                      </p>
                      <p className="text-xs text-slate-500">
                        {d.contactPerson} • {d.phone}
                      </p>
                    </td>
                    <td className="px-6 py-3.5 font-mono text-xs text-slate-700">
                      {d.gstNumber}
                    </td>
                    <td className="px-6 py-3.5 text-xs text-slate-600">
                      {d.city}, {d.state}
                    </td>
                    <td className="px-6 py-3.5">
                      <StatusBadge status={d.status} />
                    </td>
                    <td className="px-6 py-3.5 text-right space-x-1">
                      {d.status !== "approved" && (
                        <button
                          onClick={() => handleStatus(d, "approved")}
                          className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 hover:bg-emerald-100 text-emerald-700 px-2.5 py-1 text-xs font-semibold"
                        >
                          <CheckCircle className="h-3.5 w-3.5" />
                          Approve
                        </button>
                      )}
                      {d.status !== "rejected" && (
                        <button
                          onClick={() =>
                            handleStatus(d, "rejected", "Verification failed")
                          }
                          className="inline-flex items-center gap-1 rounded-lg bg-rose-50 hover:bg-rose-100 text-rose-700 px-2.5 py-1 text-xs font-semibold"
                        >
                          <XCircle className="h-3.5 w-3.5" />
                          Reject
                        </button>
                      )}
                      <button
                        onClick={() => setSelectedDealer(d)}
                        className="inline-flex items-center gap-1 rounded-lg text-sky-700 hover:bg-sky-50 px-2.5 py-1 text-xs font-semibold"
                      >
                        <Eye className="h-3.5 w-3.5" />
                        View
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
        open={Boolean(selectedDealer)}
        onClose={() => setSelectedDealer(null)}
        title={selectedDealer?.businessName || "Dealer Details"}
        subtitle={`Registered ${formatDate(selectedDealer?.createdAt)}`}
      >
        {selectedDealer && (
          <div className="space-y-4 text-sm">
            <div className="grid grid-cols-2 gap-4">
              <div>
                <p className="text-xs text-slate-400">Contact Person</p>
                <p className="font-medium text-slate-900">
                  {selectedDealer.contactPerson}
                </p>
              </div>
              <div>
                <p className="text-xs text-slate-400">Status</p>
                <StatusBadge status={selectedDealer.status} />
              </div>
              <div>
                <p className="text-xs text-slate-400">Email</p>
                <p className="text-slate-700">{selectedDealer.email}</p>
              </div>
              <div>
                <p className="text-xs text-slate-400">Phone</p>
                <p className="text-slate-700">{selectedDealer.phone}</p>
              </div>
              <div>
                <p className="text-xs text-slate-400">GST Number</p>
                <p className="font-mono text-slate-900">
                  {selectedDealer.gstNumber}
                </p>
              </div>
              <div>
                <p className="text-xs text-slate-400">Address</p>
                <p className="text-slate-700">
                  {selectedDealer.address}, {selectedDealer.city},{" "}
                  {selectedDealer.state} - {selectedDealer.pincode}
                </p>
              </div>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
