"use client";

import React, { useMemo } from "react";
import Link from "next/link";
import {
  Users,
  Building2,
  Package,
  ShoppingCart,
  Clock,
  IndianRupee,
  ArrowUpRight,
} from "lucide-react";
import {
  ResponsiveContainer,
  AreaChart,
  Area,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  BarChart,
  Bar,
} from "recharts";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import type { AppUser, Dealer, Product, Order } from "@/types";
import { StatCard } from "@/components/ui/StatCard";
import { StatusBadge } from "@/components/ui/Badge";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { formatCurrency, formatDate } from "@/lib/utils";

export default function DashboardPage() {
  const { data: users, loading: loadingUsers } =
    useFirestoreCollection<AppUser>("users");
  const { data: dealers, loading: loadingDealers } =
    useFirestoreCollection<Dealer>("dealers");
  const { data: products, loading: loadingProducts } =
    useFirestoreCollection<Product>("products");
  const { data: orders, loading: loadingOrders } =
    useFirestoreCollection<Order>("orders");

  const stats = useMemo(() => {
    const customersCount = users.filter((u) => u.role === "customer").length;
    const pendingOrders = orders.filter((o) => o.status === "pending").length;
    const totalRevenue = orders
      .filter((o) => o.status !== "cancelled")
      .reduce((acc, o) => acc + (Number(o.totalAmount) || 0), 0);
    const dealerBulkOrders = orders.filter(
      (o) => o.orderType === "dealer_bulk"
    ).length;

    return {
      customersCount,
      dealersCount: dealers.length,
      productsCount: products.length,
      ordersCount: orders.length,
      pendingOrders,
      totalRevenue,
      dealerBulkOrders,
    };
  }, [users, dealers, products, orders]);

  const chartData = useMemo(() => {
    const map = new Map<
      string,
      { date: string; revenue: number; orders: number }
    >();
    const recent = [...orders].slice(0, 30).reverse();
    for (const o of recent) {
      let label = "Recent";
      if (
        o.createdAt &&
        typeof o.createdAt === "object" &&
        "toDate" in o.createdAt
      ) {
        const d = (o.createdAt as { toDate: () => Date }).toDate();
        label = d.toLocaleDateString("en-IN", { day: "2-digit", month: "short" });
      }
      const prev = map.get(label) || { date: label, revenue: 0, orders: 0 };
      prev.revenue += Number(o.totalAmount) || 0;
      prev.orders += 1;
      map.set(label, prev);
    }
    if (map.size === 0) {
      return [
        { date: "Mon", revenue: 0, orders: 0 },
        { date: "Tue", revenue: 0, orders: 0 },
        { date: "Wed", revenue: 0, orders: 0 },
      ];
    }
    return Array.from(map.values());
  }, [orders]);

  const orderTypeSplit = useMemo(() => {
    const customerOrders = orders.filter(
      (o) => o.orderType !== "dealer_bulk"
    ).length;
    const dealerOrders = orders.filter(
      (o) => o.orderType === "dealer_bulk"
    ).length;
    return [
      { type: "Customer", count: customerOrders },
      { type: "Dealer Bulk", count: dealerOrders },
    ];
  }, [orders]);

  const loading =
    loadingUsers || loadingDealers || loadingProducts || loadingOrders;

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">
            Dashboard Overview
          </h1>
          <p className="text-sm text-slate-500">
            Real-time metrics synchronized across Flutter mobile & Next.js admin.
          </p>
        </div>
        <Link
          href="/dashboard/orders"
          className="inline-flex items-center gap-1.5 rounded-xl bg-sky-600 hover:bg-sky-700 text-white text-sm font-semibold px-4 py-2 transition-colors self-start"
        >
          Manage Orders
          <ArrowUpRight className="h-4 w-4" />
        </Link>
      </div>

      {/* Stat Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-4">
        <StatCard
          title="Customers"
          value={loading ? "—" : stats.customersCount}
          icon={Users}
          accent="sky"
        />
        <StatCard
          title="Dealers"
          value={loading ? "—" : stats.dealersCount}
          icon={Building2}
          accent="indigo"
        />
        <StatCard
          title="Products"
          value={loading ? "—" : stats.productsCount}
          icon={Package}
          accent="sky"
        />
        <StatCard
          title="Total Orders"
          value={loading ? "—" : stats.ordersCount}
          subtitle={`${stats.dealerBulkOrders} dealer bulk`}
          icon={ShoppingCart}
          accent="emerald"
        />
        <StatCard
          title="Pending Orders"
          value={loading ? "—" : stats.pendingOrders}
          icon={Clock}
          accent="amber"
        />
        <StatCard
          title="Total Revenue"
          value={loading ? "—" : formatCurrency(stats.totalRevenue)}
          icon={IndianRupee}
          accent="emerald"
        />
      </div>

      {/* Charts */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 rounded-2xl bg-white p-6 border border-slate-200/80 shadow-xs">
          <h2 className="text-base font-semibold text-slate-900 mb-4">
            Revenue Trend
          </h2>
          <div className="h-72">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={chartData}>
                <defs>
                  <linearGradient id="revGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#0284c7" stopOpacity={0.25} />
                    <stop offset="95%" stopColor="#0284c7" stopOpacity={0} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" />
                <XAxis dataKey="date" tick={{ fontSize: 12 }} stroke="#64748b" />
                <YAxis tick={{ fontSize: 12 }} stroke="#64748b" />
                <Tooltip />
                <Area
                  type="monotone"
                  dataKey="revenue"
                  stroke="#0284c7"
                  strokeWidth={2.5}
                  fillOpacity={1}
                  fill="url(#revGrad)"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="rounded-2xl bg-white p-6 border border-slate-200/80 shadow-xs">
          <h2 className="text-base font-semibold text-slate-900 mb-4">
            Orders by Channel
          </h2>
          <div className="h-72">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={orderTypeSplit}>
                <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" />
                <XAxis dataKey="type" tick={{ fontSize: 12 }} stroke="#64748b" />
                <YAxis allowDecimals={false} tick={{ fontSize: 12 }} stroke="#64748b" />
                <Tooltip />
                <Bar dataKey="count" fill="#0ea5e9" radius={[8, 8, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* Recent Orders */}
      <div className="rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
        <div className="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
          <h2 className="text-base font-semibold text-slate-900">
            Recent Orders (Live)
          </h2>
          <Link
            href="/dashboard/orders"
            className="text-xs font-semibold text-sky-600 hover:text-sky-700"
          >
            View all →
          </Link>
        </div>
        {loadingOrders ? (
          <TableSkeleton rows={5} cols={5} />
        ) : orders.length === 0 ? (
          <div className="p-8 text-center text-sm text-slate-500">
            No orders yet. Orders placed from the Flutter mobile app will appear
            here in real time.
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-slate-50/80 text-xs uppercase text-slate-500">
                <tr>
                  <th className="px-6 py-3 font-semibold">Order Ref</th>
                  <th className="px-6 py-3 font-semibold">Customer / Dealer</th>
                  <th className="px-6 py-3 font-semibold">Type</th>
                  <th className="px-6 py-3 font-semibold">Amount</th>
                  <th className="px-6 py-3 font-semibold">Status</th>
                  <th className="px-6 py-3 font-semibold">Date</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {orders.slice(0, 8).map((order) => (
                  <tr key={order.id} className="hover:bg-sky-50/40">
                    <td className="px-6 py-3.5 font-mono text-xs font-semibold text-slate-900">
                      {order.orderRef || order.id}
                    </td>
                    <td className="px-6 py-3.5">
                      <p className="font-medium text-slate-900">
                        {order.businessName || order.userName}
                      </p>
                      <p className="text-xs text-slate-500">{order.userPhone}</p>
                    </td>
                    <td className="px-6 py-3.5 capitalize text-xs text-slate-600">
                      {order.orderType.replace("_", " ")}
                    </td>
                    <td className="px-6 py-3.5 font-semibold text-slate-900">
                      {formatCurrency(order.totalAmount)}
                    </td>
                    <td className="px-6 py-3.5">
                      <StatusBadge status={order.status} />
                    </td>
                    <td className="px-6 py-3.5 text-xs text-slate-500">
                      {formatDate(order.createdAt)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
