import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';

const Color _dealerTeal = Color(0xFF0F766E);
const Color _dealerSlate = Color(0xFF0F294A);
const Color _dealerAmber = Color(0xFFF59E0B);

class ProductDetailScreen extends ConsumerStatefulWidget {
  final ProductModel product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen>
    with SingleTickerProviderStateMixin {
  late final PageController _pageCtrl;
  late final AnimationController _pulseCtrl;
  int _activeImage = 0;
  int? _qty;
  int _detailTab = 0;
  bool _saving = false;
  bool _justAdded = false;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _openImageViewer(List<String> images, int initialIndex) {
    if (images.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullScreenGallery(
          images: images,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  Future<void> _copySku(String sku) async {
    await Clipboard.setData(ClipboardData(text: sku));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Copied SKU: $sku'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _addToBulkCart({
    required int qty,
    required double unitPrice,
    required bool isApprovedDealer,
  }) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null || widget.product.stock <= 0 || qty <= 0 || _saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      final existing =
          List<CartItemModel>.from(ref.read(cartProvider).value ?? []);
      final idx = existing.indexWhere((i) => i.productId == widget.product.id);
      final item = CartItemModel(
        productId: widget.product.id,
        productName: widget.product.name,
        productImage:
            widget.product.images.isNotEmpty ? widget.product.images.first : '',
        sku: widget.product.sku,
        quantity: qty,
        unitPrice: unitPrice,
      );
      if (idx >= 0) {
        existing[idx] = item;
      } else {
        existing.add(item);
      }
      await ref
          .read(firestoreServiceProvider)
          .saveCart(user.uid, user.role, existing);

      if (!mounted) return;
      setState(() => _justAdded = true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              idx >= 0
                  ? 'Updated "${widget.product.name}" to $qty units in bulk cart'
                  : 'Added $qty × "${widget.product.name}" to bulk cart',
            ),
            action: SnackBarAction(
              label: 'Checkout',
              onPressed: () => context.push('/checkout'),
            ),
          ),
        );
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (mounted) setState(() => _justAdded = false);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final user = ref.watch(currentUserProvider).value;
    final dealer = ref.watch(currentDealerProvider).value;
    final isApprovedDealer = dealer?.isApproved ?? false;
    final cartItems = ref.watch(cartProvider).value ?? [];
    final existingCartItem =
        cartItems.where((i) => i.productId == p.id).firstOrNull;

    final inStock = p.stock > 0;
    final lowStock = p.stock > 0 && p.stock <= 10;
    final minQty = isApprovedDealer
        ? math.min(p.minBulkQty, math.max(p.stock, 1))
        : (inStock ? 1 : 0);
    final currentQty = !inStock
        ? 0
        : (_qty ?? minQty).clamp(minQty, p.stock);

    final unitPrice = p.priceForRole(isApprovedDealer: isApprovedDealer);
    final refRetailPrice = p.mrp > p.customerPrice ? p.mrp : p.customerPrice;
    final unitProfit =
        isApprovedDealer && refRetailPrice > unitPrice ? refRetailPrice - unitPrice : 0.0;
    final marginPct = isApprovedDealer && refRetailPrice > 0 && unitProfit > 0
        ? (unitProfit / refRetailPrice) * 100
        : 0.0;

    final subtotal = unitPrice * currentQty;
    final gst = (subtotal * 0.18).roundToDouble();
    final estTotal = subtotal + gst;
    final totalResaleValue = refRetailPrice * currentQty;
    final totalProfit = unitProfit * currentQty;

    final presetQtys = isApprovedDealer
        ? <int>{
            if (minQty > 0) minQty,
            10,
            25,
            50,
          }.where((q) => q >= minQty && q <= p.stock).toList()
        : <int>[1, 2, 5].where((q) => q <= p.stock).toList();
    presetQtys.sort();

    return Scaffold(
      backgroundColor: AppTheme.lightSkyBg,
      body: CustomScrollView(
        slivers: [
          // Collapsible Hero Image Header
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            stretch: true,
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.navy,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.92),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  color: AppTheme.navy,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            actions: [
              if (p.sku.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.92),
                    child: IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      color: AppTheme.navy,
                      tooltip: 'Copy SKU',
                      onPressed: () => _copySku(p.sku),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (p.images.isNotEmpty)
                    PageView.builder(
                      controller: _pageCtrl,
                      itemCount: p.images.length,
                      onPageChanged: (i) => setState(() => _activeImage = i),
                      itemBuilder: (context, idx) {
                        final imageWidget = CachedNetworkImage(
                          imageUrl: p.images[idx],
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: const Color(0xFFCCFBF1),
                          ),
                          errorWidget: (_, __, ___) => const Icon(
                            Icons.water_drop_rounded,
                            size: 64,
                            color: _dealerTeal,
                          ),
                        );
                        return GestureDetector(
                          onTap: () => _openImageViewer(p.images, idx),
                          child: idx == 0
                              ? Hero(
                                  tag: 'product-image-${p.id}',
                                  child: imageWidget,
                                )
                              : imageWidget,
                        );
                      },
                    )
                  else
                    Hero(
                      tag: 'product-image-${p.id}',
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.water_drop_rounded,
                            size: 84,
                            color: _dealerTeal,
                          ),
                        ),
                      ),
                    ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.16),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.30),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (isApprovedDealer && marginPct >= 1)
                    Positioned(
                      left: 16,
                      bottom: 20,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _dealerAmber,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Text(
                          'MARGIN ${marginPct.round()}%',
                          style: const TextStyle(
                            color: AppTheme.navy,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  if (p.images.isNotEmpty)
                    Positioned(
                      right: 16,
                      bottom: 20,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.58),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in_rounded,
                                size: 13, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Tap to zoom',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (p.images.length > 1)
                    Positioned(
                      bottom: 22,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(p.images.length, (i) {
                          final active = i == _activeImage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 6,
                            width: active ? 20 : 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? _dealerAmber
                                  : Colors.white.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Main Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Metadata Chips
                  _RevealSlide(
                    delayMs: 0,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCCFBF1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            p.categoryName,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _dealerTeal,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: !inStock
                                ? const Color(0xFFFEE2E2)
                                : lowStock
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _PulsingStatusDot(
                                ctrl: _pulseCtrl,
                                color: !inStock
                                    ? Colors.redAccent
                                    : lowStock
                                        ? const Color(0xFFD97706)
                                        : const Color(0xFF10B981),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                !inStock
                                    ? 'Out of stock'
                                    : lowStock
                                        ? 'Low stock (${p.stock})'
                                        : '${p.stock} units available',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: !inStock
                                      ? Colors.red[700]
                                      : lowStock
                                          ? Colors.amber[900]
                                          : Colors.green[800],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (p.sku.isNotEmpty)
                          InkWell(
                            onTap: () => _copySku(p.sku),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border:
                                    Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Text(
                                'SKU: ${p.sku}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2. Wholesale Pricing & Title Card
                  _RevealSlide(
                    delayMs: 70,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isApprovedDealer
                                    ? const Color(0xFFECFDF5)
                                    : const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isApprovedDealer
                                      ? const Color(0xFFA7F3D0)
                                      : const Color(0xFFFDE68A),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isApprovedDealer
                                        ? Icons.verified_rounded
                                        : Icons.hourglass_top_rounded,
                                    size: 13,
                                    color: isApprovedDealer
                                        ? _dealerTeal
                                        : Colors.amber[800],
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isApprovedDealer
                                        ? 'WHOLESALE RATE • MOQ ${p.minBulkQty} UNITS'
                                        : 'RETAIL RATE • PENDING DEALER APPROVAL',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isApprovedDealer
                                          ? _dealerTeal
                                          : Colors.amber[900],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '₹${unitPrice.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: _dealerTeal,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 5),
                                  child: Text(
                                    '/ unit',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                if (refRetailPrice > unitPrice)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 5),
                                    child: Text(
                                      'MRP ₹${refRetailPrice.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        decoration: TextDecoration.lineThrough,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Live Dealer Profit Calculator Banner
                  if (isApprovedDealer && unitProfit > 0) ...[
                    const SizedBox(height: 12),
                    _RevealSlide(
                      delayMs: 110,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.navy, _dealerSlate, _dealerTeal],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.navy.withValues(alpha: 0.22),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: _dealerAmber,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: const Icon(
                                    Icons.trending_up_rounded,
                                    size: 16,
                                    color: AppTheme.navy,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Live Wholesale Profit Estimator',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _ProfitMetric(
                                    label: 'Profit / Unit',
                                    value: '₹${unitProfit.toStringAsFixed(0)}',
                                    color: Colors.white,
                                  ),
                                ),
                                Expanded(
                                  child: _ProfitMetric(
                                    label: 'Margin',
                                    value: '${marginPct.toStringAsFixed(1)}%',
                                    color: _dealerAmber,
                                  ),
                                ),
                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    child: _ProfitMetric(
                                      key: ValueKey(totalProfit.round()),
                                      label: 'Est. Profit ($currentQty)',
                                      value:
                                          '₹${totalProfit.toStringAsFixed(0)}',
                                      color: const Color(0xFF6EE7B7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Existing cart alert
                  if (existingCartItem != null) ...[
                    const SizedBox(height: 10),
                    _RevealSlide(
                      delayMs: 130,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF5EEAD4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.shopping_cart_checkout_rounded,
                              size: 18,
                              color: _dealerTeal,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'In bulk cart: ${existingCartItem.quantity} unit${existingCartItem.quantity == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.navy,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.push('/checkout'),
                              style: TextButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: Size.zero,
                              ),
                              child: const Text('Checkout'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // 4. Interactive Section Tabs
                  _RevealSlide(
                    delayMs: 150,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          _SegmentTab(
                            label: 'Overview',
                            selected: _detailTab == 0,
                            accent: _dealerTeal,
                            onTap: () => setState(() => _detailTab = 0),
                          ),
                          _SegmentTab(
                            label: 'Bulk Quote',
                            selected: _detailTab == 1,
                            accent: _dealerTeal,
                            onTap: () => setState(() => _detailTab = 1),
                          ),
                          _SegmentTab(
                            label: 'Logistics',
                            selected: _detailTab == 2,
                            accent: _dealerTeal,
                            onTap: () => setState(() => _detailTab = 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _detailTab == 0
                        ? _buildOverviewCard(p)
                        : _detailTab == 1
                            ? _buildQuoteCard(
                                p,
                                currentQty,
                                unitPrice,
                                subtotal,
                                gst,
                                estTotal,
                                totalResaleValue,
                                totalProfit,
                                isApprovedDealer,
                              )
                            : _buildLogisticsCard(p),
                  ),

                  const SizedBox(height: 14),

                  // 5. Interactive Bulk Quantity Selector
                  _RevealSlide(
                    delayMs: 210,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Bulk Order Quantity',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: AppTheme.navy,
                                        ),
                                      ),
                                      Text(
                                        isApprovedDealer
                                            ? 'Min MOQ: $minQty • Max available: ${p.stock}'
                                            : 'Standard ordering until dealer approved',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.lightSkyBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        onPressed: inStock &&
                                                currentQty > minQty
                                            ? () => setState(
                                                () => _qty = currentQty - 1)
                                            : null,
                                        icon: const Icon(Icons.remove_rounded),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      SizedBox(
                                        width: 38,
                                        child: AnimatedSwitcher(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          transitionBuilder: (child, anim) =>
                                              ScaleTransition(
                                            scale: anim,
                                            child: child,
                                          ),
                                          child: Text(
                                            '$currentQty',
                                            key: ValueKey(currentQty),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.navy,
                                            ),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: inStock &&
                                                currentQty < p.stock
                                            ? () => setState(
                                                () => _qty = currentQty + 1)
                                            : null,
                                        icon: const Icon(Icons.add_rounded),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (presetQtys.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: presetQtys.map((q) {
                                  final sel = currentQty == q;
                                  final label =
                                      isApprovedDealer && q == minQty
                                          ? 'MOQ ($q)'
                                          : '$q units';
                                  return ChoiceChip(
                                    label: Text(label),
                                    selected: sel,
                                    selectedColor: const Color(0xFFCCFBF1),
                                    onSelected: (_) =>
                                        setState(() => _qty = q),
                                  );
                                }).toList(),
                              ),
                            ],
                            const Divider(height: 22),
                            _SummaryRow(
                              label:
                                  'Subtotal ($currentQty × ₹${unitPrice.toStringAsFixed(0)})',
                              value: '₹${subtotal.toStringAsFixed(0)}',
                            ),
                            const SizedBox(height: 6),
                            _SummaryRow(
                              label: 'GST (18% est.)',
                              value: '₹${gst.toStringAsFixed(0)}',
                            ),
                            if (totalProfit > 0) ...[
                              const SizedBox(height: 6),
                              _SummaryRow(
                                label: 'Projected Margin Profit',
                                value: '+ ₹${totalProfit.toStringAsFixed(0)}',
                                valueColor: const Color(0xFF059669),
                              ),
                            ],
                            const Divider(height: 18),
                            _SummaryRow(
                              label: 'Estimated Total',
                              value: '₹${estTotal.toStringAsFixed(0)}',
                              isBold: true,
                              valueColor: _dealerTeal,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total (incl. GST)',
                    style: TextStyle(fontSize: 10.5, color: Colors.grey[600]),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      '₹${estTotal.toStringAsFixed(0)}',
                      key: ValueKey(estTotal.round()),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton.icon(
                  onPressed: (!inStock || user == null || _saving)
                      ? null
                      : () => _addToBulkCart(
                            qty: currentQty,
                            unitPrice: unitPrice,
                            isApprovedDealer: isApprovedDealer,
                          ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _justAdded
                        ? const Color(0xFF10B981)
                        : AppTheme.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _saving
                        ? const SizedBox(
                            key: ValueKey('loading'),
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _justAdded
                                ? Icons.check_circle_rounded
                                : Icons.inventory_2_rounded,
                            key: ValueKey(_justAdded),
                            color: _justAdded ? Colors.white : _dealerAmber,
                          ),
                  ),
                  label: Text(
                    !inStock
                        ? 'Out of Stock'
                        : _justAdded
                            ? 'Added to Bulk Cart!'
                            : existingCartItem != null
                                ? 'Update Bulk Cart'
                                : 'Add to Bulk Cart',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCard(ProductModel p) {
    return Card(
      key: const ValueKey('dealer_overview'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Product Overview',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              p.description.isNotEmpty
                  ? p.description
                  : 'Commercial-grade AquaPure water purifier suitable for retail resale and bulk distribution.',
              style: TextStyle(
                fontSize: 13.5,
                color: Colors.grey[800],
                height: 1.45,
              ),
            ),
            if (p.features.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Selling Highlights',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: p.features
                    .map(
                      (f) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDFA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF99F6E4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: _dealerTeal,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              f,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteCard(
    ProductModel p,
    int qty,
    double unitPrice,
    double subtotal,
    double gst,
    double estTotal,
    double totalResale,
    double totalProfit,
    bool isApprovedDealer,
  ) {
    return Card(
      key: const ValueKey('dealer_quote'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pro-Forma Bulk Quote',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 10),
            _SpecRow('SKU / Model', p.sku.isNotEmpty ? p.sku : 'Standard'),
            _SpecRow('Order Quantity', '$qty units'),
            _SpecRow(
              isApprovedDealer ? 'Dealer Unit Rate' : 'Retail Unit Rate',
              '₹${unitPrice.toStringAsFixed(0)}',
            ),
            _SpecRow('Taxable Subtotal', '₹${subtotal.toStringAsFixed(0)}'),
            _SpecRow('GST (18%)', '₹${gst.toStringAsFixed(0)}'),
            _SpecRow('Est. Payable Total', '₹${estTotal.toStringAsFixed(0)}'),
            if (isApprovedDealer && totalProfit > 0) ...[
              _SpecRow('Est. Resale Value', '₹${totalResale.toStringAsFixed(0)}'),
              _SpecRow(
                'Projected Dealer Profit',
                '₹${totalProfit.toStringAsFixed(0)}',
                isLast: true,
                valueColor: const Color(0xFF059669),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLogisticsCard(ProductModel p) {
    final stockFill = (p.stock / 50).clamp(0.0, 1.0);
    return Card(
      key: const ValueKey('dealer_logistics'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stock & B2B Dispatch',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Warehouse Stock Level',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
                const Spacer(),
                Text(
                  '${p.stock} units',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _dealerTeal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: stockFill),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => LinearProgressIndicator(
                  value: v,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(_dealerTeal),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _LogisticsTile(
              icon: Icons.inventory_outlined,
              title: 'Minimum Bulk Order (MOQ)',
              subtitle:
                  'Minimum ${p.minBulkQty} units per SKU for approved wholesale dealer pricing.',
            ),
            const SizedBox(height: 10),
            const _LogisticsTile(
              icon: Icons.receipt_outlined,
              title: 'GST Billing & Order Ref',
              subtitle:
                  'Every bulk order syncs instantly with the AquaPure Admin panel using a shared WP- order reference.',
            ),
            const SizedBox(height: 10),
            const _LogisticsTile(
              icon: Icons.local_shipping_outlined,
              title: 'Priority Dispatch & Support',
              subtitle:
                  'Track fulfillment status live in the Orders tab and receive real-time push alerts.',
            ),
          ],
        ),
      ),
    );
  }
}

class _FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullScreenGallery({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late final PageController _ctrl;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _ctrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / ${widget.images.length}'),
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: widget.images[i],
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfitMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ProfitMetric({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 14 : 12.5,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: isBold ? AppTheme.navy : Colors.grey[700],
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 13,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: valueColor ?? AppTheme.navy,
          ),
        ),
      ],
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;
  final Color? valueColor;

  const _SpecRow(
    this.label,
    this.value, {
    this.isLast = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: Colors.grey[600])),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _LogisticsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _LogisticsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFCCFBF1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _dealerTeal),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PulsingStatusDot extends StatelessWidget {
  final AnimationController ctrl;
  final Color color;

  const _PulsingStatusDot({required this.ctrl, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, __) => Transform.scale(
        scale: 0.85 + (ctrl.value * 0.35),
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _RevealSlide extends StatelessWidget {
  final int delayMs;
  final Widget child;

  const _RevealSlide({required this.delayMs, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 360 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - v)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
