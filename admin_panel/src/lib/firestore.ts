import {
  collection,
  doc,
  addDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  getDocs,
  query,
  orderBy,
  where,
  onSnapshot,
  serverTimestamp,
  type Unsubscribe,
} from "firebase/firestore";
import { db } from "./firebase";
import type {
  AppUser,
  Dealer,
  Category,
  Product,
  Order,
  OrderItem,
  ServiceBooking,
  AppNotification,
  OrderStatus,
  DealerStatus,
  ServiceStatus,
  AutomationLog,
} from "@/types";
import { generateOrderRef, slugify } from "./utils";

function requireDb() {
  if (!db) {
    throw new Error("Firebase Firestore is not initialized. Check your .env.local configuration.");
  }
  return db;
}

export function subscribeToCollection<T>(
  collectionName: string,
  onData: (items: T[]) => void,
  onError?: (err: Error) => void,
  orderByField = "createdAt"
): Unsubscribe {
  if (!db) {
    onData([]);
    return () => { };
  }
  const q = orderByField
    ? query(collection(db, collectionName), orderBy(orderByField, "desc"))
    : query(collection(db, collectionName));

  return onSnapshot(
    q,
    (snapshot) => {
      const items = snapshot.docs.map((d) => ({
        id: d.id,
        ...d.data(),
      })) as T[];
      onData(items);
    },
    (err) => {
      console.error(`Error listening to ${collectionName}:`, err);
      onError?.(err);
    }
  );
}

// Products
export async function createProduct(
  data: Omit<Product, "id" | "slug" | "createdAt" | "updatedAt">
) {
  const firestore = requireDb();
  const docRef = await addDoc(collection(firestore, "products"), {
    ...data,
    slug: slugify(data.name),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  await setDoc(doc(firestore, "inventory", docRef.id), {
    productId: docRef.id,
    productName: data.name,
    sku: data.sku,
    currentStock: data.stock,
    reservedStock: 0,
    reorderLevel: data.lowStockThreshold,
    lastRestockedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  return docRef.id;
}

export async function updateProduct(id: string, data: Partial<Product>) {
  const firestore = requireDb();
  await updateDoc(doc(firestore, "products", id), {
    ...data,
    ...(data.name ? { slug: slugify(data.name) } : {}),
    updatedAt: serverTimestamp(),
  });
  if (typeof data.stock === "number") {
    await setDoc(
      doc(firestore, "inventory", id),
      {
        productId: id,
        ...(data.name ? { productName: data.name } : {}),
        ...(data.sku ? { sku: data.sku } : {}),
        currentStock: data.stock,
        updatedAt: serverTimestamp(),
      },
      { merge: true }
    );
  }
}

export async function deleteProduct(id: string) {
  const firestore = requireDb();
  await deleteDoc(doc(firestore, "products", id));
  await deleteDoc(doc(firestore, "inventory", id));
}

// Categories
export async function createCategory(
  data: Omit<Category, "id" | "slug" | "createdAt">
) {
  const firestore = requireDb();
  const docRef = await addDoc(collection(firestore, "categories"), {
    ...data,
    slug: slugify(data.name),
    createdAt: serverTimestamp(),
  });
  return docRef.id;
}

export async function deleteCategory(id: string) {
  const firestore = requireDb();
  await deleteDoc(doc(firestore, "categories", id));
}

// Orders
export async function getOrderItems(orderId: string): Promise<OrderItem[]> {
  const firestore = requireDb();
  const q = query(
    collection(firestore, "order_items"),
    where("orderId", "==", orderId)
  );
  const snap = await getDocs(q);
  return snap.docs.map((d) => ({ id: d.id, ...d.data() })) as OrderItem[];
}

export async function updateOrderStatus(
  orderId: string,
  status: OrderStatus,
  orderRef?: string
) {
  const firestore = requireDb();
  const updates: Record<string, unknown> = {
    status,
    updatedAt: serverTimestamp(),
  };
  if (!orderRef) {
    updates.orderRef = generateOrderRef();
  }
  await updateDoc(doc(firestore, "orders", orderId), updates);
}

export async function regenerateOrderRef(orderId: string): Promise<string> {
  const firestore = requireDb();
  const newRef = generateOrderRef();
  await updateDoc(doc(firestore, "orders", orderId), {
    orderRef: newRef,
    updatedAt: serverTimestamp(),
  });
  return newRef;
}

// Dealers
export async function updateDealerStatus(
  dealerId: string,
  status: DealerStatus,
  rejectionReason?: string
) {
  const firestore = requireDb();
  await updateDoc(doc(firestore, "dealers", dealerId), {
    status,
    ...(rejectionReason ? { rejectionReason } : {}),
    ...(status === "approved" ? { approvedAt: serverTimestamp() } : {}),
    updatedAt: serverTimestamp(),
  });
  // Keep users collection role in sync when approved
  if (status === "approved") {
    await updateDoc(doc(firestore, "users", dealerId), {
      role: "dealer",
      updatedAt: serverTimestamp(),
    });
  }
}

// Service Bookings
export async function updateServiceBooking(
  bookingId: string,
  data: {
    status: ServiceStatus;
    technicianName?: string;
    technicianPhone?: string;
    adminNotes?: string;
  }
) {
  const firestore = requireDb();
  await updateDoc(doc(firestore, "service_bookings", bookingId), {
    ...data,
    updatedAt: serverTimestamp(),
  });
}

// Notifications
export async function createNotification(
  data: Omit<AppNotification, "id" | "isRead" | "createdAt">
) {
  const firestore = requireDb();
  const docRef = await addDoc(collection(firestore, "notifications"), {
    ...data,
    isRead: false,
    createdAt: serverTimestamp(),
  });
  return docRef.id;
}

export type { AppUser, Dealer, Category, Product, Order, ServiceBooking, AppNotification, AutomationLog };
