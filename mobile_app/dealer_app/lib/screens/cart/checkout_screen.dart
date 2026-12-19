import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../providers/app_providers.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _line1Ctrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();

  String _paymentMethod = 'razorpay';
  bool _placing = false;
  late final Razorpay _razorpay;

  static const String _razorpayTestKey = String.fromEnvironment(
    'RAZORPAY_TEST_KEY',
    defaultValue: 'rzp_test_1DP5mmOlF5G5ag',
  );

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
  }

  @override
  void dispose() {
    _razorpay.clear();
    _line1Ctrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pincodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _completeOrder({
    required String paymentStatus,
    String? razorpayPaymentId,
  }) async {
    final user = ref.read(currentUserProvider).value;
    final dealer = ref.read(currentDealerProvider).value;
    final items = ref.read(cartProvider).value ?? [];
    if (user == null || items.isEmpty) return;

    setState(() => _placing = true);
    try {
      final orderRef = await ref.read(firestoreServiceProvider).placeOrder(
        user: user,
        dealer: dealer,
        items: items,
        shippingAddress: {
          'fullName': user.name,
          'phone': user.phone,
          'line1': _line1Ctrl.text.trim(),
          'city': _cityCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
          'pincode': _pincodeCtrl.text.trim(),
        },
        paymentMethod: _paymentMethod,
        paymentStatus: paymentStatus,
        razorpayPaymentId: razorpayPaymentId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order $orderRef placed successfully!')),
        );
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  void _onPaymentSuccess(PaymentSuccessResponse response) {
    _completeOrder(
      paymentStatus: 'paid',
      razorpayPaymentId: response.paymentId,
    );
  }

  void _onPaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Razorpay Payment Failed: ${response.message}')),
    );
  }

  void _startCheckout() {
    if (!_formKey.currentState!.validate()) return;

    if (_paymentMethod == 'cod') {
      _completeOrder(paymentStatus: 'pending');
      return;
    }

    final user = ref.read(currentUserProvider).value;
    final items = ref.read(cartProvider).value ?? [];
    final subtotal = items.fold<double>(0, (s, i) => s + i.totalPrice);
    final total = subtotal + (subtotal * 0.18).roundToDouble();

    final options = {
      'key': _razorpayTestKey,
      'amount': (total * 100).toInt(),
      'name': 'AquaPure Water Solutions',
      'description': 'Water Purifier Order',
      'prefill': {
        'contact': user?.phone ?? '',
        'email': user?.email ?? '',
      },
    };
    _razorpay.open(options);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Shipping Address',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _line1Ctrl,
                decoration:
                    const InputDecoration(labelText: 'Address Line 1'),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(labelText: 'City'),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stateCtrl,
                      decoration: const InputDecoration(labelText: 'State'),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pincodeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pincode'),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              const Text('Payment Method',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              RadioListTile<String>(
                value: 'razorpay',
                groupValue: _paymentMethod,
                onChanged: (v) => setState(() => _paymentMethod = v!),
                title: const Text('Razorpay (Test Mode)'),
                subtitle: const Text('UPI, Cards, NetBanking'),
              ),
              RadioListTile<String>(
                value: 'cod',
                groupValue: _paymentMethod,
                onChanged: (v) => setState(() => _paymentMethod = v!),
                title: const Text('Cash on Delivery'),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _placing ? null : _startCheckout,
                child: Text(_placing ? 'Placing Order...' : 'Confirm & Pay'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
