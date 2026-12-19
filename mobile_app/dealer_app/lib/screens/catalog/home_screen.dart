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

const Color _dealerTeal = Color(0xFF0F766E);
const Color _dealerSlate = Color(0xFF0F294A);
const Color _dealerAmber = Color(0xFFF59E0B);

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
      _DealerDashboardTab(
        key: const ValueKey('dealer_home'),
        onNavigateTab: _goToTab,
      ),
      const CartScreen(key: ValueKey('dealer_cart')),
      const OrdersScreen(key: ValueKey('dealer_orders')),
      const ServiceBookingScreen(key: ValueKey('dealer_service')),
      const ProfileScreen(key: ValueKey('dealer_profile')),
    ];

    final titles = [
      'AquaPure Dealer',
      'Bulk Cart',
      'Bulk Orders',
      'Service Requests',
      'Business Profile',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.navy, _dealerTeal],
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
        indicatorColor: const Color(0xFFCCFBF1),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: _dealerTeal),
            label: 'Dashboard',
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
              child:
                  const Icon(Icons.shopping_cart_rounded, color: _dealerTeal),
            ),
            label: 'Cart',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: _dealerTeal),
            label: 'Orders',
          ),
          const NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build_rounded, color: _dealerTeal),
            label: 'Service',
          ),
          const NavigationDestination(
            icon: Icon(Icons.store_outlined),
            selectedIcon: Icon(Icons.store_rounded, color: _dealerTeal),
            label: 'Business',
          ),
        ],
      ),
    );
  }
}

enum _DealerSort { featured, lowPrice, bestMargin }

class _DealerDashboardTab extends ConsumerStatefulWidget {
  final void Function(int tabIndex) onNavigateTab;

  const _DealerDashboardTab({
    super.key,
    required this.onNavigateTab,
  });

  @override
  ConsumerState<_DealerDashboardTab> createState() =>
      _DealerDashboardTabState();
}

