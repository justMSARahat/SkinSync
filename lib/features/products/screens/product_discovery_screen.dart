
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class ProductDiscoveryScreen extends StatefulWidget {
  const ProductDiscoveryScreen({super.key});

  @override
  State<ProductDiscoveryScreen> createState() =>
      _ProductDiscoveryScreenState();
}

class _ProductDiscoveryScreenState
    extends State<ProductDiscoveryScreen> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    future = ProductRepository.instance.products();
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Discover Products',
      actions: [
        IconButton(
          icon: const Icon(Icons.favorite_border),
          onPressed: () => ProductUi.go(context, 42),
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(refresh),
        ),
      ],
      children: [
        ProductUi.heading(
          'Discover your\nskin essentials.',
          'Explore skincare products and find '
              'options worth learning more about.',
        ),
        ProductUi.action(
          'Search Products',
              () => ProductUi.go(context, 35),
          icon: Icons.search,
        ),
        const SizedBox(height: 11),
        ProductUi.action(
          'Browse Categories',
              () => ProductUi.go(context, 36),
          icon: Icons.grid_view_outlined,
        ),
        const SizedBox(height: 11),
        ProductUi.action(
          'Explore by Skin Type',
              () => ProductUi.go(context, 41),
          icon: Icons.spa_outlined,
        ),
        const SizedBox(height: 26),
        const Text(
          'Product Library',
          style: TextStyle(
            color: ProductUi.forest,
            fontSize: 24,
          ),
        ),
        const SizedBox(height: 15),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProductUi.empty(
                'Unable to load products: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final products = snapshot.data!;

            if (products.isEmpty) {
              return ProductUi.empty(
                'No published products are available yet.',
              );
            }

            return Column(
              children: products
                  .map(
                    (product) =>
                    ProductUi.productCard(context, product),
              )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}
