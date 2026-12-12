
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key});

  @override
  State<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState
    extends State<ProductDetailsScreen> {
  Map<String, dynamic>? product;
  bool initialized = false;
  bool favorite = false;
  bool loadingFavorite = true;
  bool saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (initialized) return;
    initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      product = args;
      loadFavorite();
    } else {
      loadingFavorite = false;
    }
  }

  Future<void> loadFavorite() async {
    try {
      final result = await ProductRepository.instance
          .isFavorite(product!['id'].toString());

      if (mounted) {
        setState(() {
          favorite = result;
          loadingFavorite = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loadingFavorite = false);
        ProductUi.error(context, e);
      }
    }
  }

  Future<void> toggleFavorite() async {
    if (product == null || saving) return;

    setState(() => saving = true);

    try {
      final next = !favorite;

      await ProductRepository.instance.setFavorite(
        product!['id'].toString(),
        next,
      );

      if (mounted) {
        setState(() => favorite = next);
      }
    } catch (e) {
      if (mounted) ProductUi.error(context, e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = product;

    if (item == null) {
      return ProductPage(
        title: 'Product Details',
        children: [
          ProductUi.heading(
            'Product details',
            'Choose a product from the library.',
          ),
          ProductUi.empty('No product selected.'),
          ProductUi.action(
            'Browse Products',
                () => ProductUi.go(context, 34),
          ),
        ],
      );
    }

    final types =
        (item['suitable_skin_types'] as List?)
            ?.map((value) => value.toString())
            .toList() ??
            [];

    return ProductPage(
      title: 'Product Details',
      actions: [
        IconButton(
          tooltip: 'Favorite',
          onPressed:
          loadingFavorite || saving ? null : toggleFavorite,
          icon: Icon(
            favorite ? Icons.favorite : Icons.favorite_border,
            color: favorite
                ? const Color(0xFFB76C73)
                : ProductUi.forest,
          ),
        ),
      ],
      children: [
        ProductUi.heading(
          ProductUi.text(item['name']),
          ProductUi.text(item['brand']),
        ),
        Center(
          child: ProductUi.productImage(
            item,
            width: double.infinity,
            height: 270,
          ),
        ),
        const SizedBox(height: 23),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ProductUi.paper,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'About this product',
                style: TextStyle(
                  color: ProductUi.forest,
                  fontWeight: FontWeight.w600,
                  fontSize: 21,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                ProductUi.text(item['description']).isEmpty
                    ? 'No description has been added yet.'
                    : ProductUi.text(item['description']),
                style: const TextStyle(
                  color: ProductUi.muted,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Listed skin types',
                style: TextStyle(
                  color: ProductUi.forest,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              if (types.isEmpty)
                const Text('Suitability not specified.')
              else
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: types
                      .map(
                        (type) => Chip(
                      label: Text(type),
                    ),
                  )
                      .toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ProductUi.action(
          'View Ingredients',
              () => ProductUi.go(
            context,
            38,
            arguments: item,
          ),
          icon: Icons.science_outlined,
        ),
        const SizedBox(height: 11),
        ProductUi.action(
          favorite ? 'Remove from Favorites' : 'Save to Favorites',
          toggleFavorite,
          icon: favorite
              ? Icons.favorite
              : Icons.favorite_border,
        ),
        const SizedBox(height: 15),
        const Text(
          'Product information is educational and '
              'does not guarantee compatibility with your skin.',
          style: TextStyle(
            color: ProductUi.muted,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
