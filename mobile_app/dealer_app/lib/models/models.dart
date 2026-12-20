import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // customer | dealer | admin
  final String status;
  final String preferredLanguage;
  final Map<String, bool> notificationPrefs;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.status = 'active',
    this.preferredLanguage = 'English',
    this.notificationPrefs = const {
      'orders': true,
      'services': true,
      'promotions': true,
    },
  });

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    final rawPrefs = map['notificationPrefs'];
    final prefs = <String, bool>{
      'orders': true,
      'services': true,
      'promotions': true,
    };
    if (rawPrefs is Map) {
      rawPrefs.forEach((key, value) {
        if (value is bool) prefs[key.toString()] = value;
      });
    }
    return AppUser(
      uid: id,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      role: (map['role'] ?? 'customer') as String,
      status: (map['status'] ?? 'active') as String,
      preferredLanguage: (map['preferredLanguage'] ?? 'English') as String,
      notificationPrefs: prefs,
    );
  }
}

class DealerProfile {
  final String id;
  final String businessName;
  final String gstNumber;
  final String status; // pending | approved | rejected | suspended
  final String contactPerson;
  final String email;
  final String phone;
  final String address;
  final String city;
  final String state;
  final String pincode;

  const DealerProfile({
    required this.id,
    required this.businessName,
    required this.gstNumber,
    required this.status,
    this.contactPerson = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.city = '',
    this.state = '',
    this.pincode = '',
  });

  bool get isApproved => status == 'approved';

  String get formattedAddress {
    final parts = [address, city, state]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final base = parts.join(', ');
    if (pincode.trim().isEmpty) return base;
    return base.isEmpty ? pincode.trim() : '$base - ${pincode.trim()}';
  }

