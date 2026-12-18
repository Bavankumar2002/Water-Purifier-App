"use client";

import React, { useState, useMemo } from "react";
import { Search, ShoppingCart, Eye, RefreshCw } from "lucide-react";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import {
  getOrderItems,
  updateOrderStatus,
  regenerateOrderRef,
} from "@/lib/firestore";
import type { Order, OrderItem, OrderStatus } from "@/types";
import { formatCurrency, formatDate } from "@/lib/utils";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { useToast } from "@/providers/ToastProvider";

const ORDER_STATUSES: OrderStatus[] = [
  "pending",
  "confirmed",
  "processing",
  "shipped",
  "delivered",
  "cancelled",
];

export default function OrdersPage() {
  const { data: orders, loading } = useFirestoreCollection<Order>("orders");
  const { toast } = useToast();

  const [search, setSearch] = useState("");
  const [typeFilter, setTypeFilter] = useState<"all" | "customer" | "dealer_bulk">("all");
  const [statusFilter, setStatusFilter] = useState<string>("all");
  const [selectedOrder, setSelectedOrder] = useState<Order | null>(null);
  const [orderItems, setOrderItems] = useState<OrderItem[]>([]);
  const [loadingItems, setLoadingItems] = useState(false);

  const filtered = useMemo(() => {
    return orders.filter((o) => {
      const q = search.toLowerCase();
      const matchesSearch =
        (o.orderRef || o.id).toLowerCase().includes(q) ||
        (o.userName || "").toLowerCase().includes(q) ||
        (o.businessName || "").toLowerCase().includes(q) ||
        (o.userPhone || "").toLowerCase().includes(q);
      const matchesType = typeFilter === "all" || o.orderType === typeFilter;
      const matchesStatus = statusFilter === "all" || o.status === statusFilter;
      return matchesSearch && matchesType && matchesStatus;
    });
  }, [orders, search, typeFilter, statusFilter]);

  const openDetails = async (order: Order) => {
    setSelectedOrder(order);
    setLoadingItems(true);
    try {
      const items = await getOrderItems(order.id);
      setOrderItems(items);
    } catch {
      setOrderItems(order.items || []);
    } finally {
      setLoadingItems(false);
    }
  };

  const handleStatusChange = async (order: Order, status: OrderStatus) => {
    try {
      await updateOrderStatus(order.id, status, order.orderRef);
      if (selectedOrder?.id === order.id) {
        setSelectedOrder({ ...order, status });
      }
      toast({
        type: "success",
        title: "Order status updated",
        description: `${order.orderRef || order.id} marked as ${status}.`,
      });
    } catch (err) {
      toast({
        type: "error",
        title: "Update failed",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  const handleRegenerateRef = async (order: Order) => {
    try {
      const newRef = await regenerateOrderRef(order.id);
      if (selectedOrder?.id === order.id) {
        setSelectedOrder({ ...order, orderRef: newRef });
      }
      toast({
        type: "success",
        title: "Order Reference Generated",
        description: `New reference: ${newRef}`,
      });
    } catch (err) {
      toast({
        type: "error",
        title: "Failed to generate reference",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">Order Management</h1>
        <p className="text-sm text-slate-500">
          Real-time customer & dealer bulk orders synced with the Flutter app.
        </p>
      </div>

      {/* Search & Filters */}
      <div className="flex flex-col md:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by Order Ref, customer name, dealer, or phone..."
            className="w-full rounded-xl border border-slate-200 bg-white pl-10 pr-4 py-2.5 text-sm focus:border-sky-500 focus:outline-none"
          />
        </div>
        <select
          value={typeFilter}
          onChange={(e) =>
            setTypeFilter(e.target.value as "all" | "customer" | "dealer_bulk")
          }
          className="rounded-xl border border-slate-200 bg-white px-4 py-2.5 text-sm"
        >
          <option value="all">All Order Types</option>
          <option value="customer">Customer Orders</option>
          <option value="dealer_bulk">Dealer Bulk Orders</option>
        </select>
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-xl border border-slate-200 bg-white px-4 py-2.5 text-sm"
        >
          <option value="all">All Statuses</option>
          {ORDER_STATUSES.map((s) => (
            <option key={s} value={s} className="capitalize">
              {s}
            </option>
          ))}
        </select>
      </div>

      {/* Table */}
      <div className="rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
        {loading ? (
          <TableSkeleton rows={6} cols={6} />
        ) : filtered.length === 0 ? (
          <EmptyState
            icon={ShoppingCart}
            title="No orders match your filters"
            description="Orders placed by customers or dealers in Flutter will appear here automatically."
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-slate-50/80 text-xs uppercase text-slate-500">
                <tr>
                  <th className="px-6 py-3 font-semibold">Order Ref</th>
                  <th className="px-6 py-3 font-semibold">Customer / Dealer</th>
                  <th className="px-6 py-3 font-semibold">Channel</th>
                  <th className="px-6 py-3 font-semibold">Total</th>
                  <th className="px-6 py-3 font-semibold">Payment</th>
                  <th className="px-6 py-3 font-semibold">Status</th>
                  <th className="px-6 py-3 font-semibold text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filtered.map((o) => (
                  <tr key={o.id} className="hover:bg-sky-50/40">
                    <td className="px-6 py-3.5">
                      <span className="font-mono text-xs font-semibold text-slate-900">
                        {o.orderRef || o.id}
                      </span>
                      <span className="block text-[11px] text-slate-400">
                        {formatDate(o.createdAt)}
                      </span>
                    </td>
                    <td className="px-6 py-3.5">
                      <p className="font-medium text-slate-900">
                        {o.businessName || o.userName}
                      </p>
                      <p className="text-xs text-slate-500">{o.userPhone}</p>
                    </td>
                    <td className="px-6 py-3.5">
                      <span
                        className={`text-xs font-medium px-2.5 py-0.5 rounded-full ${
                          o.orderType === "dealer_bulk"
                            ? "bg-indigo-50 text-indigo-700"
                            : "bg-sky-50 text-sky-700"
                        }`}
                      >
                        {o.orderType === "dealer_bulk" ? "Dealer Bulk" : "Customer"}
                      </span>
                    </td>
                    <td className="px-6 py-3.5 font-semibold text-slate-900">
                      {formatCurrency(o.totalAmount)}
                    </td>
                    <td className="px-6 py-3.5">
                      <StatusBadge status={o.paymentStatus} />
                    </td>
                    <td className="px-6 py-3.5">
                      <select
                        value={o.status}
                        onChange={(e) =>
                          handleStatusChange(o, e.target.value as OrderStatus)
                        }
                        className="rounded-lg border border-slate-200 bg-white px-2.5 py-1 text-xs font-medium capitalize"
                      >
                        {ORDER_STATUSES.map((s) => (
                          <option key={s} value={s}>
                            {s}
                          </option>
                        ))}
                      </select>
                    </td>
                    <td className="px-6 py-3.5 text-right">
                      <button
                        onClick={() => openDetails(o)}
                        className="inline-flex items-center gap-1 rounded-lg px-2.5 py-1.5 text-xs font-semibold text-sky-700 hover:bg-sky-50"
                      >
                        <Eye className="h-3.5 w-3.5" />
                        Details
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Order Details Modal */}
      <Modal
        open={Boolean(selectedOrder)}
        onClose={() => setSelectedOrder(null)}
        title={`Order ${selectedOrder?.orderRef || selectedOrder?.id || ""}`}
        subtitle={`Firestore ID: ${selectedOrder?.id || ""}`}
      >
        {selectedOrder && (
          <div className="space-y-5">
            <div className="flex flex-wrap items-center justify-between gap-2 bg-sky-50/70 border border-sky-100 rounded-xl p-3.5">
              <div className="flex items-center gap-2">
                <StatusBadge status={selectedOrder.status} />
                <StatusBadge status={selectedOrder.paymentStatus} />
                <span className="text-xs text-slate-600 uppercase font-medium">
                  {selectedOrder.paymentMethod}
                </span>
              </div>
              <button
                onClick={() => handleRegenerateRef(selectedOrder)}
                className="inline-flex items-center gap-1.5 text-xs font-semibold text-sky-700 hover:text-sky-800"
              >
                <RefreshCw className="h-3.5 w-3.5" />
                Generate Order Ref
              </button>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-sm">
              <div className="rounded-xl border border-slate-200 p-3.5">
                <p className="text-xs font-semibold uppercase text-slate-400 mb-1">
                  Customer / Dealer
                </p>
                <p className="font-semibold text-slate-900">
                  {selectedOrder.businessName || selectedOrder.userName}
                </p>
                <p className="text-xs text-slate-600">{selectedOrder.userEmail}</p>
                <p className="text-xs text-slate-600">{selectedOrder.userPhone}</p>
              </div>
              <div className="rounded-xl border border-slate-200 p-3.5">
                <p className="text-xs font-semibold uppercase text-slate-400 mb-1">
                  Shipping Address
                </p>
                <p className="text-xs text-slate-700">
                  {selectedOrder.shippingAddress?.line1}
                  {selectedOrder.shippingAddress?.line2
                    ? `, ${selectedOrder.shippingAddress.line2}`
                    : ""}
                </p>
                <p className="text-xs text-slate-700">
                  {selectedOrder.shippingAddress?.city},{" "}
                  {selectedOrder.shippingAddress?.state} -{" "}
                  {selectedOrder.shippingAddress?.pincode}
                </p>
              </div>
            </div>

            <div>
              <h3 className="text-xs font-semibold uppercase text-slate-500 mb-2">
                Order Items
              </h3>
              {loadingItems ? (
                <TableSkeleton rows={2} cols={3} />
              ) : (
                <div className="border border-slate-200 rounded-xl divide-y divide-slate-100">
                  {orderItems.map((item, i) => (
                    <div
                      key={item.id || i}
                      className="flex items-center justify-between px-4 py-2.5 text-sm"
                    >
                      <div>
                        <p className="font-medium text-slate-900">
                          {item.productName}
                        </p>
                        <p className="text-xs text-slate-500">
                          {item.quantity} × {formatCurrency(item.unitPrice)}
                        </p>
                      </div>
                      <p className="font-semibold text-slate-900">
                        {formatCurrency(item.totalPrice)}
                      </p>
                    </div>
                  ))}
                </div>
              )}
            </div>

            <div className="flex justify-between items-center pt-3 border-t border-slate-100 text-sm">
              <span className="text-slate-500">Total Amount</span>
              <span className="text-lg font-bold text-slate-900">
                {formatCurrency(selectedOrder.totalAmount)}
              </span>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