class _DealerDashboardTabState extends ConsumerState<_DealerDashboardTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _catalogKey = GlobalKey();
  String _selectedCategory = 'All';
  String _searchQuery = '';
  _DealerSort _sort = _DealerSort.featured;
  bool _showGstDetails = false;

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

  double _marginPct(ProductModel p) {
    if (p.customerPrice <= 0 || p.dealerPrice >= p.customerPrice) return 0;
    return ((p.customerPrice - p.dealerPrice) / p.customerPrice) * 100;
  }

  Future<void> _quickAddBulk(
    ProductModel product, {
    required bool isApprovedDealer,
  }) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please wait for profile to load.')),
      );
      return;
    }
    if (product.stock <= 0) return;

    final addQty = isApprovedDealer
        ? math.min(product.minBulkQty, product.stock)
        : 1;
    final unitPrice = product.priceForRole(isApprovedDealer: isApprovedDealer);

    final current = List<CartItemModel>.from(ref.read(cartProvider).value ?? []);
    final idx = current.indexWhere((i) => i.productId == product.id);
    if (idx >= 0) {
      final existing = current[idx];
      final nextQty = math.min(existing.quantity + addQty, product.stock);
      current[idx] = CartItemModel(
        productId: existing.productId,
        productName: existing.productName,
        productImage: existing.productImage,
        sku: existing.sku,
        quantity: nextQty,
        unitPrice: unitPrice,
      );
    } else {
      current.add(
        CartItemModel(
          productId: product.id,
          productName: product.name,
          productImage: product.images.isNotEmpty ? product.images.first : '',
          sku: product.sku,
          quantity: addQty,
          unitPrice: unitPrice,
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
            content: Text(
              'Added $addQty unit${addQty == 1 ? '' : 's'} of "${product.name}" to bulk cart',
            ),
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
    final dealer = ref.watch(currentDealerProvider).value;
    final isApprovedDealer = dealer?.isApproved ?? false;
    final productsAsync = ref.watch(productsProvider);
    final products = productsAsync.value ?? [];
    final cartItems = ref.watch(cartProvider).value ?? [];
    final orders = ref.watch(myOrdersProvider).value ?? [];
    final unreadNotifs = (ref.watch(myNotificationsProvider).value ?? [])
        .where((n) => !n.isRead)
        .length;

    final totalSpend = orders
        .where((o) => o.status.toLowerCase() != 'cancelled')
        .fold<double>(0, (sum, o) => sum + o.totalAmount);
    final activeOrders = orders
        .where((o) => o.status != 'cancelled' && o.status != 'delivered')
        .length;
    final cartUnits = cartItems.fold<int>(0, (sum, i) => sum + i.quantity);
    final cartSubtotal =
        cartItems.fold<double>(0, (sum, i) => sum + i.totalPrice);
    final marginProducts =
        products.where((p) => p.customerPrice > p.dealerPrice).toList();
    final avgMargin = marginProducts.isEmpty
        ? 0.0
        : marginProducts.fold<double>(0, (s, p) => s + _marginPct(p)) /
            marginProducts.length;
    final latestOrder = orders.isNotEmpty ? orders.first : null;

    return RefreshIndicator(
      color: _dealerTeal,
      onRefresh: () async {
        ref.invalidate(currentDealerProvider);
        ref.invalidate(productsProvider);
        ref.invalidate(myOrdersProvider);
        ref.invalidate(cartProvider);
        await Future<void>.delayed(const Duration(milliseconds: 450));
      },
      child: CustomScrollView(
        controller: _scrollCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // 1. Animated Dealer Hero Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _FadeSlideIn(
                delayMs: 0,
                child: _DealerHeroCard(
                  ambientCtrl: _ambientCtrl,
                  dealer: dealer,
                  fallbackName: user?.name ?? 'Partner',
                  showGstDetails: _showGstDetails,
                  onToggleGst: dealer == null
                      ? null
                      : () => setState(() => _showGstDetails = !_showGstDetails),
                  onBulkOrderTap: _scrollToCatalog,
                  onOrdersTap: () => widget.onNavigateTab(2),
                ),
              ),
            ),
          ),

          // 2. Animated 2x2 B2B KPI Grid
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _FadeSlideIn(
                delayMs: 90,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _DealerKpiCard(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Total Spend',
                            value: totalSpend,
                            prefix: '₹',
                            subtitle: '${orders.length} order${orders.length == 1 ? '' : 's'} placed',
                            accent: _dealerTeal,
                            onTap: () => widget.onNavigateTab(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DealerKpiCard(
                            icon: Icons.inventory_2_outlined,
                            label: 'Bulk Orders',
                            value: orders.length.toDouble(),
                            subtitle: activeOrders > 0
                                ? '$activeOrders in progress'
                                : 'No pending',
                            accent: const Color(0xFF0284C7),
                            onTap: () => widget.onNavigateTab(2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _DealerKpiCard(
                            icon: Icons.local_shipping_outlined,
                            label: 'Cart Units',
                            value: cartUnits.toDouble(),
                            subtitle: cartSubtotal > 0
                                ? '₹${cartSubtotal.toStringAsFixed(0)} value'
                                : 'Add stock',
                            accent: const Color(0xFF6366F1),
                            onTap: () => widget.onNavigateTab(1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DealerKpiCard(
                            icon: Icons.trending_up_rounded,
                            label: 'Avg. Margin',
                            value: isApprovedDealer ? avgMargin : 0,
                            suffix: '%',
                            subtitle: isApprovedDealer
                                ? 'Wholesale active'
                                : 'Unlocks on approval',
                            accent: _dealerAmber,
                            onTap: _scrollToCatalog,
                          ),
                        ),
                      ],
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
                delayMs: 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dealer Quick Actions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _QuickActionTile(
                          icon: Icons.add_box_rounded,
                          label: 'Bulk Stock',
                          color: _dealerTeal,
                          onTap: _scrollToCatalog,
                        ),
                        _QuickActionTile(
                          icon: Icons.receipt_long_rounded,
                          label: 'Orders',
                          color: const Color(0xFF0284C7),
                          onTap: () => widget.onNavigateTab(2),
                        ),
                        _QuickActionTile(
                          icon: Icons.build_rounded,
                          label: 'Service',
                          color: const Color(0xFF6366F1),
                          onTap: () => widget.onNavigateTab(3),
                        ),
                        _QuickActionTile(
                          icon: Icons.notifications_active_rounded,
                          label: 'Alerts',
                          color: _dealerAmber,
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

          // 4. Recent Bulk Order Tracker
          if (latestOrder != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: _FadeSlideIn(
                  delayMs: 190,
                  child: _RecentBulkOrderCard(
                    order: latestOrder,
                    ambientCtrl: _ambientCtrl,
                    onTap: () => widget.onNavigateTab(2),
                  ),
                ),
              ),
            ),

          // 5. Wholesale Catalog Search, Category & Sort Controls
          SliverToBoxAdapter(
            child: productsAsync.maybeWhen(
              data: (allProducts) {
                final categories = <String>{
                  'All',
                  ...allProducts.map((p) => p.categoryName),
                }.toList();

                return Padding(
                  key: _catalogKey,
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                  child: _FadeSlideIn(
                    delayMs: 240,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Wholesale Catalog',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.navy,
                              ),
                            ),
                            const Spacer(),
                            PopupMenuButton<_DealerSort>(
                              initialValue: _sort,
                              onSelected: (s) => setState(() => _sort = s),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: _DealerSort.featured,
                                  child: Text('Featured'),
                                ),
                                PopupMenuItem(
                                  value: _DealerSort.lowPrice,
                                  child: Text('Lowest Price'),
                                ),
                                PopupMenuItem(
                                  value: _DealerSort.bestMargin,
                                  child: Text('Highest Margin'),
                                ),
                              ],
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.sort_rounded,
                                      size: 14,
                                      color: _dealerTeal,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _sort == _DealerSort.lowPrice
                                          ? 'Low Price'
                                          : _sort == _DealerSort.bestMargin
                                              ? 'Best Margin'
                                              : 'Sort',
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
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (v) =>
                              setState(() => _searchQuery = v.trim()),
                          decoration: InputDecoration(
                            hintText: 'Search by model, SKU, or category...',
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
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          selected ? _dealerTeal : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: selected
                                            ? _dealerTeal
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    child: Text(
                                      cat,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? Colors.white
                                            : AppTheme.navy,
                                      ),
                                    ),
                                  ),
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
                  'Wholesale Catalog',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
              ),
            ),
          ),

          // 6. Wholesale Product Grid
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
            data: (allProducts) {
              var filtered = allProducts.where((p) {
                final catMatch = _selectedCategory == 'All' ||
                    p.categoryName == _selectedCategory;
                final q = _searchQuery.toLowerCase();
                final queryMatch = q.isEmpty ||
                    p.name.toLowerCase().contains(q) ||
                    p.categoryName.toLowerCase().contains(q) ||
                    p.sku.toLowerCase().contains(q);
                return catMatch && queryMatch;
              }).toList();

              if (_sort == _DealerSort.lowPrice) {
                filtered.sort((a, b) => a
                    .priceForRole(isApprovedDealer: isApprovedDealer)
                    .compareTo(
                        b.priceForRole(isApprovedDealer: isApprovedDealer)));
              } else if (_sort == _DealerSort.bestMargin) {
                filtered.sort((a, b) => _marginPct(b).compareTo(_marginPct(a)));
              }

              if (filtered.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          allProducts.isEmpty
                              ? 'No wholesale products available right now.'
                              : 'No products match your search.',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        if (allProducts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _searchQuery = '';
                                _selectedCategory = 'All';
                                _sort = _DealerSort.featured;
                              });
                            },
                            child: const Text('Reset Filters'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.61,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final p = filtered[index];
                      return _FadeSlideIn(
                        delayMs: math.min(index * 70, 420),
                        child: _DealerProductCard(
                          product: p,
                          isApprovedDealer: isApprovedDealer,
                          marginPct: _marginPct(p),
                          onTap: () =>
                              context.push('/product/${p.id}', extra: p),
                          onAddTap: () => _quickAddBulk(
                            p,
                            isApprovedDealer: isApprovedDealer,
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DealerHeroCard extends StatelessWidget {
  final AnimationController ambientCtrl;
  final DealerProfile? dealer;
  final String fallbackName;
  final bool showGstDetails;
  final VoidCallback? onToggleGst;
  final VoidCallback onBulkOrderTap;
  final VoidCallback onOrdersTap;

  const _DealerHeroCard({
    required this.ambientCtrl,
    required this.dealer,
    required this.fallbackName,
    required this.showGstDetails,
    required this.onToggleGst,
    required this.onBulkOrderTap,
    required this.onOrdersTap,
  });

  @override
  Widget build(BuildContext context) {
    final isApproved = dealer?.isApproved ?? false;
    final statusText = dealer == null
        ? 'DEALER PORTAL'
        : isApproved
            ? 'VERIFIED WHOLESALE'
            : 'ACCOUNT ${dealer!.status.toUpperCase()}';
    final statusColor = isApproved
        ? const Color(0xFF34D399)
        : dealer?.status == 'rejected' || dealer?.status == 'suspended'
            ? const Color(0xFFF87171)
            : _dealerAmber;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.navy, _dealerSlate, _dealerTeal],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: ambientCtrl,
            builder: (_, __) {
              final t = ambientCtrl.value;
              return Positioned(
                right: -30 + (t * 10),
                top: -32 - (t * 6),
                child: Container(
                  width: 160 + (t * 16),
                  height: 160 + (t * 16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: ambientCtrl,
            builder: (_, __) {
              final t = ambientCtrl.value;
              return Positioned(
                left: -30,
                bottom: -48 + (t * 10),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _dealerAmber.withValues(alpha: 0.09),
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
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _PulsingDot(
                                  controller: ambientCtrl,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  statusText,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            dealer?.businessName ?? fallbackName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isApproved
                                ? 'Wholesale pricing & bulk MOQ ordering are unlocked.'
                                : 'Your dealer account is being reviewed for wholesale rates.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedBuilder(
                      animation: ambientCtrl,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, -4 + (ambientCtrl.value * 8)),
                        child: child,
                      ),
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _dealerAmber,
                          boxShadow: [
                            BoxShadow(
                              color: _dealerAmber.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          isApproved
                              ? Icons.verified_rounded
                              : Icons.business_center_rounded,
                          color: AppTheme.navy,
                          size: 28,
                        ),
                      ),
                    ),
                  ],
                ),
                if (dealer != null && onToggleGst != null) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: onToggleGst,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.badge_outlined,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              showGstDetails
                                  ? 'GSTIN: ${dealer!.gstNumber}  •  Status: ${dealer!.status.toUpperCase()}'
                                  : 'Tap to view GSTIN & account details',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(
                            showGstDetails
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: onBulkOrderTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: _dealerAmber,
                        foregroundColor: AppTheme.navy,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.inventory_2_rounded, size: 17),
                      label: const Text(
                        'Bulk Order',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: onOrdersTap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.receipt_long_rounded, size: 16),
                      label: const Text('My Orders'),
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

class _DealerKpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final String prefix;
  final String suffix;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _DealerKpiCard({
    required this.icon,
    required this.label,
    required this.value,
    this.prefix = '',
    this.suffix = '',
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: Colors.grey[400],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value),
                duration: const Duration(milliseconds: 750),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text(
                  '$prefix${suffix == '%' ? v.toStringAsFixed(0) : v.round()}$suffix',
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
                style: TextStyle(fontSize: 10.5, color: Colors.grey[600]),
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

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final int badgeCount;
  final VoidCallback onTap;

  const _QuickActionTile({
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

class _RecentBulkOrderCard extends StatelessWidget {
  final OrderModel order;
  final AnimationController ambientCtrl;
  final VoidCallback onTap;

  const _RecentBulkOrderCard({
    required this.order,
    required this.ambientCtrl,
    required this.onTap,
  });

  double _progress(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 0.25;
      case 'confirmed':
      case 'processing':
        return 0.52;
      case 'shipped':
      case 'out_for_delivery':
        return 0.8;
      case 'delivered':
        return 1.0;
      default:
        return 0.2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCancelled = order.status.toLowerCase() == 'cancelled';
    final statusColor = isCancelled
        ? Colors.redAccent
        : order.status.toLowerCase() == 'delivered'
            ? const Color(0xFF10B981)
            : _dealerTeal;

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
                      'Recent Order • ${order.orderRef}',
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
                  tween: Tween(begin: 0, end: _progress(order.status)),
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
                    '${order.itemsCount} unit${order.itemsCount == 1 ? '' : 's'} • ₹${order.totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                  const Spacer(),
                  const Text(
                    'Details',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _dealerTeal,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: _dealerTeal,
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

class _DealerProductCard extends StatefulWidget {
  final ProductModel product;
  final bool isApprovedDealer;
  final double marginPct;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  const _DealerProductCard({
    required this.product,
    required this.isApprovedDealer,
    required this.marginPct,
    required this.onTap,
    required this.onAddTap,
  });

  @override
  State<_DealerProductCard> createState() => _DealerProductCardState();
}

class _DealerProductCardState extends State<_DealerProductCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final price = p.priceForRole(isApprovedDealer: widget.isApprovedDealer);
    final inStock = p.stock > 0;
    final lowStock = p.stock > 0 && p.stock <= 10;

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
                                color: _dealerTeal,
                              ),
                            )
                          : Container(
                              color: const Color(0xFFCCFBF1),
                              child: const Center(
                                child: Icon(
                                  Icons.water_drop_rounded,
                                  size: 42,
                                  color: _dealerTeal,
                                ),
                              ),
                            ),
                    ),
                    if (widget.isApprovedDealer && widget.marginPct >= 1)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _dealerAmber,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'SAVE ${widget.marginPct.round()}%',
                            style: const TextStyle(
                              color: AppTheme.navy,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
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
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          !inStock
                              ? 'Out of stock'
                              : lowStock
                                  ? '${p.stock} left'
                                  : '${p.stock} in stock',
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.categoryName,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (p.sku.isNotEmpty)
                          Text(
                            p.sku,
                            style: TextStyle(
                              fontSize: 9,
                              color: Colors.grey[500],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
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
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: widget.isApprovedDealer
                            ? const Color(0xFFCCFBF1)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.isApprovedDealer
                            ? 'MOQ: ${p.minBulkQty} units'
                            : 'Retail rate (pending approval)',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: widget.isApprovedDealer
                              ? _dealerTeal
                              : Colors.amber[900],
                        ),
                      ),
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
                                '₹${price.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: _dealerTeal,
                                ),
                              ),
                              if (widget.isApprovedDealer &&
                                  p.customerPrice > p.dealerPrice)
                                Text(
                                  'MRP ₹${p.customerPrice.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    color: Colors.grey,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 30,
                          child: FilledButton(
                            onPressed: inStock ? widget.onAddTap : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.navy,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            child: Text(
                              widget.isApprovedDealer ? '+ Bulk' : '+ Add',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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
