
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key});

  @override
  State<ProductSearchScreen> createState() =>
      _ProductSearchScreenState();
}

class _ProductSearchScreenState
    extends State<ProductSearchScreen> {
  final search = TextEditingController();

  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = ProductRepository.instance.products();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Search Products',
      children: [
        ProductUi.heading(
          'Find your\nperfect match.',
          'Search skincare products by name, brand, '
              'or description.',
        ),
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search products or brands...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                search.clear();
                setState(() {});
              },
            ),
            filled: true,
            fillColor: ProductUi.paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 22),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProductUi.empty(
                'Search unavailable: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final query = search.text.trim().toLowerCase();

            final results = snapshot.data!.where((product) {
              final text = [
                product['name'],
                product['brand'],
                product['description'],
              ].join(' ').toLowerCase();

              return text.contains(query);
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${results.length} products found',
                  style: const TextStyle(
                    color: ProductUi.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 15),
                if (results.isEmpty)
                  ProductUi.empty('No matching products found.')
                else
                  ...results.map(
                        (product) =>
                        ProductUi.productCard(context, product),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
