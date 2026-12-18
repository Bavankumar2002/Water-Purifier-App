import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int? _qty;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final dealer = ref.watch(currentDealerProvider).value;
    final isApprovedDealer = dealer?.isApproved ?? false;
    final minQty = isApprovedDealer ? widget.product.minBulkQty : 1;
    final currentQty = _qty ?? minQty;
    final unitPrice =
        widget.product.priceForRole(isApprovedDealer: isApprovedDealer);

    return Scaffold(
      appBar: AppBar(title: Text(widget.product.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: widget.product.images.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: widget.product.images.first,
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Container(
                    height: 220,
                    color: const Color(0xFFE0F2FE),
                    child: const Icon(Icons.water_drop,
                        size: 64, color: AppTheme.primarySky),
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.product.categoryName,
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            widget.product.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '₹${unitPrice.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primarySky,
                ),
              ),
              const SizedBox(width: 10),
              if (widget.product.mrp > unitPrice)
                Text(
                  'MRP ₹${widget.product.mrp.toStringAsFixed(0)}',
                  style: const TextStyle(
                    decoration: TextDecoration.lineThrough,
                    color: Colors.grey,
                  ),
                ),
            ],
          ),
          if (isApprovedDealer)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Wholesale Dealer Rate • Minimum Bulk Order: $minQty units',
                style: const TextStyle(
                    color: Colors.teal, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 16),
          Text(widget.product.description),
          if (widget.product.features.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Key Features',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.product.features
                  .map((f) => Chip(label: Text(f)))
                  .toList(),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              const Text('Quantity:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(
                onPressed: currentQty > minQty
                    ? () => setState(() => _qty = currentQty - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$currentQty',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: currentQty < widget.product.stock
                    ? () => setState(() => _qty = currentQty + 1)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: widget.product.stock <= 0 || user == null
                ? null
                : () async {
                    final existing =
                        List<CartItemModel>.from(ref.read(cartProvider).value ?? []);
                    final idx = existing
                        .indexWhere((i) => i.productId == widget.product.id);
                    final item = CartItemModel(
                      productId: widget.product.id,
                      productName: widget.product.name,
                      productImage: widget.product.images.isNotEmpty
                          ? widget.product.images.first
                          : '',
                      sku: widget.product.sku,
                      quantity: currentQty,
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
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Added to cart')),
                      );
                    }
                  },
            icon: const Icon(Icons.add_shopping_cart),
            label: Text(widget.product.stock <= 0
                ? 'Out of Stock'
                : 'Add to Cart • ₹${(unitPrice * currentQty).toStringAsFixed(0)}'),
          ),
        ),
      ),
    );
  }
}
