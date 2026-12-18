"use client";

import React, { useState, useMemo } from "react";
import { Users, Search, Eye } from "lucide-react";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import type { AppUser, Order } from "@/types";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { formatCurrency, formatDate } from "@/lib/utils";

export default function CustomersPage() {
  const { data: users, loading } = useFirestoreCollection<AppUser>("users");
  const { data: orders } = useFirestoreCollection<Order>("orders");
  const [search, setSearch] = useState("");
  const [selectedCustomer, setSelectedCustomer] = useState<AppUser | null>(null);

  const customers = useMemo(() => {
    return users.filter((u) => {
      const isCust = u.role === "customer";
      const q = search.toLowerCase();
      const matches =
        u.name?.toLowerCase().includes(q) ||
        u.email?.toLowerCase().includes(q) ||
        u.phone?.toLowerCase().includes(q);
      return isCust && matches;
    });
  }, [users, search]);

  const customerOrders = useMemo(() => {
    if (!selectedCustomer) return [];
    return orders.filter((o) => o.userId === selectedCustomer.id);
  }, [orders, selectedCustomer]);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">
          Customer Management
        </h1>
        <p className="text-sm text-slate-500">
          View registered customers, profiles, and their order histories.
        </p>
      </div>

      <div className="relative max-w-md">
        <Search className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
        <input
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search by name, email, or phone..."
          className="w-full rounded-xl border border-slate-200 bg-white pl-10 pr-4 py-2.5 text-sm"
        />
      </div>

      <div className="rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
        {loading ? (
          <TableSkeleton rows={5} cols={4} />
        ) : customers.length === 0 ? (
          <EmptyState
            icon={Users}
            title="No customers found"
            description="Customers who sign up in the Flutter mobile app will appear here."
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-slate-50/80 text-xs uppercase text-slate-500">
                <tr>
                  <th className="px-6 py-3 font-semibold">Customer</th>
                  <th className="px-6 py-3 font-semibold">Phone</th>
                  <th className="px-6 py-3 font-semibold">Orders</th>
                  <th className="px-6 py-3 font-semibold">Joined</th>
                  <th className="px-6 py-3 font-semibold text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {customers.map((c) => {
                  const count = orders.filter((o) => o.userId === c.id).length;
                  return (
                    <tr key={c.id} className="hover:bg-sky-50/40">
                      <td className="px-6 py-3.5">
                        <p className="font-semibold text-slate-900">{c.name}</p>
                        <p className="text-xs text-slate-500">{c.email}</p>
                      </td>
                      <td className="px-6 py-3.5 text-slate-600">{c.phone || "—"}</td>
                      <td className="px-6 py-3.5 font-semibold text-sky-700">
                        {count}
                      </td>
                      <td className="px-6 py-3.5 text-xs text-slate-500">
                        {formatDate(c.createdAt)}
                      </td>
                      <td className="px-6 py-3.5 text-right">
                        <button
                          onClick={() => setSelectedCustomer(c)}
                          className="inline-flex items-center gap-1 rounded-lg px-2.5 py-1.5 text-xs font-semibold text-sky-700 hover:bg-sky-50"
                        >
                          <Eye className="h-3.5 w-3.5" />
                          Profile & Orders
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <Modal
        open={Boolean(selectedCustomer)}
        onClose={() => setSelectedCustomer(null)}
        title={selectedCustomer?.name || "Customer Profile"}
        subtitle={selectedCustomer?.email}
      >
        {selectedCustomer && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-3 bg-slate-50 rounded-xl p-3.5 text-xs">
              <div>
                <span className="text-slate-400 block">Phone</span>
                <span className="font-medium text-slate-900">
                  {selectedCustomer.phone || "—"}
                </span>
              </div>
              <div>
                <span className="text-slate-400 block">Joined</span>
                <span className="font-medium text-slate-900">
                  {formatDate(selectedCustomer.createdAt)}
                </span>
              </div>
            </div>

            <div>
              <h3 className="text-xs font-semibold uppercase text-slate-500 mb-2">
                Order History ({customerOrders.length})
              </h3>
              {customerOrders.length === 0 ? (
                <p className="text-sm text-slate-500 py-4 text-center">
                  No orders placed yet.
                </p>
              ) : (
                <div className="divide-y divide-slate-100 border border-slate-200 rounded-xl">
                  {customerOrders.map((o) => (
                    <div
                      key={o.id}
                      className="flex items-center justify-between px-4 py-2.5 text-sm"
                    >
                      <div>
                        <p className="font-mono text-xs font-semibold text-slate-900">
                          {o.orderRef || o.id}
                        </p>
                        <p className="text-xs text-slate-500">
                          {formatDate(o.createdAt)}
                        </p>
                      </div>
                      <div className="flex items-center gap-3">
                        <span className="font-semibold text-slate-900">
                          {formatCurrency(o.totalAmount)}
                        </span>
                        <StatusBadge status={o.status} />
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