  factory DealerProfile.fromMap(String id, Map<String, dynamic> map) {
    return DealerProfile(
      id: id,
      businessName: (map['businessName'] ?? '') as String,
      gstNumber: (map['gstNumber'] ?? '') as String,
      status: (map['status'] ?? 'pending') as String,
      contactPerson: (map['contactPerson'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      address: (map['address'] ?? '') as String,
      city: (map['city'] ?? '') as String,
      state: (map['state'] ?? '') as String,
      pincode: (map['pincode'] ?? '') as String,
    );
  }
}

class SavedAddressModel {
  final String id;
  final String userId;
  final String label;
  final String fullName;
  final String phone;
  final String line1;
  final String city;
  final String state;
  final String pincode;
  final bool isDefault;

  const SavedAddressModel({
    required this.id,
    required this.userId,
    required this.label,
    required this.fullName,
    required this.phone,
    required this.line1,
    required this.city,
    required this.state,
    required this.pincode,
    this.isDefault = false,
  });

  String get formatted => '$line1, $city, $state - $pincode';

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'label': label,
        'fullName': fullName,
        'phone': phone,
        'line1': line1,
        'city': city,
        'state': state,
        'pincode': pincode,
        'isDefault': isDefault,
      };

  factory SavedAddressModel.fromMap(String id, Map<String, dynamic> map) {
    return SavedAddressModel(
      id: id,
      userId: (map['userId'] ?? '') as String,
      label: (map['label'] ?? 'Warehouse') as String,
      fullName: (map['fullName'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      line1: (map['line1'] ?? '') as String,
      city: (map['city'] ?? '') as String,
      state: (map['state'] ?? '') as String,
      pincode: (map['pincode'] ?? '') as String,
      isDefault: (map['isDefault'] ?? false) as bool,
    );
  }
}

class ProductModel {
  final String id;
  final String name;
  final String sku;
  final String categoryId;
  final String categoryName;
  final String description;
  final List<String> features;
  final double customerPrice;
  final double dealerPrice;
  final double mrp;
  final int minBulkQty;
  final int stock;
  final List<String> images;
  final bool isActive;

  const ProductModel({
    required this.id,
    required this.name,
    required this.sku,
    required this.categoryId,
    required this.categoryName,
    required this.description,
    required this.features,
    required this.customerPrice,
    required this.dealerPrice,
    required this.mrp,
    required this.minBulkQty,
    required this.stock,
    required this.images,
    required this.isActive,
  });

  double priceForRole({required bool isApprovedDealer}) =>
      isApprovedDealer ? dealerPrice : customerPrice;

  factory ProductModel.fromMap(String id, Map<String, dynamic> map) {
    return ProductModel(
      id: id,
      name: (map['name'] ?? '') as String,
      sku: (map['sku'] ?? '') as String,
      categoryId: (map['categoryId'] ?? '') as String,
      categoryName: (map['categoryName'] ?? 'Water Purifier') as String,
      description: (map['description'] ?? '') as String,
      features: List<String>.from(map['features'] ?? const []),
      customerPrice: ((map['customerPrice'] ?? 0) as num).toDouble(),
      dealerPrice: ((map['dealerPrice'] ?? 0) as num).toDouble(),
      mrp: ((map['mrp'] ?? 0) as num).toDouble(),
      minBulkQty: ((map['minBulkQty'] ?? 1) as num).toInt(),
      stock: ((map['stock'] ?? 0) as num).toInt(),
      images: List<String>.from(map['images'] ?? const []),
      isActive: (map['isActive'] ?? true) as bool,
    );
  }
}

class CartItemModel {
  final String productId;
  final String productName;
  final String productImage;
  final String sku;
  final int quantity;
  final double unitPrice;

  const CartItemModel({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.sku,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => unitPrice * quantity;

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'productName': productName,
        'productImage': productImage,
        'sku': sku,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'totalPrice': totalPrice,
      };

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      productId: (map['productId'] ?? '') as String,
      productName: (map['productName'] ?? '') as String,
      productImage: (map['productImage'] ?? '') as String,
      sku: (map['sku'] ?? '') as String,
      quantity: ((map['quantity'] ?? 1) as num).toInt(),
      unitPrice: ((map['unitPrice'] ?? 0) as num).toDouble(),
    );
  }
}

class OrderModel {
  final String id;
  final String orderRef;
  final String orderType;
  final double totalAmount;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final int itemsCount;
  final DateTime? createdAt;

  const OrderModel({
    required this.id,
    required this.orderRef,
    required this.orderType,
    required this.totalAmount,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.itemsCount,
    this.createdAt,
  });

  factory OrderModel.fromMap(String id, Map<String, dynamic> map) {
    final ts = map['createdAt'];
    return OrderModel(
      id: id,
      orderRef: (map['orderRef'] ?? id) as String,
      orderType: (map['orderType'] ?? 'customer') as String,
      totalAmount: ((map['totalAmount'] ?? 0) as num).toDouble(),
      status: (map['status'] ?? 'pending') as String,
      paymentStatus: (map['paymentStatus'] ?? 'pending') as String,
      paymentMethod: (map['paymentMethod'] ?? 'razorpay') as String,
      itemsCount: ((map['itemsCount'] ?? 0) as num).toInt(),
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class ServiceBookingModel {
  final String id;
  final String bookingRef;
  final String productName;
  final String serviceType;
  final String preferredDate;
  final String preferredSlot;
  final String status;
  final String? technicianName;

  const ServiceBookingModel({
    required this.id,
    required this.bookingRef,
    required this.productName,
    required this.serviceType,
    required this.preferredDate,
    required this.preferredSlot,
    required this.status,
    this.technicianName,
  });

  factory ServiceBookingModel.fromMap(String id, Map<String, dynamic> map) {
    return ServiceBookingModel(
      id: id,
      bookingRef: (map['bookingRef'] ?? id) as String,
      productName: (map['productName'] ?? '') as String,
      serviceType: (map['serviceType'] ?? 'installation') as String,
      preferredDate: (map['preferredDate'] ?? '') as String,
      preferredSlot: (map['preferredSlot'] ?? '') as String,
      status: (map['status'] ?? 'pending') as String,
      technicianName: map['technicianName'] as String?,
    );
  }
}

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    this.createdAt,
  });

  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    final ts = map['createdAt'];
    return NotificationModel(
      id: id,
      title: (map['title'] ?? '') as String,
      body: (map['body'] ?? '') as String,
      type: (map['type'] ?? 'system') as String,
      isRead: (map['isRead'] ?? false) as bool,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
