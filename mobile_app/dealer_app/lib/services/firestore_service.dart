import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/models.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String generateRef(String prefix) {
    final now = DateTime.now();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random();
    final suffix =
        List.generate(4, (_) => chars[rand.nextInt(chars.length)]).join();
    return '$prefix-$y$m$d-$suffix';
  }

  Future<void> syncFcmToken(String uid) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _db.collection('users').doc(uid).update({
          'fcmToken': token,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Ignore on emulators without Play Services
    }
  }

  Stream<AppUser?> watchUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return AppUser.fromMap(snap.id, snap.data()!);
    });
  }

  Stream<DealerProfile?> watchDealer(String uid) {
    return _db.collection('dealers').doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return DealerProfile.fromMap(snap.id, snap.data()!);
    });
  }

  Stream<List<ProductModel>> watchProducts() {
    return _db
        .collection('products')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ProductModel.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<CartItemModel>> watchCart(String uid) {
    return _db.collection('carts').doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return [];
      final raw = snap.data()!['items'] as List<dynamic>? ?? [];
      return raw
          .map((e) => CartItemModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    });
  }

  Future<void> saveCart(String uid, String role, List<CartItemModel> items) async {
    final subtotal = items.fold<double>(0, (s, item) => s + item.totalPrice);
    await _db.collection('carts').doc(uid).set({
      'userId': uid,
      'role': role,
      'items': items.map((e) => e.toMap()).toList(),
      'subtotal': subtotal,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String> placeOrder({
    required AppUser user,
    DealerProfile? dealer,
    required List<CartItemModel> items,
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
    required String paymentStatus,
    String? razorpayPaymentId,
  }) async {
    final orderDoc = _db.collection('orders').doc();
    final orderRef = generateRef('WP');
    final isDealerBulk = dealer != null && dealer.isApproved;

    final subtotal = items.fold<double>(0, (s, i) => s + i.totalPrice);
    final tax = (subtotal * 0.18).roundToDouble();
    final totalAmount = subtotal + tax;
    final itemsCount = items.fold<int>(0, (s, i) => s + i.quantity);

    final batch = _db.batch();
    batch.set(orderDoc, {
      'orderRef': orderRef,
      'userId': user.uid,
      'userName': user.name,
      'userEmail': user.email,
      'userPhone': user.phone,
      'orderType': isDealerBulk ? 'dealer_bulk' : 'customer',
      if (isDealerBulk) 'dealerId': dealer.id,
      if (isDealerBulk) 'businessName': dealer.businessName,
      'itemsCount': itemsCount,
      'subtotal': subtotal,
      'tax': tax,
      'shippingFee': 0,
      'totalAmount': totalAmount,
      'status': 'pending',
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      if (razorpayPaymentId != null) 'razorpayPaymentId': razorpayPaymentId,
      'shippingAddress': shippingAddress,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final item in items) {
      final itemDoc = _db.collection('order_items').doc();
      batch.set(itemDoc, {
        'orderId': orderDoc.id,
        'orderRef': orderRef,
        'userId': user.uid,
        ...item.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // Clear cart
    batch.delete(_db.collection('carts').doc(user.uid));
    await batch.commit();
    return orderRef;
  }

  Stream<List<OrderModel>> watchMyOrders(String uid) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => OrderModel.fromMap(d.id, d.data())).toList());
  }

  Future<String> createServiceBooking({
    required AppUser user,
    required String productName,
    required String serviceType,
    required String preferredDate,
    required String preferredSlot,
    required String address,
    required String issueDescription,
  }) async {
    final bookingRef = generateRef('SRV');
    await _db.collection('service_bookings').add({
      'bookingRef': bookingRef,
      'userId': user.uid,
      'userName': user.name,
      'userPhone': user.phone,
      'userEmail': user.email,
      'productName': productName,
      'serviceType': serviceType,
      'preferredDate': preferredDate,
      'preferredSlot': preferredSlot,
      'address': address,
      'issueDescription': issueDescription,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return bookingRef;
  }

  Stream<List<ServiceBookingModel>> watchMyServiceBookings(String uid) {
    return _db
        .collection('service_bookings')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ServiceBookingModel.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<NotificationModel>> watchMyNotifications(String uid) {
    return _db
        .collection('notifications')
        .where('userId', whereIn: [uid, 'all'])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => NotificationModel.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> markNotificationRead(String id) async {
    await _db.collection('notifications').doc(id).update({'isRead': true});
  }
}
