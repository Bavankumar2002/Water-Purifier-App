import * as admin from "firebase-admin";
import {
  onDocumentCreated,
  onDocumentUpdated,
} from "firebase-functions/v2/firestore";
import { onRequest } from "firebase-functions/v2/https";

admin.initializeApp();
const db = admin.firestore();

async function sendFcmToUser(
  userId: string,
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<void> {
  if (!userId || userId === "all") return;
  const userSnap = await db.collection("users").doc(userId).get();
  const fcmToken = userSnap.data()?.fcmToken as string | undefined;
  if (!fcmToken) return;

  try {
    await admin.messaging().send({
      token: fcmToken,
      notification: { title, body },
      data: data ?? {},
      android: {
        priority: "high",
        notification: {
          channelId: "aquapure_updates",
        },
      },
    });
  } catch (err) {
    console.error(`FCM send failed for user ${userId}:`, err);
  }
}

/**
 * Triggered when a new order is placed from Flutter mobile app.
 * - Ensures inventory is synced
 * - Sends order confirmation notification to the customer/dealer
 */
export const onOrderCreated = onDocumentCreated(
  "orders/{orderId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const order = snap.data();
    const orderId = event.params.orderId;
    const orderRef = (order.orderRef as string) || orderId;
    const userId = order.userId as string;

    // Fetch order items to update stock & inventory
    const itemsSnap = await db
      .collection("order_items")
      .where("orderId", "==", orderId)
      .get();

    const batch = db.batch();
    for (const itemDoc of itemsSnap.docs) {
      const item = itemDoc.data();
      const productId = item.productId as string;
      const qty = Number(item.quantity || 0);
      if (productId && qty > 0) {
        const productRef = db.collection("products").doc(productId);
        batch.update(productRef, {
          stock: admin.firestore.FieldValue.increment(-qty),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        const invRef = db.collection("inventory").doc(productId);
        batch.set(
          invRef,
          {
            productId,
            productName: item.productName || "",
            sku: item.sku || "",
            currentStock: admin.firestore.FieldValue.increment(-qty),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );
      }
    }

    const notifRef = db.collection("notifications").doc();
    const title = "Order Placed Successfully";
    const body = `Your order ${orderRef} has been received and is pending confirmation.`;
    batch.set(notifRef, {
      userId,
      targetRole: order.orderType === "dealer_bulk" ? "dealer" : "customer",
      title,
      body,
      type: "order_update",
      referenceId: orderId,
      orderRef,
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await sendFcmToUser(userId, title, body, {
      type: "order_update",
      orderId,
      orderRef,
    });
  }
);

/**
 * Triggered when Admin updates an order status in Next.js Admin Panel.
 * Syncs notification & pushes FCM to the Flutter app user.
 */
export const onOrderUpdated = onDocumentUpdated(
  "orders/{orderId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    if (before.status === after.status) return;

    const orderId = event.params.orderId;
    const orderRef = (after.orderRef as string) || orderId;
    const userId = after.userId as string;
    const newStatus = String(after.status).toUpperCase();

    const title = `Order ${orderRef} Updated`;
    const body = `Your order status is now ${newStatus}.`;

    await db.collection("notifications").add({
      userId,
      targetRole: after.orderType === "dealer_bulk" ? "dealer" : "customer",
      title,
      body,
      type: "order_update",
      referenceId: orderId,
      orderRef,
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await sendFcmToUser(userId, title, body, {
      type: "order_update",
      orderId,
      orderRef,
      status: String(after.status),
    });
  }
);

/**
 * Triggered when Admin updates a service booking status.
 */
export const onServiceBookingUpdated = onDocumentUpdated(
  "service_bookings/{bookingId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    if (before.status === after.status) return;

    const bookingId = event.params.bookingId;
    const bookingRef = (after.bookingRef as string) || bookingId;
    const userId = after.userId as string;
    const newStatus = String(after.status).replace("_", " ").toUpperCase();

    const title = `Service Request ${bookingRef}`;
    const body = `Your ${after.serviceType} request status is now ${newStatus}.`;

    await db.collection("notifications").add({
      userId,
      targetRole: "customer",
      title,
      body,
      type: "service_update",
      referenceId: bookingId,
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await sendFcmToUser(userId, title, body, {
      type: "service_update",
      bookingId,
      status: String(after.status),
    });
  }
);

/**
 * Triggered when Admin approves or rejects a dealer account.
 */
export const onDealerUpdated = onDocumentUpdated(
  "dealers/{dealerId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    if (before.status === after.status) return;

    const dealerId = event.params.dealerId;
    const status = String(after.status);
    const title =
      status === "approved"
        ? "Dealer Account Approved"
        : `Dealer Account ${status.toUpperCase()}`;
    const body =
      status === "approved"
        ? "Your dealer account has been approved! Wholesale pricing and bulk ordering are now unlocked."
        : `Your dealer application status was updated to ${status}.`;

    await db.collection("notifications").add({
      userId: dealerId,
      targetRole: "dealer",
      title,
      body,
      type: "dealer_status",
      referenceId: dealerId,
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await sendFcmToUser(dealerId, title, body, {
      type: "dealer_status",
      status,
    });
  }
);

/**
 * Triggered when Admin sends a manual notification from the Admin Panel.
 */
export const onNotificationCreated = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const data = snap.data();
    if (data.sentViaFunction) return;

    const userId = data.userId as string;
    const title = (data.title as string) || "AquaPure Update";
    const body = (data.body as string) || "";

    if (userId && userId !== "all") {
      await sendFcmToUser(userId, title, body, {
        type: String(data.type || "system"),
        referenceId: String(data.referenceId || ""),
      });
    }
  }
);

/**
 * Webhook endpoint for n8n Instagram AI Automation.
 * Supports:
 * - GET: returns active water purifier catalog for AI RAG/context
 * - POST: logs an Instagram automation interaction into `automation_logs`
 */
export const n8nInstagramWebhook = onRequest(async (req, res) => {
  const expectedSecret = process.env.N8N_WEBHOOK_SECRET;
  if (expectedSecret && req.headers["x-webhook-secret"] !== expectedSecret) {
    res.status(401).json({ error: "Unauthorized" });
    return;
  }

  if (req.method === "GET") {
    const productsSnap = await db
      .collection("products")
      .where("isActive", "==", true)
      .limit(50)
      .get();

    const products = productsSnap.docs.map((d) => {
      const p = d.data();
      return {
        id: d.id,
        name: p.name,
        categoryName: p.categoryName,
        customerPrice: p.customerPrice,
        dealerPrice: p.dealerPrice,
        stock: p.stock,
        features: p.features || [],
        description: p.description || "",
      };
    });
    res.status(200).json({ products });
    return;
  }

  if (req.method === "POST") {
    const {
      eventType = "dm_reply",
      igUsername = "unknown",
      message = "",
      aiReply = "",
      intent = "general_inquiry",
      matchedProductId = null,
      status = "success",
    } = req.body || {};

    const docRef = await db.collection("automation_logs").add({
      source: "n8n_instagram",
      eventType,
      igUsername,
      message,
      aiReply,
      intent,
      matchedProductId,
      status,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    res.status(201).json({ id: docRef.id, status: "logged" });
    return;
  }

  res.status(405).json({ error: "Method not allowed" });
});
