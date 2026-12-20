import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';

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
    if (trimmed.isEmpty) return 'A';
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
          title: 'Edit Profile',
          subtitle: 'Update your contact details in real time',
          icon: Icons.edit_rounded,
          accent: AppTheme.primarySky,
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
                      (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                    hintText: '+91 98765 43210',
                  ),
                  validator: (v) => (v != null &&
                          v.trim().isNotEmpty &&
                          v.trim().replaceAll(RegExp(r'\D'), '').length < 10)
                      ? 'Enter a valid 10-digit number'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: user.email,
                  readOnly: true,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Email Address (read-only)',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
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
                              _showSnack('Profile updated successfully');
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
            title: 'Saved Addresses',
            subtitle: 'Used for purifier delivery & technician visits',
            icon: Icons.location_on_rounded,
            accent: const Color(0xFF0EA5E9),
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
                      color: AppTheme.lightSkyBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFDCE9F7)),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.add_location_alt_outlined,
                          size: 36,
                          color: AppTheme.primarySky,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'No saved addresses yet',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Add your home or office address for faster checkout.',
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
                                ? const Color(0xFFF0F9FF)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: addr.isDefault
                                  ? AppTheme.primarySky
                                  : const Color(0xFFE2E8F0),
                              width: addr.isDefault ? 1.4 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    addr.label.toLowerCase() == 'office'
                                        ? Icons.business_rounded
                                        : Icons.home_rounded,
                                    size: 18,
                                    color: AppTheme.primarySky,
                                  ),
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
                                        color: AppTheme.primarySky,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'DEFAULT',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.4,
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
                                      _showSnack('Address removed');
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
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 28),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(firestoreServiceProvider)
                                        .setDefaultAddress(user.uid, addr.id);
                                    _showSnack('Default address updated');
                                  },
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    size: 15,
                                  ),
                                  label: const Text('Set as default',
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
                    onPressed: () => _openAddressForm(user),
                    icon: const Icon(Icons.add_location_alt_rounded),
                    label: const Text('Add New Address'),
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
    String label = existing?.label ?? 'Home';
    bool isDefault = existing?.isDefault ?? true;
    bool saving = false;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => _SheetContainer(
          title: existing == null ? 'Add Address' : 'Edit Address',
          subtitle: 'Delivery & service technician address',
          icon: Icons.home_work_outlined,
          accent: AppTheme.primarySky,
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
                    children: ['Home', 'Office', 'Other'].map((tag) {
                      final selected = label == tag;
                      return ChoiceChip(
                        label: Text(tag),
                        selected: selected,
                        onSelected: (_) => setSheetState(() => label = tag),
                        selectedColor: const Color(0xFFBAE6FD),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Recipient Name',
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
                      labelText: 'Phone Number',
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
                      labelText: 'Flat / Street / Landmark',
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
                    onChanged: (v) => setSheetState(() => isDefault = v),
                    title: const Text(
                      'Set as default address',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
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
                                    ? 'Address added'
                                    : 'Address updated');
                              } catch (e) {
                                setSheetState(() => saving = false);
                                _showSnack('Failed to save: $e', isError: true);
                              }
                            },
                      icon: const Icon(Icons.save_rounded),
                      label: Text(saving ? 'Saving...' : 'Save Address'),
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
        subtitle: 'Saved to your AquaPure account preferences',
        icon: Icons.translate_rounded,
        accent: const Color(0xFF6366F1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _languages.map((lang) {
            final selected = user.preferredLanguage == lang;
            return ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              tileColor: selected ? const Color(0xFFF0F9FF) : null,
              leading: Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppTheme.primarySky : Colors.grey,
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
        icon: const Icon(Icons.lock_reset_rounded,
            color: AppTheme.primarySky, size: 36),
        title: const Text('Reset Password?'),
        content: Text(
          'We will send a secure password reset link to:\n\n${user.email}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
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

  void _openWarrantySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _SheetContainer(
        title: 'Filter & Warranty Guide',
        subtitle: 'Recommended care schedule for peak water purity',
        icon: Icons.water_drop_rounded,
        accent: Color(0xFF0EA5E9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ScheduleRow(
              icon: Icons.filter_alt_outlined,
              title: 'Sediment Filter',
              interval: 'Every 6 Months',
              detail: 'Removes rust, sand, and visible dust particles.',
              color: Color(0xFF0284C7),
            ),
            SizedBox(height: 10),
            _ScheduleRow(
              icon: Icons.bubble_chart_outlined,
              title: 'Carbon Block Filter',
              interval: 'Every 6–12 Months',
              detail: 'Eliminates chlorine, odor, and organic impurities.',
              color: Color(0xFF0D9488),
            ),
            SizedBox(height: 10),
            _ScheduleRow(
              icon: Icons.verified_user_outlined,
              title: 'RO Membrane & UV Lamp',
              interval: 'Every 18–24 Months',
              detail: 'Ensures optimal TDS balance and bacteria removal.',
              color: Color(0xFF4F46E5),
            ),
            SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFF0F9FF),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.shield_outlined,
                        color: AppTheme.primarySky, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Standard 1-year comprehensive warranty on all new AquaPure purifiers (extendable via AMC).',
                        style: TextStyle(fontSize: 12, color: AppTheme.navy),
                      ),
                    ),
                  ],
                ),
              ),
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
        title: 'Help & Support',
        subtitle: 'Mon–Sat, 9:00 AM – 7:00 PM IST',
        icon: Icons.support_agent_rounded,
        accent: const Color(0xFF0D9488),
        maxHeightFactor: 0.85,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ContactChip(
                icon: Icons.call_rounded,
                label: 'Customer Care',
                value: '1800-120-2782',
                onTap: () => _copyText('1800-120-2782', 'Support number'),
              ),
              const SizedBox(height: 10),
              _ContactChip(
                icon: Icons.mail_rounded,
                label: 'Email Support',
                value: 'support@aquapure.in',
                onTap: () => _copyText('support@aquapure.in', 'Support email'),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Quick FAQs',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const _FaqItem(
                question: 'How long does installation take?',
                answer:
                    'Once your order is delivered, our certified technician contacts you within 24 hours to complete free standard installation.',
              ),
              const _FaqItem(
                question: 'How do I book filter replacement?',
                answer:
                    'Open the Service tab at the bottom, pick Maintenance / Filter Replacement, choose your preferred date & slot, and submit.',
              ),
              const _FaqItem(
                question: 'Can I cancel a pending order?',
                answer:
                    'Yes, pending orders can be cancelled before dispatch from the Orders tab or by contacting support.',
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
        title: 'Privacy & Terms',
        subtitle: 'How AquaPure protects your account data',
        icon: Icons.policy_outlined,
        accent: AppTheme.navy,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '• Your personal details, addresses, and order records are secured via Firebase Authentication and Firestore access rules.\n'
              '• Push notification tokens are used strictly for order updates, service technician schedules, and alerts you opt into.\n'
              '• Payment details are processed safely via Razorpay; AquaPure never stores your card or UPI PIN.',
              style: TextStyle(fontSize: 13, height: 1.55, color: Colors.black87),
            ),
            SizedBox(height: 14),
            Text(
              'AquaPure Water Purifier Platform • © 2026',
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
          'You will need to sign back in to view your orders, cart, and service bookings.',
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
    final start = (index * 0.09).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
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
    final orders = ref.watch(myOrdersProvider).value ?? [];
    final services = ref.watch(myServiceBookingsProvider).value ?? [];
    final notifications = ref.watch(myNotificationsProvider).value ?? [];
    final addresses = ref.watch(myAddressesProvider).value ?? [];

    final unreadCount = notifications.where((n) => !n.isRead).length;
    final totalSpent =
        orders.fold<double>(0, (sum, order) => sum + order.totalAmount);
    final orderPref = user?.notificationPrefs['orders'] ?? true;
    final servicePref = user?.notificationPrefs['services'] ?? true;
    final promoPref = user?.notificationPrefs['promotions'] ?? true;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // 1. Animated Hero Profile Card
        _stagger(
          0,
          _AnimatedHeroCard(
            ambient: _ambientController,
            initials: _initials(user?.name ?? 'G'),
            name: (user?.name.isNotEmpty ?? false) ? user!.name : 'Guest User',
            email: user?.email ?? '',
            phone: user?.phone ?? '',
            statusLabel: (user?.status ?? 'active').toUpperCase(),
            onEdit: user == null ? null : () => _openEditProfile(user),
            onCopyId: user == null
                ? null
                : () => _copyText(user.uid, 'Account ID'),
          ),
        ),
        const SizedBox(height: 14),

        // 2. Live Animated Stats Row
        _stagger(
          1,
          Row(
            children: [
              Expanded(
                child: _AnimatedStatCard(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Orders',
                  count: orders.length,
                  caption: totalSpent > 0 ? _formatInr(totalSpent) : '₹0 spent',
                  color: AppTheme.primarySky,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AnimatedStatCard(
                  icon: Icons.build_circle_outlined,
                  label: 'Services',
                  count: services.length,
                  caption: 'Bookings',
                  color: const Color(0xFF0D9488),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AnimatedStatCard(
                  icon: Icons.notifications_active_outlined,
                  label: 'Unread',
                  count: unreadCount,
                  caption: 'Alerts',
                  color: const Color(0xFFF59E0B),
                  onTap: () => context.push('/notifications'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 3. Account Details Section
        _stagger(
          2,
          _SettingsSection(
            title: 'ACCOUNT DETAILS',
            children: [
              _SettingsTile(
                icon: Icons.person_outline_rounded,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: AppTheme.primarySky,
                title: 'Edit Personal Profile',
                subtitle: (user?.phone.isNotEmpty ?? false)
                    ? '${user!.name} • ${user.phone}'
                    : 'Add phone number & update name',
                onTap: user == null ? null : () => _openEditProfile(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.location_on_outlined,
                iconBg: const Color(0xFFDCFCE7),
                iconColor: const Color(0xFF15803D),
                title: 'Saved Delivery Addresses',
                subtitle: addresses.isEmpty
                    ? 'Add home or office address'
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
                title: 'Customer ID',
                subtitle: user == null
                    ? 'Not signed in'
                    : '${user.uid.substring(0, math.min(12, user.uid.length))}...',
                trailing: const Icon(Icons.copy_rounded,
                    size: 16, color: Colors.black45),
                onTap: user == null
                    ? null
                    : () => _copyText(user.uid, 'Customer ID'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4. Preferences & Notification Settings
        _stagger(
          3,
          _SettingsSection(
            title: 'PREFERENCES & NOTIFICATIONS',
            children: [
              _SwitchTile(
                icon: Icons.local_shipping_outlined,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: AppTheme.primarySky,
                title: 'Order & Dispatch Alerts',
                subtitle: 'Live updates from confirmation to delivery',
                value: orderPref,
                onChanged: user == null
                    ? null
                    : (v) => _togglePref(user, 'orders', v),
              ),
              const _TileDivider(),
              _SwitchTile(
                icon: Icons.handyman_outlined,
                iconBg: const Color(0xFFCCFBF1),
                iconColor: const Color(0xFF0F766E),
                title: 'Service & AMC Reminders',
                subtitle: 'Technician arrival & filter change alerts',
                value: servicePref,
                onChanged: user == null
                    ? null
                    : (v) => _togglePref(user, 'services', v),
              ),
              const _TileDivider(),
              _SwitchTile(
                icon: Icons.local_offer_outlined,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFFB45309),
                title: 'Offers & New Models',
                subtitle: 'Seasonal discounts & purifier launches',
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
                    : 'You are all caught up',
                trailingBadge: unreadCount > 0 ? '$unreadCount' : null,
                trailingBadgeColor: const Color(0xFFDC2626),
                onTap: () => context.push('/notifications'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 5. Security & Water Care
        _stagger(
          4,
          _SettingsSection(
            title: 'SECURITY & WATER CARE',
            children: [
              _SettingsTile(
                icon: Icons.lock_reset_rounded,
                iconBg: const Color(0xFFF1F5F9),
                iconColor: AppTheme.navy,
                title: 'Reset / Change Password',
                subtitle: 'Send a reset link to your email',
                onTap: user == null ? null : () => _confirmPasswordReset(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.sync_rounded,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: AppTheme.primarySky,
                title: 'Sync Push Notifications',
                subtitle: 'Refresh device FCM token for alerts',
                trailing: RotationTransition(
                  turns: _syncSpinController,
                  child: Icon(
                    Icons.autorenew_rounded,
                    size: 18,
                    color: _syncingToken ? AppTheme.primarySky : Colors.black45,
                  ),
                ),
                onTap: () => _refreshFcm(user),
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.water_drop_outlined,
                iconBg: const Color(0xFFCCFBF1),
                iconColor: const Color(0xFF0F766E),
                title: 'Filter & Warranty Guide',
                subtitle: 'Replacement schedule & AMC coverage',
                onTap: _openWarrantySheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6. Support & App Info
        _stagger(
          5,
          _SettingsSection(
            title: 'SUPPORT & ABOUT',
            children: [
              _SettingsTile(
                icon: Icons.support_agent_rounded,
                iconBg: const Color(0xFFDCFCE7),
                iconColor: const Color(0xFF15803D),
                title: 'Help & Customer Support',
                subtitle: 'Phone, email & quick FAQs',
                onTap: _openSupportSheet,
              ),
              const _TileDivider(),
              _SettingsTile(
                icon: Icons.policy_outlined,
                iconBg: const Color(0xFFF1F5F9),
                iconColor: AppTheme.navy,
                title: 'Privacy Policy & Terms',
                subtitle: 'Data safety & payment protection',
                onTap: _openPrivacySheet,
              ),
              const _TileDivider(),
              const _SettingsTile(
                icon: Icons.info_outline_rounded,
                iconBg: Color(0xFFF1F5F9),
                iconColor: Colors.black54,
                title: 'App Version',
                subtitle: 'AquaPure Customer • v1.0.0+1',
                showChevron: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 7. Sign Out Button
        _stagger(
          6,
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

class _AnimatedHeroCard extends StatelessWidget {
  final AnimationController ambient;
  final String initials;
  final String name;
  final String email;
  final String phone;
  final String statusLabel;
  final VoidCallback? onEdit;
  final VoidCallback? onCopyId;

  const _AnimatedHeroCard({
    required this.ambient,
    required this.initials,
    required this.name,
    required this.email,
    required this.phone,
    required this.statusLabel,
    this.onEdit,
    this.onCopyId,
  });

  @override
  Widget build(BuildContext context) {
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
              colors: [Color(0xFF0A2540), AppTheme.primarySky, Color(0xFF0EA5E9)],
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primarySky.withValues(alpha: 0.28),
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
                  right: -28 + math.sin(t) * 10,
                  top: -24 + math.cos(t) * 8,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                ),
                Positioned(
                  left: -20 + math.cos(t) * 12,
                  bottom: -36 + math.sin(t) * 8,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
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
                                  Colors.white.withValues(alpha: 0.9),
                                  Colors.white.withValues(alpha: 0.25),
                                  Colors.white.withValues(alpha: 0.9),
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
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                                if (phone.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    phone,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (onEdit != null)
                            Material(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Edit Profile',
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
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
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
                                    color: const Color(0xFF4ADE80),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF4ADE80)
                                            .withValues(alpha: 0.4 + 0.5 * pulse),
                                        blurRadius: 4 + 4 * pulse,
                                        spreadRadius: pulse,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'CUSTOMER • $statusLabel',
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
                          if (onCopyId != null)
                            TextButton.icon(
                              onPressed: onCopyId,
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
                                'Copy ID',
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

class _AnimatedStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final String caption;
  final Color color;
  final VoidCallback? onTap;

  const _AnimatedStatCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.caption,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressScale(
      onTap: onTap,
      child: Container(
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
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: count),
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
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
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
                  color: trailingBadgeColor ?? AppTheme.primarySky,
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
            activeTrackColor: AppTheme.primarySky,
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
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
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

class _ScheduleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String interval;
  final String detail;
  final Color color;

  const _ScheduleRow({
    required this.icon,
    required this.title,
    required this.interval,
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        interval,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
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
          color: AppTheme.lightSkyBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDCE9F7)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primarySky, size: 20),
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
