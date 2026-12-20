import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirestoreService _fs = FirestoreService();

  Future<void> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user != null) {
      final doc = await _db.collection('users').doc(user.uid).get();
      final role = (doc.data()?['role'] ?? 'customer') as String;
      if (role != 'dealer') {
        await _auth.signOut();
        throw Exception(
          'This account is registered as $role. Please sign in using the AquaPure Customer app.',
        );
      }
      await _fs.syncFcmToken(user.uid);
    }
  }

  Future<void> registerDealer({
    required String contactPerson,
    required String businessName,
    required String gstNumber,
    required String email,
    required String phone,
    required String address,
    required String city,
    required String state,
    required String pincode,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user!.uid;

    final batch = _db.batch();
    batch.set(_db.collection('users').doc(uid), {
      'uid': uid,
      'name': contactPerson.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'role': 'dealer',
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(_db.collection('dealers').doc(uid), {
      'userId': uid,
      'businessName': businessName.trim(),
      'gstNumber': gstNumber.trim().toUpperCase(),
      'contactPerson': contactPerson.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'city': city.trim(),
      'state': state.trim(),
      'pincode': pincode.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await _fs.syncFcmToken(uid);
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();
}
