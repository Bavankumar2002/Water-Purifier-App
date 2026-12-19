import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/app_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final dealer = ref.watch(currentDealerProvider).value;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 32,
                  child: Icon(Icons.store, size: 32),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.name ?? 'Dealer Account',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(user?.email ?? '',
                    style: TextStyle(color: Colors.grey[600])),
                const SizedBox(height: 8),
                const Chip(
                  label: Text('Account: DEALER'),
                ),
              ],
            ),
          ),
        ),
        if (dealer != null) ...[
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.store_outlined),
              title: Text(dealer.businessName),
              subtitle: Text(
                'GSTIN: ${dealer.gstNumber}\nStatus: ${dealer.status.toUpperCase()}',
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.push('/notifications'),
          icon: const Icon(Icons.notifications_outlined),
          label: const Text('View Notifications'),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () async {
            await ref.read(authServiceProvider).signOut();
            if (context.mounted) context.go('/login');
          },
          icon: const Icon(Icons.logout),
          label: const Text('Sign Out'),
        ),
      ],
    );
  }
}
