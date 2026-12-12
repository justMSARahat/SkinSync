
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class ProductCategoriesScreen extends StatefulWidget {
  const ProductCategoriesScreen({super.key});

  @override
  State<ProductCategoriesScreen> createState() =>
      _ProductCategoriesScreenState();
}

class _ProductCategoriesScreenState
    extends State<ProductCategoriesScreen> {
  late Future<List<List<Map<String, dynamic>>>> future;
  String? selectedCategory;

  @override
  void initState() {
    super.initState();

    future = Future.wait([
      ProductRepository.instance.categories(),
      ProductRepository.instance.products(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Product Categories',
      children: [
        ProductUi.heading(
          'Explore by\ncategory.',
          'Find products according to their place '
              'in your skincare routine.',
        ),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProductUi.empty(
                'Could not load categories: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final categories = snapshot.data![0];
            final products = snapshot.data![1];

            if (categories.isEmpty) {
              return ProductUi.empty(
                'No categories are available yet.',
              );
            }

            final matching = selectedCategory == null
                ? products
                : products
                .where(
                  (product) =>
              product['category_id'] ==
                  selectedCategory,
            )
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 9,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: selectedCategory == null,
                      onSelected: (_) {
                        setState(() => selectedCategory = null);
                      },
                    ),
                    ...categories.map((category) {
                      final id = category['id'].toString();

                      return ChoiceChip(
                        label: Text(
                          category['name'].toString(),
                        ),
                        selected: selectedCategory == id,
                        onSelected: (_) {
                          setState(() => selectedCategory = id);
                        },
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 25),
                Text(
                  '${matching.length} products',
                  style: const TextStyle(
                    color: ProductUi.forest,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 15),
                if (matching.isEmpty)
                  ProductUi.empty(
                    'No published products in this category.',
                  )
                else
                  ...matching.map(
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
