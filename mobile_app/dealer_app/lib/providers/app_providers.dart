import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final firestoreServiceProvider =
    Provider<FirestoreService>((ref) => FirestoreService());

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);
  return ref.watch(firestoreServiceProvider).watchUser(authUser.uid);
});

final currentDealerProvider = StreamProvider<DealerProfile?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);
  return ref.watch(firestoreServiceProvider).watchDealer(authUser.uid);
});

final productsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.watch(firestoreServiceProvider).watchProducts();
});

final cartProvider = StreamProvider<List<CartItemModel>>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).watchCart(authUser.uid);
});

final myOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).watchMyOrders(authUser.uid);
});

final myServiceBookingsProvider =
    StreamProvider<List<ServiceBookingModel>>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value([]);
  return ref
      .watch(firestoreServiceProvider)
      .watchMyServiceBookings(authUser.uid);
});

final myNotificationsProvider = StreamProvider<List<NotificationModel>>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).watchMyNotifications(authUser.uid);
});

final myAddressesProvider = StreamProvider<List<SavedAddressModel>>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).watchAddresses(authUser.uid);
});
