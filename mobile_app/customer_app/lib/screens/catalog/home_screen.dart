import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../cart/cart_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../services/service_booking_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  void _goToTab(int index) {
    if (_tab == index) return;
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider).value ?? [];
    final unreadNotifs = (ref.watch(myNotificationsProvider).value ?? [])
        .where((n) => !n.isRead)
        .length;

    final pages = [
      _CustomerDashboardTab(
        key: const ValueKey('tab_home'),
        onNavigateTab: _goToTab,
      ),
      const CartScreen(key: ValueKey('tab_cart')),
      const OrdersScreen(key: ValueKey('tab_orders')),
      const ServiceBookingScreen(key: ValueKey('tab_service')),
      const ProfileScreen(key: ValueKey('tab_profile')),
    ];

    final titles = [
      'AquaPure',
      'My Cart',
      'My Orders',
      'Service Booking',
      'Profile',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0EA5E9), AppTheme.primarySky],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.water_drop_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                titles[_tab],
                key: ValueKey(titles[_tab]),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/notifications'),
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unreadNotifs > 0,
              label: Text('$unreadNotifs'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: pages[_tab],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _goToTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartItems.isNotEmpty,
              label: Text('${cartItems.length}'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartItems.isNotEmpty,
              label: Text('${cartItems.length}'),
              child: const Icon(Icons.shopping_cart_rounded),
            ),
            label: 'Cart',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          const NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build_rounded),
            label: 'Service',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _CustomerDashboardTab extends ConsumerStatefulWidget {
  final void Function(int tabIndex) onNavigateTab;

  const _CustomerDashboardTab({
    super.key,
    required this.onNavigateTab,
  });

  @override
  ConsumerState<_CustomerDashboardTab> createState() =>
      _CustomerDashboardTabState();
}

