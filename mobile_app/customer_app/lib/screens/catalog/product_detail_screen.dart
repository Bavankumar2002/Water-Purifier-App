import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';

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
  int _qty = 1;
  int _detailTab = 0;
  bool _wishlisted = false;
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
    if (widget.product.stock <= 0) {
      _qty = 0;
    }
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

  Future<void> _addToCart() async {
    final user = ref.read(currentUserProvider).value;
    if (user == null || widget.product.stock <= 0 || _qty <= 0 || _saving) {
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
        quantity: _qty,
        unitPrice: widget.product.customerPrice,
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
                  ? 'Updated "${widget.product.name}" to $_qty in cart'
                  : 'Added $_qty × "${widget.product.name}" to cart',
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
    final cartItems = ref.watch(cartProvider).value ?? [];
    final existingCartItem =
        cartItems.where((i) => i.productId == p.id).firstOrNull;

    final unitPrice = p.customerPrice;
    final inStock = p.stock > 0;
    final lowStock = p.stock > 0 && p.stock <= 5;
    final savingsPerUnit = p.mrp > unitPrice ? p.mrp - unitPrice : 0.0;
    final discountPct =
        p.mrp > unitPrice && p.mrp > 0 ? ((savingsPerUnit / p.mrp) * 100).round() : 0;

    final subtotal = unitPrice * math.max(_qty, 0);
    final gst = (subtotal * 0.18).roundToDouble();
    final estTotal = subtotal + gst;
    final totalSavings = savingsPerUnit * math.max(_qty, 0);

    final quickQtys = [1, 2, 3].where((q) => q <= p.stock).toList();

    return Scaffold(
      backgroundColor: AppTheme.lightSkyBg,
      body: CustomScrollView(
        slivers: [
          // Animated Collapsible Hero Image Header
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
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.92),
                  child: IconButton(
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        _wishlisted
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey(_wishlisted),
                        size: 20,
                        color: _wishlisted ? Colors.redAccent : AppTheme.navy,
                      ),
                    ),
                    onPressed: () {
                      setState(() => _wishlisted = !_wishlisted);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 1),
                            content: Text(
                              _wishlisted
                                  ? 'Saved to favorites'
                                  : 'Removed from favorites',
                            ),
                          ),
                        );
                    },
                  ),
                ),
              ),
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
                            color: const Color(0xFFE0F2FE),
                          ),
                          errorWidget: (_, __, ___) => const Icon(
                            Icons.water_drop_rounded,
                            size: 64,
                            color: AppTheme.primarySky,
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
                            colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.water_drop_rounded,
                            size: 84,
                            color: AppTheme.primarySky,
                          ),
                        ),
                      ),
                    ),
                  // Bottom subtle fade
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (discountPct > 0)
                    Positioned(
                      left: 16,
                      bottom: 20,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Text(
                          '$discountPct% OFF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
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
                          color: Colors.black.withValues(alpha: 0.55),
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
                                  ? Colors.white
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

          // Main Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Category, Stock Dot & SKU
                  _RevealSlide(
                    delayMs: 0,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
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
                            p.categoryName,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primarySky,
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
                                        ? 'Only ${p.stock} left'
                                        : 'In stock (${p.stock})',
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

                  // 2. Product Title & Price Card
                  _RevealSlide(
                    delayMs: 70,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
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
                                    color: AppTheme.primarySky,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                if (p.mrp > unitPrice)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      'MRP ₹${p.mrp.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        decoration: TextDecoration.lineThrough,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (savingsPerUnit > 0) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFA7F3D0),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.local_offer_rounded,
                                      size: 14,
                                      color: Color(0xFF059669),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'You save ₹${savingsPerUnit.toStringAsFixed(0)} per unit ($discountPct% OFF)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF065F46),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Existing cart alert
                  if (existingCartItem != null) ...[
                    const SizedBox(height: 10),
                    _RevealSlide(
                      delayMs: 100,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF7DD3FC)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.shopping_cart_checkout_rounded,
                              size: 18,
                              color: AppTheme.primarySky,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Already in your cart: ${existingCartItem.quantity} unit${existingCartItem.quantity == 1 ? '' : 's'}',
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

                  // 3. Interactive Section Tabs
                  _RevealSlide(
                    delayMs: 130,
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
                            accent: AppTheme.primarySky,
                            onTap: () => setState(() => _detailTab = 0),
                          ),
                          _SegmentTab(
                            label: 'Specs',
                            selected: _detailTab == 1,
                            accent: AppTheme.primarySky,
                            onTap: () => setState(() => _detailTab = 1),
                          ),
                          _SegmentTab(
                            label: 'Care & Install',
                            selected: _detailTab == 2,
                            accent: AppTheme.primarySky,
                            onTap: () => setState(() => _detailTab = 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Animated tab content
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
                            ? _buildSpecsCard(p, subtotal, gst, estTotal)
                            : _buildCareCard(),
                  ),

                  const SizedBox(height: 14),

                  // 4. Interactive Quantity & Price Summary Card
                  _RevealSlide(
                    delayMs: 190,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Select Quantity',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: AppTheme.navy,
                                        ),
                                      ),
                                      Text(
                                        'Free doorstep delivery included',
                                        style: TextStyle(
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
                                        onPressed: inStock && _qty > 1
                                            ? () => setState(() => _qty--)
                                            : null,
                                        icon: const Icon(Icons.remove_rounded),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      SizedBox(
                                        width: 34,
                                        child: AnimatedSwitcher(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          transitionBuilder: (child, anim) =>
                                              ScaleTransition(
                                            scale: anim,
                                            child: child,
                                          ),
                                          child: Text(
                                            '$_qty',
                                            key: ValueKey(_qty),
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
                                        onPressed: inStock && _qty < p.stock
                                            ? () => setState(() => _qty++)
                                            : null,
                                        icon: const Icon(Icons.add_rounded),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (quickQtys.length > 1) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children: quickQtys.map((q) {
                                  final sel = _qty == q;
                                  return ChoiceChip(
                                    label: Text('$q unit${q == 1 ? '' : 's'}'),
                                    selected: sel,
                                    selectedColor: const Color(0xFFE0F2FE),
                                    onSelected: (_) => setState(() => _qty = q),
                                  );
                                }).toList(),
                              ),
                            ],
                            const Divider(height: 22),
                            _SummaryRow(
                              label: 'Subtotal ($_qty × ₹${unitPrice.toStringAsFixed(0)})',
                              value: '₹${subtotal.toStringAsFixed(0)}',
                            ),
                            const SizedBox(height: 6),
                            _SummaryRow(
                              label: 'GST (18% est.)',
                              value: '₹${gst.toStringAsFixed(0)}',
                            ),
                            const SizedBox(height: 6),
                            const _SummaryRow(
                              label: 'Delivery',
                              value: 'FREE',
                              valueColor: Color(0xFF059669),
                            ),
                            if (totalSavings > 0) ...[
                              const SizedBox(height: 6),
                              _SummaryRow(
                                label: 'Total Savings',
                                value: '- ₹${totalSavings.toStringAsFixed(0)}',
                                valueColor: const Color(0xFF059669),
                              ),
                            ],
                            const Divider(height: 18),
                            _SummaryRow(
                              label: 'Estimated Total',
                              value: '₹${estTotal.toStringAsFixed(0)}',
                              isBold: true,
                              valueColor: AppTheme.primarySky,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 5. Trust Guarantees
                  _RevealSlide(
                    delayMs: 240,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Row(
                        children: [
                          _GuaranteeBadge(
                            icon: Icons.verified_user_outlined,
                            text: 'Genuine\nProduct',
                          ),
                          _GuaranteeBadge(
                            icon: Icons.engineering_outlined,
                            text: 'Expert\nInstall',
                          ),
                          _GuaranteeBadge(
                            icon: Icons.lock_outline_rounded,
                            text: 'Secure\nPayment',
                          ),
                        ],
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
                      : _addToCart,
                  style: FilledButton.styleFrom(
                    backgroundColor: _justAdded
                        ? const Color(0xFF10B981)
                        : AppTheme.primarySky,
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
                                : Icons.add_shopping_cart_rounded,
                            key: ValueKey(_justAdded),
                          ),
                  ),
                  label: Text(
                    !inStock
                        ? 'Out of Stock'
                        : _justAdded
                            ? 'Added to Cart!'
                            : existingCartItem != null
                                ? 'Update Cart'
                                : 'Add to Cart',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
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
      key: const ValueKey('cust_overview'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'About this Purifier',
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
                  : 'Designed to deliver clean, safe, and great-tasting drinking water for your home.',
              style: TextStyle(
                fontSize: 13.5,
                color: Colors.grey[800],
                height: 1.45,
              ),
            ),
            if (p.features.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Key Highlights',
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
                          color: const Color(0xFFF0F9FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFBAE6FD)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: AppTheme.primarySky,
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

  Widget _buildSpecsCard(
    ProductModel p,
    double subtotal,
    double gst,
    double estTotal,
  ) {
    return Card(
      key: const ValueKey('cust_specs'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Product Details',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 10),
            _SpecRow('Category', p.categoryName),
            _SpecRow('SKU / Model', p.sku.isNotEmpty ? p.sku : 'Standard'),
            _SpecRow('Availability', '${p.stock} units'),
            _SpecRow('Retail Price', '₹${p.customerPrice.toStringAsFixed(0)}'),
            if (p.mrp > p.customerPrice)
              _SpecRow('MRP', '₹${p.mrp.toStringAsFixed(0)}'),
            _SpecRow('Est. GST (18%)', '₹${gst.toStringAsFixed(0)}'),
            _SpecRow(
              'Est. Total ($_qty unit${_qty == 1 ? '' : 's'})',
              '₹${estTotal.toStringAsFixed(0)}',
              isLast: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCareCard() {
    return Card(
      key: const ValueKey('cust_care'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Installation & Care',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.navy,
              ),
            ),
            SizedBox(height: 12),
            _CareTile(
              icon: Icons.engineering_outlined,
              title: 'Doorstep Installation',
              subtitle:
                  'Book a certified AquaPure technician directly from the Service tab.',
            ),
            SizedBox(height: 10),
            _CareTile(
              icon: Icons.autorenew_rounded,
              title: 'Periodic Maintenance',
              subtitle:
                  'Schedule filter replacement & TDS checks to maintain peak water purity.',
            ),
            SizedBox(height: 10),
            _CareTile(
              icon: Icons.verified_user_outlined,
              title: 'Warranty Protection',
              subtitle:
                  'Track your orders and service history in real time inside AquaPure.',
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

  const _SpecRow(this.label, this.value, {this.isLast = false});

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
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _CareTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _CareTile({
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
            color: const Color(0xFFE0F2FE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppTheme.primarySky),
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

class _GuaranteeBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _GuaranteeBadge({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 22, color: AppTheme.primarySky),
          const SizedBox(height: 5),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.navy,
              height: 1.2,
            ),
          ),
        ],
      ),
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
