export type UserRole = "customer" | "dealer" | "admin";

export type OrderStatus =
  | "pending"
  | "confirmed"
  | "processing"
  | "shipped"
  | "delivered"
  | "cancelled";

export type PaymentStatus = "pending" | "paid" | "failed" | "refunded";

export type DealerStatus = "pending" | "approved" | "rejected" | "suspended";

export type ServiceStatus =
  | "pending"
  | "approved"
  | "rejected"
  | "in_progress"
  | "completed"
  | "cancelled";

export type ServiceType =
  | "installation"
  | "repair"
  | "maintenance"
  | "filter_replacement";

export interface AppUser {
  id: string;
  uid: string;
  name: string;
  email: string;
  phone: string;
  role: UserRole;
  status?: "active" | "inactive" | "suspended";
  fcmToken?: string;
  createdAt?: unknown;
  updatedAt?: unknown;
}

export interface Dealer {
  id: string;
  userId: string;
  businessName: string;
  gstNumber: string;
  licenseNumber?: string;
  contactPerson: string;
  phone: string;
  email: string;
  address: string;
  city: string;
  state: string;
  pincode: string;
  status: DealerStatus;
  rejectionReason?: string;
  approvedAt?: unknown;
  createdAt?: unknown;
  updatedAt?: unknown;
}

export interface Category {
  id: string;
  name: string;
  slug: string;
  description?: string;
  imageUrl?: string;
  isActive: boolean;
  sortOrder: number;
  createdAt?: unknown;
}

export interface Product {
  id: string;
  name: string;
  slug: string;
  sku: string;
  categoryId: string;
  categoryName: string;
  description: string;
  features: string[];
  specifications: Record<string, string>;
  customerPrice: number;
  dealerPrice: number;
  mrp: number;
  minBulkQty: number;
  stock: number;
  lowStockThreshold: number;
  images: string[];
  isActive: boolean;
  isFeatured: boolean;
  createdAt?: unknown;
  updatedAt?: unknown;
}

export interface OrderItem {
  id?: string;
  orderId?: string;
  orderRef?: string;
  productId: string;
  productName: string;
  productImage?: string;
  sku: string;
  quantity: number;
  unitPrice: number;
  totalPrice: number;
}

export interface ShippingAddress {
  fullName: string;
  phone: string;
  line1: string;
  line2?: string;
  city: string;
  state: string;
  pincode: string;
}

export interface Order {
  id: string;
  orderRef: string;
  userId: string;
  userName: string;
  userEmail: string;
  userPhone: string;
  orderType: "customer" | "dealer_bulk";
  dealerId?: string;
  businessName?: string;
  itemsCount: number;
  subtotal: number;
  tax: number;
  shippingFee: number;
  totalAmount: number;
  status: OrderStatus;
  paymentStatus: PaymentStatus;
  paymentMethod: "razorpay" | "cod" | "bank_transfer";
  razorpayOrderId?: string;
  razorpayPaymentId?: string;
  shippingAddress: ShippingAddress;
  notes?: string;
  items?: OrderItem[];
  createdAt?: unknown;
  updatedAt?: unknown;
}

export interface ServiceBooking {
  id: string;
  bookingRef: string;
  userId: string;
  userName: string;
  userPhone: string;
  userEmail?: string;
  productId?: string;
  productName: string;
  serviceType: ServiceType;
  preferredDate: string;
  preferredSlot: string;
  address: string;
  issueDescription: string;
  status: ServiceStatus;
  technicianName?: string;
  technicianPhone?: string;
  adminNotes?: string;
  createdAt?: unknown;
  updatedAt?: unknown;
}

export interface AppNotification {
  id: string;
  userId: string;
  targetRole: "customer" | "dealer" | "admin" | "all";
  title: string;
  body: string;
  type: "order_update" | "service_update" | "dealer_status" | "promotion" | "system";
  referenceId?: string;
  orderRef?: string;
  isRead: boolean;
  createdAt?: unknown;
}

export interface AutomationLog {
  id: string;
  source: string;
  eventType: string;
  igUsername: string;
  message: string;
  aiReply: string;
  intent: string;
  matchedProductId?: string | null;
  status: "success" | "failed" | "escalated";
  createdAt?: unknown;
}