class _CustomerDashboardTabState extends ConsumerState<_CustomerDashboardTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _catalogKey = GlobalKey();
  String _selectedCategory = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _scrollToCatalog() {
    final ctx = _catalogKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _quickAddToCart(ProductModel product) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please wait for profile to load.')),
      );
      return;
    }
    if (product.stock <= 0) return;

    final current = List<CartItemModel>.from(ref.read(cartProvider).value ?? []);
    final idx = current.indexWhere((i) => i.productId == product.id);
    if (idx >= 0) {
      final existing = current[idx];
      final nextQty = math.min(existing.quantity + 1, product.stock);
      current[idx] = CartItemModel(
        productId: existing.productId,
        productName: existing.productName,
        productImage: existing.productImage,
        sku: existing.sku,
        quantity: nextQty,
        unitPrice: product.customerPrice,
      );
    } else {
      current.add(
        CartItemModel(
          productId: product.id,
          productName: product.name,
          productImage: product.images.isNotEmpty ? product.images.first : '',
          sku: product.sku,
          quantity: 1,
          unitPrice: product.customerPrice,
        ),
      );
    }

    await ref
        .read(firestoreServiceProvider)
        .saveCart(user.uid, user.role, current);

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Added "${product.name}" to cart'),
            action: SnackBarAction(
              label: 'View Cart',
              onPressed: () => widget.onNavigateTab(1),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final productsAsync = ref.watch(productsProvider);
    final cartItems = ref.watch(cartProvider).value ?? [];
    final orders = ref.watch(myOrdersProvider).value ?? [];
    final bookings = ref.watch(myServiceBookingsProvider).value ?? [];
    final unreadNotifs = (ref.watch(myNotificationsProvider).value ?? [])
        .where((n) => !n.isRead)
        .length;

    final firstName = (user?.name ?? '').trim().isNotEmpty
        ? user!.name.trim().split(' ').first
        : 'there';
    final activeOrders = orders
        .where((o) => o.status != 'cancelled' && o.status != 'delivered')
        .length;
    final cartUnits = cartItems.fold<int>(0, (sum, i) => sum + i.quantity);
    final activeServices = bookings
        .where((b) => b.status != 'cancelled' && b.status != 'completed')
        .length;
    final latestOrder = orders.isNotEmpty ? orders.first : null;
    final latestBooking = bookings.isNotEmpty ? bookings.first : null;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(productsProvider);
        ref.invalidate(myOrdersProvider);
        ref.invalidate(myServiceBookingsProvider);
        ref.invalidate(cartProvider);
        await Future<void>.delayed(const Duration(milliseconds: 450));
      },
      child: CustomScrollView(
        controller: _scrollCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // 1. Animated Hero Greeting Banner
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _FadeSlideIn(
                delayMs: 0,
                child: _CustomerHeroCard(
                  ambientCtrl: _ambientCtrl,
                  greeting: _greeting(),
                  firstName: firstName,
                  activeOrders: activeOrders,
                  onExploreTap: _scrollToCatalog,
                  onBookServiceTap: () => widget.onNavigateTab(3),
                ),
              ),
            ),
          ),

          // 2. Animated Live Stats Row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _FadeSlideIn(
                delayMs: 90,
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        icon: Icons.local_shipping_outlined,
                        label: 'Orders',
                        value: orders.length,
                        subtitle:
                            activeOrders > 0 ? '$activeOrders active' : 'All set',
                        accent: const Color(0xFF0284C7),
                        onTap: () => widget.onNavigateTab(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        icon: Icons.shopping_bag_outlined,
                        label: 'Cart',
                        value: cartUnits,
                        subtitle: cartItems.isEmpty
                            ? 'Empty'
                            : '${cartItems.length} item${cartItems.length == 1 ? '' : 's'}',
                        accent: const Color(0xFF0D9488),
                        onTap: () => widget.onNavigateTab(1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        icon: Icons.build_circle_outlined,
                        label: 'Services',
                        value: bookings.length,
                        subtitle: activeServices > 0
                            ? '$activeServices scheduled'
                            : 'Book now',
                        accent: const Color(0xFF6366F1),
                        onTap: () => widget.onNavigateTab(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Quick Actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: _FadeSlideIn(
                delayMs: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _QuickActionButton(
                          icon: Icons.water_drop_rounded,
                          label: 'Purifiers',
                          color: const Color(0xFF0284C7),
                          onTap: _scrollToCatalog,
                        ),
                        _QuickActionButton(
                          icon: Icons.handyman_rounded,
                          label: 'Service',
                          color: const Color(0xFF6366F1),
                          onTap: () => widget.onNavigateTab(3),
                        ),
                        _QuickActionButton(
                          icon: Icons.receipt_long_rounded,
                          label: 'Track',
                          color: const Color(0xFF0D9488),
                          onTap: () => widget.onNavigateTab(2),
                        ),
                        _QuickActionButton(
                          icon: Icons.notifications_active_rounded,
                          label: 'Alerts',
                          color: const Color(0xFFF59E0B),
                          badgeCount: unreadNotifs,
                          onTap: () => context.push('/notifications'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Live Order / Service Tracker Card (interactive!)
          if (latestOrder != null || latestBooking != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: _FadeSlideIn(
                  delayMs: 210,
                  child: latestOrder != null
                      ? _LiveOrderCard(
                          order: latestOrder,
                          ambientCtrl: _ambientCtrl,
                          onTap: () => widget.onNavigateTab(2),
                        )
                      : _LiveServiceCard(
                          booking: latestBooking!,
                          onTap: () => widget.onNavigateTab(3),
                        ),
                ),
              ),
            ),

          // 5. Catalog Search & Categories Header
          SliverToBoxAdapter(
            child: productsAsync.maybeWhen(
              data: (products) {
                final categories = <String>{
                  'All',
                  ...products.map((p) => p.categoryName),
                }.toList();

                return Padding(
                  key: _catalogKey,
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                  child: _FadeSlideIn(
                    delayMs: 250,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Featured Purifiers',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.navy,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${products.length} available',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primarySky,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (v) =>
                              setState(() => _searchQuery = v.trim()),
                          decoration: InputDecoration(
                            hintText: 'Search water purifiers or categories...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                        if (categories.length > 1) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: categories.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, idx) {
                                final cat = categories[idx];
                                final selected = cat == _selectedCategory;
                                return _AnimatedCategoryChip(
                                  label: cat,
                                  selected: selected,
                                  selectedColor: AppTheme.primarySky,
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
              orElse: () => Padding(
                key: _catalogKey,
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                child: const Text(
                  'Featured Purifiers',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
              ),
            ),
          ),

          // 6. Animated Product Grid
          productsAsync.when(
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (e, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text('Error loading catalog: $e')),
              ),
            ),
            data: (products) {
              final filtered = products.where((p) {
                final catMatch = _selectedCategory == 'All' ||
                    p.categoryName == _selectedCategory;
                final q = _searchQuery.toLowerCase();
                final queryMatch = q.isEmpty ||
                    p.name.toLowerCase().contains(q) ||
                    p.categoryName.toLowerCase().contains(q) ||
                    p.sku.toLowerCase().contains(q);
                return catMatch && queryMatch;
              }).toList();

              if (filtered.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          products.isEmpty
                              ? 'No products available right now.'
                              : 'No purifiers match your filter.',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        if (products.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _searchQuery = '';
                                _selectedCategory = 'All';
                              });
                            },
                            child: const Text('Clear Filters'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.66,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final p = filtered[index];
                      return _FadeSlideIn(
                        delayMs: math.min(index * 70, 420),
                        child: _CustomerProductCard(
                          product: p,
                          onTap: () =>
                              context.push('/product/${p.id}', extra: p),
                          onAddTap: () => _quickAddToCart(p),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              );
            },
          ),

          // 7. Care Promise Footer Banner
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              child: _FadeSlideIn(
                delayMs: 320,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Row(
                    children: [
                      _TrustItem(
                        icon: Icons.verified_user_outlined,
                        label: 'Genuine\nWarranty',
                      ),
                      _TrustItem(
                        icon: Icons.engineering_outlined,
                        label: 'Free Expert\nInstall',
                      ),
                      _TrustItem(
                        icon: Icons.support_agent_rounded,
                        label: '24/7 Care\nSupport',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerHeroCard extends StatelessWidget {
  final AnimationController ambientCtrl;
  final String greeting;
  final String firstName;
  final int activeOrders;
  final VoidCallback onExploreTap;
  final VoidCallback onBookServiceTap;

  const _CustomerHeroCard({
    required this.ambientCtrl,
    required this.greeting,
    required this.firstName,
    required this.activeOrders,
    required this.onExploreTap,
    required this.onBookServiceTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0EA5E9), AppTheme.primarySky, AppTheme.navy],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primarySky.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Animated ambient water ripples
          AnimatedBuilder(
            animation: ambientCtrl,
            builder: (context, _) {
              final t = ambientCtrl.value;
              return Positioned(
                right: -28 + (t * 10),
                top: -30 - (t * 8),
                child: Container(
                  width: 150 + (t * 18),
                  height: 150 + (t * 18),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: ambientCtrl,
            builder: (context, _) {
              final t = ambientCtrl.value;
              return Positioned(
                right: 12,
                bottom: -45 + (t * 12),
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _PulsingDot(
                                  controller: ambientCtrl,
                                  color: const Color(0xFF6EE7B7),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  activeOrders > 0
                                      ? '$activeOrders Active Order${activeOrders == 1 ? '' : 's'}'
                                      : 'Pure Water Care',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '$greeting, $firstName!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Smart RO/UV purifiers & doorstep maintenance for your family.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedBuilder(
                      animation: ambientCtrl,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, -5 + (ambientCtrl.value * 10)),
                        child: child,
                      ),
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: onExploreTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primarySky,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.storefront_rounded, size: 18),
                      label: const Text(
                        'Shop Now',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: onBookServiceTap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.build_rounded, size: 16),
                      label: const Text('Book Service'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.toDouble()),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text(
                  '${v.round()}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final int badgeCount;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Badge(
                    isLabelVisible: badgeCount > 0,
                    label: Text('$badgeCount'),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 20, color: color),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveOrderCard extends StatelessWidget {
  final OrderModel order;
  final AnimationController ambientCtrl;
  final VoidCallback onTap;

  const _LiveOrderCard({
    required this.order,
    required this.ambientCtrl,
    required this.onTap,
  });

  double _progressForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 0.25;
      case 'confirmed':
      case 'processing':
        return 0.5;
      case 'shipped':
      case 'out_for_delivery':
        return 0.78;
      case 'delivered':
        return 1.0;
      default:
        return 0.2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progressForStatus(order.status);
    final isCancelled = order.status.toLowerCase() == 'cancelled';
    final statusColor = isCancelled
        ? Colors.redAccent
        : order.status.toLowerCase() == 'delivered'
            ? const Color(0xFF10B981)
            : AppTheme.primarySky;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _PulsingDot(controller: ambientCtrl, color: statusColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Latest Order • ${order.orderRef}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      order.status.toUpperCase().replaceAll('_', ' '),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (_, val, __) => LinearProgressIndicator(
                    value: val,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${order.itemsCount} item${order.itemsCount == 1 ? '' : 's'} • ₹${order.totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                  const Spacer(),
                  const Text(
                    'Track',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primarySky,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppTheme.primarySky,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveServiceCard extends StatelessWidget {
  final ServiceBookingModel booking;
  final VoidCallback onTap;

  const _LiveServiceCard({
    required this.booking,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.build_rounded,
                  color: Color(0xFF6366F1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Service • ${booking.bookingRef}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${booking.serviceType.toUpperCase()} • ${booking.preferredDate} (${booking.preferredSlot})',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedCategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _AnimatedCategoryChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? selectedColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? selectedColor : const Color(0xFFCBD5E1),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: selectedColor.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.navy,
          ),
        ),
      ),
    );
  }
}

class _CustomerProductCard extends StatefulWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  const _CustomerProductCard({
    required this.product,
    required this.onTap,
    required this.onAddTap,
  });

  @override
  State<_CustomerProductCard> createState() => _CustomerProductCardState();
}

class _CustomerProductCardState extends State<_CustomerProductCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final discount = p.mrp > p.customerPrice && p.mrp > 0
        ? (((p.mrp - p.customerPrice) / p.mrp) * 100).round()
        : 0;
    final inStock = p.stock > 0;
    final lowStock = p.stock > 0 && p.stock <= 5;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'product-image-${p.id}',
                      child: p.images.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: p.images.first,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: const Color(0xFFF1F5F9),
                              ),
                              errorWidget: (_, __, ___) => const Icon(
                                Icons.water_drop_outlined,
                                size: 40,
                                color: AppTheme.primarySky,
                              ),
                            )
                          : Container(
                              color: const Color(0xFFE0F2FE),
                              child: const Center(
                                child: Icon(
                                  Icons.water_drop_rounded,
                                  size: 42,
                                  color: AppTheme.primarySky,
                                ),
                              ),
                            ),
                    ),
                    if (discount > 0)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$discount% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          !inStock
                              ? 'Out of stock'
                              : lowStock
                                  ? 'Only ${p.stock} left'
                                  : 'In stock',
                          style: TextStyle(
                            color: !inStock
                                ? const Color(0xFFFCA5A5)
                                : lowStock
                                    ? const Color(0xFFFCD34D)
                                    : Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.categoryName,
                      style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppTheme.navy,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₹${p.customerPrice.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppTheme.primarySky,
                                ),
                              ),
                              if (p.mrp > p.customerPrice)
                                Text(
                                  '₹${p.mrp.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 30,
                          width: 30,
                          child: IconButton.filled(
                            onPressed: inStock ? widget.onAddTap : null,
                            padding: EdgeInsets.zero,
                            iconSize: 17,
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.primarySky,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded),
                            tooltip: 'Add to cart',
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
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TrustItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primarySky, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.navy,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatelessWidget {
  final AnimationController controller;
  final Color color;

  const _PulsingDot({required this.controller, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final scale = 0.85 + (controller.value * 0.35);
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}

class _FadeSlideIn extends StatelessWidget {
  final int delayMs;
  final Widget child;

  const _FadeSlideIn({required this.delayMs, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
