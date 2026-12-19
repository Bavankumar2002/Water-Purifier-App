"use client";

import React, { useState, useMemo } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import {
  Plus,
  Search,
  Pencil,
  Trash2,
  Upload,
  Package,
  FolderPlus,
  X,
} from "lucide-react";
import { useFirestoreCollection } from "@/hooks/useFirestoreCollection";
import {
  createProduct,
  updateProduct,
  deleteProduct,
  createCategory,
  deleteCategory,
} from "@/lib/firestore";
import { uploadImageToCloudinary } from "@/lib/cloudinary";
import {
  productSchema,
  categorySchema,
  type ProductInput,
  type CategoryInput,
} from "@/schemas";
import type { Product, Category } from "@/types";
import { formatCurrency } from "@/lib/utils";
import { Modal } from "@/components/ui/Modal";
import { TableSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { useToast } from "@/providers/ToastProvider";

export default function ProductsPage() {
  const { data: products, loading } =
    useFirestoreCollection<Product>("products");
  const { data: categories } = useFirestoreCollection<Category>(
    "categories",
    ""
  );
  const { toast } = useToast();

  const [search, setSearch] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("all");
  const [productModalOpen, setProductModalOpen] = useState(false);
  const [categoryModalOpen, setCategoryModalOpen] = useState(false);
  const [editingProduct, setEditingProduct] = useState<Product | null>(null);
  const [uploading, setUploading] = useState(false);

  const {
    register,
    handleSubmit,
    reset,
    setValue,
    watch,
    formState: { errors, isSubmitting },
  } = useForm<ProductInput>({
    resolver: zodResolver(productSchema),
    defaultValues: {
      images: [],
      isActive: true,
      isFeatured: false,
      minBulkQty: 5,
      lowStockThreshold: 5,
    },
  });

  const {
    register: regCat,
    handleSubmit: handleCatSubmit,
    reset: resetCat,
    formState: { errors: catErrors, isSubmitting: catSubmitting },
  } = useForm<CategoryInput>({
    resolver: zodResolver(categorySchema),
    defaultValues: { isActive: true, sortOrder: 0 },
  });

  const images = watch("images") || [];

  const filtered = useMemo(() => {
    return products.filter((p) => {
      const matchesSearch =
        p.name.toLowerCase().includes(search.toLowerCase()) ||
        p.sku.toLowerCase().includes(search.toLowerCase());
      const matchesCat =
        categoryFilter === "all" || p.categoryId === categoryFilter;
      return matchesSearch && matchesCat;
    });
  }, [products, search, categoryFilter]);

  const openCreateModal = () => {
    setEditingProduct(null);
    reset({
      name: "",
      sku: "",
      categoryId: categories[0]?.id || "",
      description: "",
      customerPrice: 0,
      dealerPrice: 0,
      mrp: 0,
      minBulkQty: 5,
      stock: 10,
      lowStockThreshold: 5,
      featuresText: "",
      images: [],
      isActive: true,
      isFeatured: false,
    });
    setProductModalOpen(true);
  };

  const openEditModal = (p: Product) => {
    setEditingProduct(p);
    reset({
      name: p.name,
      sku: p.sku,
      categoryId: p.categoryId,
      description: p.description,
      customerPrice: p.customerPrice,
      dealerPrice: p.dealerPrice,
      mrp: p.mrp,
      minBulkQty: p.minBulkQty,
      stock: p.stock,
      lowStockThreshold: p.lowStockThreshold,
      featuresText: (p.features || []).join(", "),
      images: p.images || [],
      isActive: p.isActive,
      isFeatured: p.isFeatured,
    });
    setProductModalOpen(true);
  };

  const handleImageUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const files = e.target.files;
    if (!files || files.length === 0) return;
    setUploading(true);
    try {
      const urls: string[] = [];
      for (const file of Array.from(files)) {
        const url = await uploadImageToCloudinary(file);
        urls.push(url);
      }
      setValue("images", [...images, ...urls], { shouldValidate: true });
      toast({ type: "success", title: "Image uploaded to Cloudinary" });
    } catch (err) {
      toast({
        type: "error",
        title: "Upload failed",
        description: err instanceof Error ? err.message : "Could not upload image",
      });
    } finally {
      setUploading(false);
    }
  };

  const onSaveProduct = async (data: ProductInput) => {
    try {
      const cat = categories.find((c) => c.id === data.categoryId);
      const features = (data.featuresText || "")
        .split(",")
        .map((s) => s.trim())
        .filter(Boolean);

      const payload = {
        name: data.name,
        sku: data.sku,
        categoryId: data.categoryId,
        categoryName: cat?.name || "Water Purifier",
        description: data.description,
        customerPrice: data.customerPrice,
        dealerPrice: data.dealerPrice,
        mrp: data.mrp,
        minBulkQty: data.minBulkQty,
        stock: data.stock,
        lowStockThreshold: data.lowStockThreshold,
        features,
        specifications: editingProduct?.specifications || {},
        images: data.images,
        isActive: data.isActive,
        isFeatured: data.isFeatured,
      };

      if (editingProduct) {
        await updateProduct(editingProduct.id, payload);
        toast({ type: "success", title: "Product updated" });
      } else {
        await createProduct(payload);
        toast({ type: "success", title: "Product created" });
      }
      setProductModalOpen(false);
    } catch (err) {
      toast({
        type: "error",
        title: "Failed to save product",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  const handleDeleteProduct = async (p: Product) => {
    if (!confirm(`Delete "${p.name}"?`)) return;
    try {
      await deleteProduct(p.id);
      toast({ type: "success", title: "Product deleted" });
    } catch (err) {
      toast({
        type: "error",
        title: "Delete failed",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  const onSaveCategory = async (data: CategoryInput) => {
    try {
      await createCategory({
        name: data.name,
        description: data.description,
        isActive: data.isActive,
        sortOrder: data.sortOrder,
      });
      resetCat({ name: "", description: "", isActive: true, sortOrder: 0 });
      toast({ type: "success", title: "Category added" });
    } catch (err) {
      toast({
        type: "error",
        title: "Failed to add category",
        description: err instanceof Error ? err.message : "Unknown error",
      });
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">
            Product & Inventory Management
          </h1>
          <p className="text-sm text-slate-500">
            Manage RO/UV/UF purifiers, customer & dealer wholesale pricing, and stock.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <button
            onClick={() => setCategoryModalOpen(true)}
            className="inline-flex items-center gap-2 rounded-xl border border-slate-200 bg-white hover:bg-slate-50 px-4 py-2 text-sm font-semibold text-slate-700"
          >
            <FolderPlus className="h-4 w-4 text-sky-600" />
            Categories
          </button>
          <button
            onClick={openCreateModal}
            className="inline-flex items-center gap-2 rounded-xl bg-sky-600 hover:bg-sky-700 px-4 py-2 text-sm font-semibold text-white shadow-xs"
          >
            <Plus className="h-4 w-4" />
            Add Product
          </button>
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="h-4 w-4 text-slate-400 absolute left-3.5 top-3" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by product name or SKU..."
            className="w-full rounded-xl border border-slate-200 bg-white pl-10 pr-4 py-2.5 text-sm focus:border-sky-500 focus:outline-none"
          />
        </div>
        <select
          value={categoryFilter}
          onChange={(e) => setCategoryFilter(e.target.value)}
          className="rounded-xl border border-slate-200 bg-white px-4 py-2.5 text-sm focus:border-sky-500 focus:outline-none"
        >
          <option value="all">All Categories</option>
          {categories.map((c) => (
            <option key={c.id} value={c.id}>
              {c.name}
            </option>
          ))}
        </select>
      </div>

      {/* Products Table */}
      <div className="rounded-2xl bg-white border border-slate-200/80 shadow-xs overflow-hidden">
        {loading ? (
          <TableSkeleton rows={5} cols={6} />
        ) : filtered.length === 0 ? (
          <EmptyState
            icon={Package}
            title="No products found"
            description="Add water purifiers, filters, or commercial RO systems to sync with the Flutter app."
            action={
              <button
                onClick={openCreateModal}
                className="rounded-xl bg-sky-600 text-white px-4 py-2 text-sm font-semibold"
              >
                Add First Product
              </button>
            }
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-slate-50/80 text-xs uppercase text-slate-500">
                <tr>
                  <th className="px-6 py-3 font-semibold">Product</th>
                  <th className="px-6 py-3 font-semibold">Category</th>
                  <th className="px-6 py-3 font-semibold">Customer Price</th>
                  <th className="px-6 py-3 font-semibold">Dealer Price</th>
                  <th className="px-6 py-3 font-semibold">Stock</th>
                  <th className="px-6 py-3 font-semibold text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filtered.map((p) => (
                  <tr key={p.id} className="hover:bg-sky-50/40">
                    <td className="px-6 py-3.5">
                      <div className="flex items-center gap-3">
                        <img
                          src={
                            p.images?.[0] ||
                            "https://placehold.co/80x80/e0f2fe/0284c7?text=RO"
                          }
                          alt={p.name}
                          className="h-11 w-11 rounded-xl object-cover border border-slate-200"
                        />
                        <div>
                          <p className="font-semibold text-slate-900">{p.name}</p>
                          <p className="text-xs text-slate-500 font-mono">
                            SKU: {p.sku}
                          </p>
                        </div>
                      </div>
                    </td>
                    <td className="px-6 py-3.5 text-slate-600">{p.categoryName}</td>
                    <td className="px-6 py-3.5 font-semibold text-slate-900">
                      {formatCurrency(p.customerPrice)}
                    </td>
                    <td className="px-6 py-3.5 font-semibold text-sky-700">
                      {formatCurrency(p.dealerPrice)}
                      <span className="block text-[11px] text-slate-400 font-normal">
                        Min {p.minBulkQty} units
                      </span>
                    </td>
                    <td className="px-6 py-3.5">
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold ${p.stock <= (p.lowStockThreshold ?? 5)
                            ? "bg-rose-50 text-rose-700 border border-rose-200"
                            : "bg-emerald-50 text-emerald-700 border border-emerald-200"
                          }`}
                      >
                        {p.stock} in stock
                      </span>
                    </td>
                    <td className="px-6 py-3.5 text-right">
                      <div className="inline-flex items-center gap-1.5">
                        <button
                          onClick={() => openEditModal(p)}
                          className="p-2 rounded-lg text-slate-500 hover:bg-sky-50 hover:text-sky-600"
                        >
                          <Pencil className="h-4 w-4" />
                        </button>
                        <button
                          onClick={() => handleDeleteProduct(p)}
                          className="p-2 rounded-lg text-slate-500 hover:bg-rose-50 hover:text-rose-600"
                        >
                          <Trash2 className="h-4 w-4" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Add/Edit Product Modal */}
      <Modal
        open={productModalOpen}
        onClose={() => setProductModalOpen(false)}
        title={editingProduct ? "Edit Product" : "Add New Product"}
        subtitle="Changes sync immediately to the Flutter mobile catalog."
      >
        <form onSubmit={handleSubmit(onSaveProduct)} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Product Name
              </label>
              <input
                {...register("name")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
                placeholder="AquaPure RO+UV+TDS 12L"
              />
              {errors.name && (
                <p className="text-xs text-rose-600 mt-1">{errors.name.message}</p>
              )}
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                SKU
              </label>
              <input
                {...register("sku")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
                placeholder="AQ-RO-12L"
              />
              {errors.sku && (
                <p className="text-xs text-rose-600 mt-1">{errors.sku.message}</p>
              )}
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Category
              </label>
              <select
                {...register("categoryId")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              >
                <option value="">Select category</option>
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
              {errors.categoryId && (
                <p className="text-xs text-rose-600 mt-1">
                  {errors.categoryId.message}
                </p>
              )}
              {categories.length === 0 && (
                <button
                  type="button"
                  onClick={async () => {
                    await createCategory({
                      name: "Domestic RO+UV",
                      description: "Home water purifiers",
                      isActive: true,
                      sortOrder: 1,
                    });
                    await createCategory({
                      name: "Under-Sink Purifiers",
                      description: "Compact concealed purifiers",
                      isActive: true,
                      sortOrder: 2,
                    });
                    await createCategory({
                      name: "Commercial RO Systems",
                      description: "High-capacity commercial purifiers",
                      isActive: true,
                      sortOrder: 3,
                    });
                    toast({ type: "success", title: "Default categories added" });
                  }}
                  className="mt-1.5 text-xs font-semibold text-sky-600 hover:text-sky-700"
                >
                  + Add Default Categories
                </button>
              )}
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Key Features (comma separated)
              </label>
              <input
                {...register("featuresText")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
                placeholder="RO+UV+UF, 12L Tank, Copper Mineralizer"
              />
            </div>
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                MRP (₹)
              </label>
              <input
                type="number"
                {...register("mrp")}
                className="w-full rounded-xl border border-slate-200 px-3 py-2 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Customer Price (₹)
              </label>
              <input
                type="number"
                {...register("customerPrice")}
                className="w-full rounded-xl border border-slate-200 px-3 py-2 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Dealer Price (₹)
              </label>
              <input
                type="number"
                {...register("dealerPrice")}
                className="w-full rounded-xl border border-slate-200 px-3 py-2 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Min Bulk Qty
              </label>
              <input
                type="number"
                {...register("minBulkQty")}
                className="w-full rounded-xl border border-slate-200 px-3 py-2 text-sm"
              />
            </div>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Stock Quantity
              </label>
              <input
                type="number"
                {...register("stock")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Low Stock Alert Threshold
              </label>
              <input
                type="number"
                {...register("lowStockThreshold")}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Description
            </label>
            <textarea
              rows={3}
              {...register("description")}
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              placeholder="Detailed purifier specifications and warranty..."
            />
            {errors.description && (
              <p className="text-xs text-rose-600 mt-1">
                {errors.description.message}
              </p>
            )}
          </div>

          {/* Cloudinary Image Upload */}
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1.5">
              Product Images (Cloudinary)
            </label>
            <div className="flex flex-wrap gap-3 items-center">
              {images.map((url, idx) => (
                <div key={url + idx} className="relative h-16 w-16">
                  <img
                    src={url}
                    alt="Product"
                    className="h-16 w-16 rounded-xl object-cover border border-slate-200"
                  />
                  <button
                    type="button"
                    onClick={() =>
                      setValue(
                        "images",
                        images.filter((_, i) => i !== idx),
                        { shouldValidate: true }
                      )
                    }
                    className="absolute -top-1.5 -right-1.5 h-5 w-5 rounded-full bg-rose-500 text-white flex items-center justify-center"
                  >
                    <X className="h-3 w-3" />
                  </button>
                </div>
              ))}
              <label className="h-16 px-4 rounded-xl border-2 border-dashed border-sky-300 bg-sky-50/50 hover:bg-sky-50 flex items-center gap-2 text-xs font-semibold text-sky-700 cursor-pointer">
                <Upload className="h-4 w-4" />
                {uploading ? "Uploading..." : "Upload Image"}
                <input
                  type="file"
                  accept="image/*"
                  multiple
                  onChange={handleImageUpload}
                  className="hidden"
                />
              </label>
            </div>
            {errors.images && (
              <p className="text-xs text-rose-600 mt-1">
                {errors.images.message}
              </p>
            )}
          </div>

          <div className="flex items-center gap-6 pt-1">
            <label className="flex items-center gap-2 text-sm text-slate-700">
              <input type="checkbox" {...register("isActive")} />
              Active in Catalog
            </label>
            <label className="flex items-center gap-2 text-sm text-slate-700">
              <input type="checkbox" {...register("isFeatured")} />
              Featured Product
            </label>
          </div>

          <div className="flex justify-end gap-3 pt-4 border-t border-slate-100">
            <button
              type="button"
              onClick={() => setProductModalOpen(false)}
              className="rounded-xl border border-slate-200 px-4 py-2 text-sm font-semibold text-slate-600"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={isSubmitting || uploading}
              className="rounded-xl bg-sky-600 hover:bg-sky-700 text-white px-5 py-2 text-sm font-semibold disabled:opacity-60"
            >
              {isSubmitting ? "Saving..." : "Save Product"}
            </button>
          </div>
        </form>
      </Modal>

      {/* Categories Modal */}
      <Modal
        open={categoryModalOpen}
        onClose={() => setCategoryModalOpen(false)}
        title="Manage Product Categories"
        maxWidth="max-w-lg"
      >
        <div className="space-y-5">
          <form onSubmit={handleCatSubmit(onSaveCategory)} className="space-y-3">
            <div>
              <input
                {...regCat("name")}
                placeholder="Category name (e.g., Commercial RO)"
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
              {catErrors.name && (
                <p className="text-xs text-rose-600 mt-1">
                  {catErrors.name.message}
                </p>
              )}
            </div>
            <div className="flex gap-2">
              <input
                {...regCat("description")}
                placeholder="Short description (optional)"
                className="flex-1 rounded-xl border border-slate-200 px-3.5 py-2 text-sm"
              />
              <button
                type="submit"
                disabled={catSubmitting}
                className="rounded-xl bg-sky-600 text-white px-4 py-2 text-sm font-semibold"
              >
                Add
              </button>
            </div>
          </form>

          <div className="divide-y divide-slate-100 border border-slate-200 rounded-xl overflow-hidden">
            {categories.length === 0 ? (
              <p className="p-4 text-xs text-slate-500 text-center">
                No categories created yet.
              </p>
            ) : (
              categories.map((c) => (
                <div
                  key={c.id}
                  className="flex items-center justify-between px-4 py-2.5 bg-white"
                >
                  <div>
                    <p className="text-sm font-medium text-slate-900">{c.name}</p>
                    {c.description && (
                      <p className="text-xs text-slate-500">{c.description}</p>
                    )}
                  </div>
                  <button
                    onClick={() => deleteCategory(c.id)}
                    className="p-1.5 text-slate-400 hover:text-rose-600"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
              ))
            )}
          </div>
        </div>
      </Modal>
    </div>
  );
}
