import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';

const Color _dealerTeal = Color(0xFF0F766E);
const Color _dealerTealLight = Color(0xFF14B8A6);
const Color _dealerAmber = Color(0xFFF59E0B);

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _entranceController;
  late final AnimationController _syncSpinController;
  bool _syncingToken = false;

  static const List<String> _languages = [
    'English',
    'Hindi',
    'Tamil',
    'Telugu',
    'Malayalam',
    'Kannada',
  ];

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();

    _syncSpinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _entranceController.dispose();
    _syncSpinController.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'D';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatInr(double value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(value);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? const Color(0xFFDC2626) : AppTheme.navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(14),
      ),
    );
  }

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('$label copied to clipboard');
  }

  Future<void> _togglePref(AppUser user, String key, bool value) async {
    final next = Map<String, bool>.from(user.notificationPrefs)..[key] = value;
    try {
      await ref.read(firestoreServiceProvider).updateUserPreferences(
            uid: user.uid,
            notificationPrefs: next,
          );
      if (value) {
        await ref.read(firestoreServiceProvider).syncFcmToken(user.uid);
      }
    } catch (e) {
      _showSnack('Could not update setting: $e', isError: true);
    }
  }

  Future<void> _refreshFcm(AppUser? user) async {
    if (user == null || _syncingToken) return;
    setState(() => _syncingToken = true);
    _syncSpinController.repeat();
    try {
      await ref.read(firestoreServiceProvider).syncFcmToken(user.uid);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      _showSnack('Push notification token synced');
    } catch (e) {
      _showSnack('Sync failed: $e', isError: true);
    } finally {
      _syncSpinController.stop();
      _syncSpinController.reset();
      if (mounted) setState(() => _syncingToken = false);
    }
  }

  Future<void> _openEditBusiness(AppUser user, DealerProfile dealer) async {
    final businessCtrl = TextEditingController(text: dealer.businessName);
    final gstCtrl = TextEditingController(text: dealer.gstNumber);
    final contactCtrl = TextEditingController(
        text: dealer.contactPerson.isNotEmpty ? dealer.contactPerson : user.name);
    final phoneCtrl = TextEditingController(
        text: dealer.phone.isNotEmpty ? dealer.phone : user.phone);
    final addrCtrl = TextEditingController(text: dealer.address);
    final cityCtrl = TextEditingController(text: dealer.city);
    final stateCtrl = TextEditingController(text: dealer.state);
    final pinCtrl = TextEditingController(text: dealer.pincode);
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => _SheetContainer(
          title: 'Business & GST Details',
          subtitle: 'Used for wholesale billing & GST invoices',
          icon: Icons.storefront_rounded,
          accent: _dealerTeal,
          maxHeightFactor: 0.9,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: businessCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Registered Business Name',
                      prefixIcon: Icon(Icons.business_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: gstCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'GSTIN Number',
                      prefixIcon: Icon(Icons.receipt_long_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? 'Enter valid GSTIN'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: contactCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Contact Person',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Business Phone',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) => (v == null ||
                            v.trim().replaceAll(RegExp(r'\D'), '').length < 10)
                        ? 'Enter valid phone'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addrCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Shop / Warehouse Address',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: cityCtrl,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: stateCtrl,
                          decoration: const InputDecoration(labelText: 'State'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Pincode',
                      counterText: '',
                      prefixIcon: Icon(Icons.pin_drop_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _dealerTeal,
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() => saving = true);
                              try {
                                await ref
                                    .read(firestoreServiceProvider)
                                    .updateDealerProfile(
                                      uid: user.uid,
                                      businessName: businessCtrl.text,
                                      gstNumber: gstCtrl.text,
                                      contactPerson: contactCtrl.text,
                                      phone: phoneCtrl.text,
                                      address: addrCtrl.text,
                                      city: cityCtrl.text,
                                      state: stateCtrl.text,
                                      pincode: pinCtrl.text,
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                                _showSnack('Business profile updated');
                              } catch (e) {
                                setSheetState(() => saving = false);
                                _showSnack('Update failed: $e', isError: true);
                              }
                            },
                      icon: saving
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(saving ? 'Saving...' : 'Save Business Profile'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    businessCtrl.dispose();
    gstCtrl.dispose();
    contactCtrl.dispose();
    phoneCtrl.dispose();
    addrCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
  }

  Future<void> _openEditProfile(AppUser user) async {
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => _SheetContainer(
          title: 'Edit Contact Account',
          subtitle: 'Update dealer representative details',
          icon: Icons.edit_rounded,
          accent: _dealerTeal,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Enter name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: user.email,
                  readOnly: true,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Account Email (read-only)',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _dealerTeal),
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setSheetState(() => saving = true);
                            try {
                              await ref
                                  .read(firestoreServiceProvider)
                                  .updateUserProfile(
                                    uid: user.uid,
                                    name: nameCtrl.text,
                                    phone: phoneCtrl.text,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                              _showSnack('Account details updated');
                            } catch (e) {
                              setSheetState(() => saving = false);
                              _showSnack('Update failed: $e', isError: true);
                            }
                          },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(saving ? 'Saving...' : 'Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _openAddressesSheet(AppUser user) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final addressesAsync = sheetRef.watch(myAddressesProvider);
          final addresses = addressesAsync.value ?? [];

          return _SheetContainer(
            title: 'Warehouse & Branch Locations',
            subtitle: 'Manage bulk dispatch destinations',
            icon: Icons.warehouse_rounded,
            accent: _dealerTeal,
            maxHeightFactor: 0.82,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (addressesAsync.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  )
                else if (addresses.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF99F6E4)),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.warehouse_outlined,
                          size: 36,
                          color: _dealerTeal,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'No warehouse addresses saved',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Add your showroom or warehouse for faster bulk order checkout.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: addresses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final addr = addresses[i];
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: addr.isDefault
                                ? const Color(0xFFF0FDFA)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: addr.isDefault
                                  ? _dealerTeal
                                  : const Color(0xFFE2E8F0),
                              width: addr.isDefault ? 1.4 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.warehouse_outlined,
                                      size: 18, color: _dealerTeal),
                                  const SizedBox(width: 6),
                                  Text(
                                    addr.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (addr.isDefault) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _dealerTeal,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'PRIMARY',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 18),
                                    onPressed: () =>
                                        _openAddressForm(user, existing: addr),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: Color(0xFFDC2626),
                                    ),
                                    onPressed: () async {
                                      await ref
                                          .read(firestoreServiceProvider)
                                          .deleteAddress(addr.id);
                                      _showSnack('Location removed');
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${addr.fullName} • ${addr.phone}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.navy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                addr.formatted,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                              if (!addr.isDefault) ...[
                                const SizedBox(height: 6),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: _dealerTeal,
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 28),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(firestoreServiceProvider)
                                        .setDefaultAddress(user.uid, addr.id);
                                    _showSnack('Primary location updated');
                                  },
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    size: 15,
                                  ),
                                  label: const Text('Set as primary',
                                      style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _dealerTeal),
                    onPressed: () => _openAddressForm(user),
                    icon: const Icon(Icons.add_business_rounded),
                    label: const Text('Add Location'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openAddressForm(
    AppUser user, {
    SavedAddressModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? user.name);
    final phoneCtrl = TextEditingController(text: existing?.phone ?? user.phone);
    final lineCtrl = TextEditingController(text: existing?.line1 ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? '');
    final stateCtrl = TextEditingController(text: existing?.state ?? '');
    final pinCtrl = TextEditingController(text: existing?.pincode ?? '');
    String label = existing?.label ?? 'Warehouse';
    bool isDefault = existing?.isDefault ?? true;
    bool saving = false;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => _SheetContainer(
          title: existing == null ? 'Add Dispatch Location' : 'Edit Location',
          subtitle: 'Showroom, branch, or warehouse address',
          icon: Icons.add_business_outlined,
          accent: _dealerTeal,
          maxHeightFactor: 0.9,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: ['Warehouse', 'Showroom', 'Branch'].map((tag) {
                      final selected = label == tag;
                      return ChoiceChip(
                        label: Text(tag),
                        selected: selected,
                        onSelected: (_) => setSheetState(() => label = tag),
                        selectedColor: const Color(0xFF99F6E4),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Receiver / Manager Name',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact Phone',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 10) ? 'Invalid phone' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: lineCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Plot / Industrial Area / Street',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: cityCtrl,
                          decoration: const InputDecoration(labelText: 'City'),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: stateCtrl,
                          decoration: const InputDecoration(labelText: 'State'),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Pincode',
                      counterText: '',
                      prefixIcon: Icon(Icons.pin_drop_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length != 6) ? '6 digits' : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isDefault,
                    activeTrackColor: _dealerTeal,
                    onChanged: (v) => setSheetState(() => isDefault = v),
                    title: const Text(
                      'Set as primary dispatch address',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _dealerTeal),
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() => saving = true);
                              try {
                                await ref
                                    .read(firestoreServiceProvider)
                                    .saveAddress(
                                      SavedAddressModel(
                                        id: existing?.id ?? '',
                                        userId: user.uid,
                                        label: label,
                                        fullName: nameCtrl.text.trim(),
                                        phone: phoneCtrl.text.trim(),
                                        line1: lineCtrl.text.trim(),
                                        city: cityCtrl.text.trim(),
                                        state: stateCtrl.text.trim(),
                                        pincode: pinCtrl.text.trim(),
                                        isDefault: isDefault,
                                      ),
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                                _showSnack(existing == null
                                    ? 'Location added'
                                    : 'Location updated');
                              } catch (e) {
                                setSheetState(() => saving = false);
                                _showSnack('Failed to save: $e', isError: true);
                              }
                            },
                      icon: const Icon(Icons.save_rounded),
                      label: Text(saving ? 'Saving...' : 'Save Location'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
    lineCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
  }

  Future<void> _openLanguageSheet(AppUser user) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SheetContainer(
        title: 'App Language',
        subtitle: 'Synced to your AquaPure Dealer account',
        icon: Icons.translate_rounded,
        accent: const Color(0xFF4F46E5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _languages.map((lang) {
            final selected = user.preferredLanguage == lang;
            return ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              tileColor: selected ? const Color(0xFFF0FDFA) : null,
              leading: Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? _dealerTeal : Colors.grey,
              ),
              title: Text(
                lang,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await ref.read(firestoreServiceProvider).updateUserPreferences(
                      uid: user.uid,
                      preferredLanguage: lang,
                    );
                _showSnack('Language set to $lang');
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _confirmPasswordReset(AppUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.lock_reset_rounded, color: _dealerTeal, size: 36),
        title: const Text('Reset Password?'),
        content: Text(
          'A password reset link will be sent to:\n\n${user.email}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _dealerTeal),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send Link'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await ref.read(authServiceProvider).sendPasswordReset(user.email);
      _showSnack('Password reset email sent to ${user.email}');
    } catch (e) {
      _showSnack('Could not send reset email: $e', isError: true);
    }
  }

  void _openWholesalePolicySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _SheetContainer(
        title: 'Wholesale Program & MOQ',
        subtitle: 'Partner benefits for verified AquaPure dealers',
        icon: Icons.workspace_premium_rounded,
        accent: _dealerAmber,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PolicyRow(
              icon: Icons.percent_rounded,
              title: 'Exclusive Dealer Pricing',
              detail:
                  'Approved dealers unlock wholesale rates across RO, UV, and commercial purifiers.',
              color: _dealerTeal,
            ),
            SizedBox(height: 10),
            _PolicyRow(
              icon: Icons.inventory_2_outlined,
              title: 'Minimum Bulk Quantity (MOQ)',
              detail:
                  'MOQ applies per SKU on wholesale orders and is shown on each product card.',
              color: Color(0xFF0284C7),
            ),
            SizedBox(height: 10),
            _PolicyRow(
              icon: Icons.receipt_long_outlined,
              title: 'GST Input Tax Invoices',
              detail:
                  'Ensure your registered GSTIN is accurate to receive compliant B2B tax invoices.',
              color: Color(0xFFB45309),
            ),
          ],
        ),
      ),
    );
  }

  void _openSupportSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SheetContainer(
        title: 'Dealer Partner Desk',
        subtitle: 'Priority B2B support • Mon–Sat, 9 AM – 7 PM IST',
        icon: Icons.support_agent_rounded,
        accent: _dealerTeal,
        maxHeightFactor: 0.85,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ContactChip(
                icon: Icons.call_rounded,
                label: 'Partner Hotline',
                value: '1800-120-2790',
                onTap: () => _copyText('1800-120-2790', 'Partner hotline'),
              ),
              const SizedBox(height: 10),
              _ContactChip(
                icon: Icons.mail_rounded,
                label: 'Wholesale Desk Email',
                value: 'dealers@aquapure.in',
                onTap: () => _copyText('dealers@aquapure.in', 'Partner email'),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Dealer FAQs',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const _FaqItem(
                question: 'How long does GST verification take?',
                answer:
                    'Dealer applications are usually verified by our admin team within 24–48 business hours. You will receive a push notification once approved.',
              ),
              const _FaqItem(
                question: 'When are wholesale prices unlocked?',
                answer:
                    'As soon as your dealer status changes to APPROVED, bulk pricing automatically activates across the entire catalog and cart.',
              ),
              const _FaqItem(
                question: 'How do bulk shipments work?',
                answer:
                    'Orders are dispatched to your selected warehouse/showroom address with live status updates synced in Bulk Orders.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPrivacySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _SheetContainer(
        title: 'Terms & Privacy',
        subtitle: 'Partner data protection & B2B compliance',
        icon: Icons.policy_outlined,
        accent: AppTheme.navy,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '• Your business profile, GSTIN, and bulk order history are protected by Firebase Authentication and strict Firestore security rules.\n'
              '• Push notification tokens are used only for dispatch updates, dealer approval status, and alerts you enable.\n'
              '• Payments are processed securely through Razorpay; card and banking credentials are never stored on AquaPure servers.',
              style: TextStyle(fontSize: 13, height: 1.55, color: Colors.black87),
            ),
            SizedBox(height: 14),
            Text(
              'AquaPure Dealer Portal • © 2026',
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.black45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.logout_rounded,
            color: Color(0xFFDC2626), size: 34),
        title: const Text('Sign Out?'),
        content: const Text(
          'You will need to sign back in to access dealer pricing, bulk orders, and business settings.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(authServiceProvider).signOut();
    if (mounted) context.go('/login');
  }

  Widget _stagger(int index, Widget child) {
    final start = (index * 0.08).clamp(0.0, 0.56);
    final end = (start + 0.44).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final dealer = ref.watch(currentDealerProvider).value;
    final orders = ref.watch(myOrdersProvider).value ?? [];
    final services = ref.watch(myServiceBookingsProvider).value ?? [];
    final notifications = ref.watch(myNotificationsProvider).value ?? [];
    final addresses = ref.watch(myAddressesProvider).value ?? [];

    final unreadCount = notifications.where((n) => !n.isRead).length;
    final totalVolume =
        orders.fold<double>(0, (sum, order) => sum + order.totalAmount);
    final orderPref = user?.notificationPrefs['orders'] ?? true;
    final servicePref = user?.notificationPrefs['services'] ?? true;
    final promoPref = user?.notificationPrefs['promotions'] ?? true;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // 1. Animated Dealer Hero Card
        _stagger(
          0,
          _DealerHeroCard(
            ambient: _ambientController,
            initials: _initials(dealer?.businessName.isNotEmpty == true
                ? dealer!.businessName
                : (user?.name ?? 'D')),
            businessName: dealer?.businessName.isNotEmpty == true
                ? dealer!.businessName
                : 'Dealer Account',
            contactName: user?.name ?? '',
            email: user?.email ?? '',
            status: dealer?.status ?? 'pending',
            onEdit: (user != null && dealer != null)
                ? () => _openEditBusiness(user, dealer)
                : (user != null ? () => _openEditProfile(user) : null),
            onCopyGst: (dealer != null && dealer.gstNumber.isNotEmpty)
                ? () => _copyText(dealer.gstNumber, 'GSTIN')
                : null,
          ),
        ),
        const SizedBox(height: 14),

        // 2. Live Wholesale Stats
        _stagger(
          1,
          Row(
            children: [
              Expanded(
                child: _AnimatedStatCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Bulk Orders',
                  valueText: '${orders.length}',
                  animateInt: orders.length,
                  caption: 'Placed',
                  color: _dealerTeal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AnimatedStatCard(
                  icon: Icons.currency_rupee_rounded,
                  label: 'Volume',
                  valueText: totalVolume > 0 ? _formatInr(totalVolume) : '₹0',
                  caption: 'Total Value',
                  color: const Color(0xFF0284C7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AnimatedStatCard(
                  icon: Icons.build_circle_outlined,
                  label: 'Requests',
                  valueText: '${services.length}',
                  animateInt: services.length,
                  caption: 'Services',
                  color: _dealerAmber,
                ),
              ),
            ],
          ),
        ),

        // 3. Animated Verification Progress Stepper
        if (dealer != null) ...[
          const SizedBox(height: 16),
          _stagger(
            2,
            _VerificationStepperCard(
              status: dealer.status,
              gstNumber: dealer.gstNumber,
              formattedAddress: dealer.formattedAddress,
              onEdit: user == null ? null : () => _openEditBusiness(user, dealer),
            ),
          ),
        ],
        const SizedBox(height: 18),

        // 4. Business & Account Settings
        _stagger(
          3,
          _SettingsSection(
            title: 'BUSINESS & LOCATIONS',
            children: [
              if (dealer != null) ...[
                _SettingsTile(
                  icon: Icons.storefront_outlined,
                  iconBg: const Color(0xFFCCFBF1),
                  iconColor: _dealerTeal,
                  title: 'Business & GST Profile',
                  subtitle: dealer.gstNumber.isNotEmpty
                      ? '${dealer.businessName} • ${dealer.gstNumber}'
                      : 'Update registered firm details',
                  onTap: user == null
                      ? null
                      : () => _openEditBusiness(user, dealer),
                ),
                const _TileDivider(),
              ],
              _SettingsTile(
                icon: Icons.person_outline_rounded,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: const Color(0xFF0284C7),
                title: 'Representative Account',
                subtitle: (user?.phone.isNotEmpty ?? false)
                    ? '${user!.name} • ${user.phone}'
                    : 'Update contact name & phone',
                onTap: user == null ? null : () => _openEditProfile(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.warehouse_outlined,
                iconBg: const Color(0xFFDCFCE7),
                iconColor: const Color(0xFF15803D),
                title: 'Warehouse & Branch Locations',
                subtitle: addresses.isEmpty
                    ? 'Add showroom or dispatch address'
                    : '${addresses.length} saved • ${addresses.first.label}',
                trailingBadge:
                    addresses.isNotEmpty ? '${addresses.length}' : null,
                onTap: user == null ? null : () => _openAddressesSheet(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.badge_outlined,
                iconBg: const Color(0xFFEDE9FE),
                iconColor: const Color(0xFF6D28D9),
                title: 'Dealer Account ID',
                subtitle: user == null
                    ? 'Not signed in'
                    : '${user.uid.substring(0, math.min(12, user.uid.length))}...',
                trailing: const Icon(Icons.copy_rounded,
                    size: 16, color: Colors.black45),
                onTap: user == null
                    ? null
                    : () => _copyText(user.uid, 'Dealer ID'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 5. Alerts & Preferences
        _stagger(
          4,
          _SettingsSection(
            title: 'ALERTS & PREFERENCES',
            children: [
              _SwitchTile(
                icon: Icons.local_shipping_outlined,
                iconBg: const Color(0xFFCCFBF1),
                iconColor: _dealerTeal,
                title: 'Bulk Order & Dispatch Alerts',
                subtitle: 'PO confirmation, invoice & transit status',
                value: orderPref,
                onChanged: user == null
                    ? null
                    : (v) => _togglePref(user, 'orders', v),
              ),
              const _TileDivider(),
              _SwitchTile(
                icon: Icons.handyman_outlined,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: const Color(0xFF0284C7),
                title: 'Installation & Service Alerts',
                subtitle: 'Client installation & technician updates',
                value: servicePref,
                onChanged: user == null
                    ? null
                    : (v) => _togglePref(user, 'services', v),
              ),
              const _TileDivider(),
              _SwitchTile(
                icon: Icons.trending_up_rounded,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFFB45309),
                title: 'Wholesale Price & Stock Alerts',
                subtitle: 'New launches, restocks & scheme offers',
                value: promoPref,
                onChanged: user == null
                    ? null
                    : (v) => _togglePref(user, 'promotions', v),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.translate_rounded,
                iconBg: const Color(0xFFE0E7FF),
                iconColor: const Color(0xFF4338CA),
                title: 'App Language',
                subtitle: user?.preferredLanguage ?? 'English',
                onTap: user == null ? null : () => _openLanguageSheet(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.notifications_outlined,
                iconBg: const Color(0xFFFCE7F3),
                iconColor: const Color(0xFFBE185D),
                title: 'Notification Center',
                subtitle: unreadCount > 0
                    ? '$unreadCount unread notification${unreadCount == 1 ? '' : 's'}'
                    : 'All caught up',
                trailingBadge: unreadCount > 0 ? '$unreadCount' : null,
                trailingBadgeColor: const Color(0xFFDC2626),
                onTap: () => context.push('/notifications'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6. Security & Wholesale Policy
        _stagger(
          5,
          _SettingsSection(
            title: 'SECURITY & WHOLESALE',
            children: [
              _SettingsTile(
                icon: Icons.lock_reset_rounded,
                iconBg: const Color(0xFFF1F5F9),
                iconColor: AppTheme.navy,
                title: 'Reset / Change Password',
                subtitle: 'Send password reset link to email',
                onTap: user == null ? null : () => _confirmPasswordReset(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.sync_rounded,
                iconBg: const Color(0xFFCCFBF1),
                iconColor: _dealerTeal,
                title: 'Sync Push Notifications',
                subtitle: 'Refresh device FCM token',
                trailing: RotationTransition(
                  turns: _syncSpinController,
                  child: Icon(
                    Icons.autorenew_rounded,
                    size: 18,
                    color: _syncingToken ? _dealerTeal : Colors.black45,
                  ),
                ),
                onTap: () => _refreshFcm(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.workspace_premium_outlined,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFFB45309),
                title: 'Wholesale Benefits & MOQ',
                subtitle: 'GST invoicing, pricing tiers & terms',
                onTap: _openWholesalePolicySheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 7. Support & About
        _stagger(
          6,
          _SettingsSection(
            title: 'PARTNER SUPPORT & ABOUT',
            children: [
              _SettingsTile(
                icon: Icons.support_agent_rounded,
                iconBg: const Color(0xFFDCFCE7),
                iconColor: const Color(0xFF15803D),
                title: 'Dealer Partner Desk',
                subtitle: 'Hotline, email & wholesale FAQs',
                onTap: _openSupportSheet,
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.policy_outlined,
                iconBg: const Color(0xFFF1F5F9),
                iconColor: AppTheme.navy,
                title: 'Terms & Privacy Policy',
                subtitle: 'Data safety & B2B compliance',
                onTap: _openPrivacySheet,
              ),
              const _TileDivider(),
              const _SettingsTile(
                icon: Icons.info_outline_rounded,
                iconBg: Color(0xFFF1F5F9),
                iconColor: Colors.black54,
                title: 'App Version',
                subtitle: 'AquaPure Dealer • v1.0.0+1',
                showChevron: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 8. Sign Out
        _stagger(
          7,
          _PressScale(
            onTap: _confirmSignOut,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded,
                      color: Color(0xFFDC2626), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Sign Out',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DealerHeroCard extends StatelessWidget {
  final AnimationController ambient;
  final String initials;
  final String businessName;
  final String contactName;
  final String email;
  final String status;
  final VoidCallback? onEdit;
  final VoidCallback? onCopyGst;

  const _DealerHeroCard({
    required this.ambient,
    required this.initials,
    required this.businessName,
    required this.contactName,
    required this.email,
    required this.status,
    this.onEdit,
    this.onCopyGst,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final Color dotColor;
    final String statusText;
    if (normalized == 'approved') {
      dotColor = const Color(0xFF4ADE80);
      statusText = 'VERIFIED DEALER';
    } else if (normalized == 'rejected' || normalized == 'suspended') {
      dotColor = const Color(0xFFFB7185);
      statusText = normalized.toUpperCase();
    } else {
      dotColor = _dealerAmber;
      statusText = 'VERIFICATION PENDING';
    }

    return AnimatedBuilder(
      animation: ambient,
      builder: (context, _) {
        final t = ambient.value * 2 * math.pi;
        final pulse = 0.5 + 0.5 * math.sin(t * 2);

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.navy, Color(0xFF0F294A), _dealerTeal],
            ),
            boxShadow: [
              BoxShadow(
                color: _dealerTeal.withValues(alpha: 0.30),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  right: -24 + math.sin(t) * 10,
                  top: -26 + math.cos(t) * 8,
                  child: Container(
                    width: 135,
                    height: 135,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _dealerTealLight.withValues(alpha: 0.16),
                    ),
                  ),
                ),
                Positioned(
                  left: -24 + math.cos(t) * 10,
                  bottom: -36 + math.sin(t) * 8,
                  child: Container(
                    width: 115,
                    height: 115,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                transform: GradientRotation(t),
                                colors: [
                                  _dealerAmber.withValues(alpha: 0.9),
                                  Colors.white.withValues(alpha: 0.25),
                                  _dealerTealLight.withValues(alpha: 0.9),
                                ],
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.white,
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navy,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  businessName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                if (contactName.isNotEmpty)
                                  Text(
                                    contactName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onEdit != null)
                            Material(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Edit Business Details',
                                onPressed: onEdit,
                                icon: const Icon(
                                  Icons.edit_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: dotColor.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dotColor,
                                    boxShadow: [
                                      BoxShadow(
                                        color: dotColor.withValues(
                                            alpha: 0.4 + 0.5 * pulse),
                                        blurRadius: 4 + 4 * pulse,
                                        spreadRadius: pulse,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  statusText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (onCopyGst != null)
                            TextButton.icon(
                              onPressed: onCopyGst,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 13),
                              label: const Text(
                                'Copy GST',
                                style: TextStyle(fontSize: 11.5),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VerificationStepperCard extends StatelessWidget {
  final String status;
  final String gstNumber;
  final String formattedAddress;
  final VoidCallback? onEdit;

  const _VerificationStepperCard({
    required this.status,
    required this.gstNumber,
    required this.formattedAddress,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final isApproved = normalized == 'approved';
    final isRejected = normalized == 'rejected' || normalized == 'suspended';
    final activeStep = isApproved ? 2 : (isRejected ? 1 : 1);

    final accentColor = isApproved
        ? const Color(0xFF15803D)
        : (isRejected ? const Color(0xFFDC2626) : const Color(0xFFD97706));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isApproved
                    ? Icons.verified_rounded
                    : (isRejected
                        ? Icons.error_outline_rounded
                        : Icons.hourglass_top_rounded),
                color: accentColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Dealer Verification Status',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              if (onEdit != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _dealerTeal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onEdit,
                  child: const Text('Edit', style: TextStyle(fontSize: 12.5)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StepDot(
                label: 'Submitted',
                done: true,
                color: _dealerTeal,
              ),
              _StepLine(active: activeStep >= 1, color: _dealerTeal),
              _StepDot(
                label: isRejected ? normalized.toUpperCase() : 'Review',
                done: activeStep >= 1,
                color: isRejected ? const Color(0xFFDC2626) : _dealerAmber,
              ),
              _StepLine(active: isApproved, color: const Color(0xFF15803D)),
              _StepDot(
                label: 'Approved',
                done: isApproved,
                color: const Color(0xFF15803D),
              ),
            ],
          ),
          if (gstNumber.isNotEmpty || formattedAddress.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 10),
            if (gstNumber.isNotEmpty)
              Text(
                'GSTIN: $gstNumber',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.navy,
                ),
              ),
            if (formattedAddress.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                formattedAddress,
                style: TextStyle(fontSize: 11.5, color: Colors.grey[600]),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final String label;
  final bool done;
  final Color color;

  const _StepDot({
    required this.label,
    required this.done,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? color : const Color(0xFFE2E8F0),
          ),
          child: Icon(
            done ? Icons.check_rounded : Icons.circle,
            size: done ? 14 : 6,
            color: done ? Colors.white : const Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: done ? FontWeight.w700 : FontWeight.w500,
            color: done ? AppTheme.navy : const Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool active;
  final Color color;

  const _StepLine({required this.active, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          height: 3,
          decoration: BoxDecoration(
            color: active ? color : const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

class _AnimatedStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valueText;
  final int? animateInt;
  final String caption;
  final Color color;

  const _AnimatedStatCard({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.caption,
    required this.color,
    this.animateInt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          if (animateInt != null)
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: animateInt!),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, value, __) => Text(
                '$value',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
            )
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valueText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
            ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? trailingBadge;
  final Color? trailingBadgeColor;
  final bool showChevron;

  const _SettingsTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.trailingBadge,
    this.trailingBadgeColor,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (trailingBadge != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: trailingBadgeColor ?? _dealerTeal,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  trailingBadge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (trailing != null)
              trailing!
            else if (showChevron)
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8), size: 21),
          ],
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _SwitchTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: value ? iconBg : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: value ? iconColor : const Color(0xFF94A3B8),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navy,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: _dealerTeal,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _TileDivider extends StatelessWidget {
  const _TileDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: 64,
      color: Color(0xFFF1F5F9),
    );
  }
}

class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _PressScale({required this.child, this.onTap});

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp:
          widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _SheetContainer extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Widget child;
  final double? maxHeightFactor;

  const _SheetContainer({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.child,
    this.maxHeightFactor,
  });

  @override
  Widget build(BuildContext context) {
    final maxH = maxHeightFactor == null
        ? null
        : MediaQuery.of(context).size.height * maxHeightFactor!;
    return Container(
      constraints: maxH == null ? null : BoxConstraints(maxHeight: maxH),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final Color color;

  const _PolicyRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ContactChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDFA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF99F6E4)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _dealerTeal, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style:
                        const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navy,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.copy_rounded, size: 16, color: Colors.black45),
          ],
        ),
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 10),
      title: Text(
        question,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      children: [
        Text(
          answer,
          style: TextStyle(fontSize: 12.5, color: Colors.grey[700], height: 1.4),
        ),
      ],
    );
  }
}
