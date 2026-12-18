import { z } from "zod";

export const loginSchema = z.object({
  email: z.string().email("Enter a valid email address"),
  password: z.string().min(6, "Password must be at least 6 characters"),
});

export const productSchema = z.object({
  name: z.string().min(2, "Product name is required"),
  sku: z.string().min(2, "SKU is required"),
  categoryId: z.string().min(1, "Category is required"),
  description: z.string().min(10, "Description must be at least 10 characters"),
  customerPrice: z.coerce.number().min(1, "Customer price must be > 0"),
  dealerPrice: z.coerce.number().min(1, "Dealer wholesale price must be > 0"),
  mrp: z.coerce.number().min(1, "MRP must be > 0"),
  minBulkQty: z.coerce.number().int().min(1, "Min bulk qty must be at least 1"),
  stock: z.coerce.number().int().min(0, "Stock cannot be negative"),
  lowStockThreshold: z.coerce.number().int().min(0).default(5),
  featuresText: z.string().optional(),
  images: z.array(z.string().url()).min(1, "Upload at least 1 product image"),
  isActive: z.boolean().default(true),
  isFeatured: z.boolean().default(false),
});

export const categorySchema = z.object({
  name: z.string().min(2, "Category name is required"),
  description: z.string().optional(),
  isActive: z.boolean().default(true),
  sortOrder: z.coerce.number().int().min(0).default(0),
});

export const notificationSchema = z.object({
  userId: z.string().min(1, "Recipient is required"),
  targetRole: z.enum(["customer", "dealer", "all"]),
  title: z.string().min(3, "Title must be at least 3 characters"),
  body: z.string().min(5, "Message body must be at least 5 characters"),
  type: z.enum(["order_update", "service_update", "dealer_status", "promotion", "system"]),
  referenceId: z.string().optional(),
});

export const serviceUpdateSchema = z.object({
  status: z.enum(["pending", "approved", "rejected", "in_progress", "completed", "cancelled"]),
  technicianName: z.string().optional(),
  technicianPhone: z.string().optional(),
  adminNotes: z.string().optional(),
});

export type LoginInput = z.infer<typeof loginSchema>;
export type ProductInput = z.infer<typeof productSchema>;
export type CategoryInput = z.infer<typeof categorySchema>;
export type NotificationInput = z.infer<typeof notificationSchema>;
export type ServiceUpdateInput = z.infer<typeof serviceUpdateSchema>;
