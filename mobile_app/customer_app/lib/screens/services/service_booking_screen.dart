import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../providers/app_providers.dart';

class ServiceBookingScreen extends ConsumerStatefulWidget {
  const ServiceBookingScreen({super.key});

  @override
  ConsumerState<ServiceBookingScreen> createState() =>
      _ServiceBookingScreenState();
}

class _ServiceBookingScreenState extends ConsumerState<ServiceBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productCtrl = TextEditingController(text: 'AquaPure RO+UV Purifier');
  final _dateCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _issueCtrl = TextEditingController();
  String _serviceType = 'installation';
  String _slot = '10:00 AM - 01:00 PM';
  bool _submitting = false;

  @override
  void dispose() {
    _productCtrl.dispose();
    _dateCtrl.dispose();
    _addressCtrl.dispose();
    _issueCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      final refCode = await ref.read(firestoreServiceProvider).createServiceBooking(
            user: user,
            productName: _productCtrl.text.trim(),
            serviceType: _serviceType,
            preferredDate: _dateCtrl.text.trim(),
            preferredSlot: _slot,
            address: _addressCtrl.text.trim(),
            issueDescription: _issueCtrl.text.trim(),
          );
      _issueCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Service booking $refCode submitted!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(myServiceBookingsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Book Installation or Repair',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _serviceType,
                    decoration:
                        const InputDecoration(labelText: 'Service Type'),
                    items: const [
                      DropdownMenuItem(
                          value: 'installation', child: Text('Installation')),
                      DropdownMenuItem(value: 'repair', child: Text('Repair')),
                      DropdownMenuItem(
                          value: 'maintenance',
                          child: Text('Routine Maintenance')),
                      DropdownMenuItem(
                          value: 'filter_replacement',
                          child: Text('Filter Replacement')),
                    ],
                    onChanged: (v) => setState(() => _serviceType = v!),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _productCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Purifier Model'),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _dateCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Preferred Date (YYYY-MM-DD)'),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _slot,
                    decoration:
                        const InputDecoration(labelText: 'Preferred Slot'),
                    items: const [
                      DropdownMenuItem(
                          value: '10:00 AM - 01:00 PM',
                          child: Text('10:00 AM - 01:00 PM')),
                      DropdownMenuItem(
                          value: '02:00 PM - 05:00 PM',
                          child: Text('02:00 PM - 05:00 PM')),
                    ],
                    onChanged: (v) => setState(() => _slot = v!),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Service Address'),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _issueCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Issue / Notes (Optional)'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: Text(
                        _submitting ? 'Submitting...' : 'Book Service Visit'),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('My Service Requests',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        bookingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
          data: (list) {
            if (list.isEmpty) {
              return const Text('No service bookings yet.');
            }
            return Column(
              children: list
                  .map((b) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text('${b.bookingRef} • ${b.serviceType}'),
                          subtitle: Text(
                              '${b.productName}\n${b.preferredDate} (${b.preferredSlot})'
                              '${b.technicianName != null && b.technicianName!.isNotEmpty ? '\nTechnician: ${b.technicianName}' : ''}'),
                          trailing: Text(
                            b.status.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primarySky,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}
