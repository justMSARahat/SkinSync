
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class IngredientDetailsScreen extends StatefulWidget {
  const IngredientDetailsScreen({super.key});

  @override
  State<IngredientDetailsScreen> createState() =>
      _IngredientDetailsScreenState();
}

class _IngredientDetailsScreenState
    extends State<IngredientDetailsScreen> {
  Map<String, dynamic>? ingredient;
  Future<List<Map<String, dynamic>>>? relatedProducts;
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (initialized) return;
    initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      ingredient = args;

      relatedProducts =
          ProductRepository.instance.ingredientProducts(
            args['id'].toString(),
          );
    }
  }

  Widget information(
      String title,
      String content,
      IconData icon,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ProductUi.paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: ProductUi.sage),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: ProductUi.forest,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            content.isEmpty ? 'Information not available.' : content,
            style: const TextStyle(
              color: ProductUi.muted,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = ingredient;

    return ProductPage(
      title: 'Ingredient Details',
      children: [
        ProductUi.heading(
          item == null
              ? 'Ingredient details'
              : ProductUi.text(item['name']),
          'Explore ingredient information, potential '
              'benefits, and cautions.',
        ),
        if (item == null)
          ProductUi.empty('No ingredient selected.')
        else ...[
          information(
            'What is it?',
            ProductUi.text(item['description']),
            Icons.science_outlined,
          ),
          information(
            'Potential Benefits',
            ProductUi.text(item['benefits']),
            Icons.eco_outlined,
          ),
          information(
            'Cautions',
            ProductUi.text(item['cautions']),
            Icons.info_outline,
          ),
          const SizedBox(height: 13),
          const Text(
            'Products containing this ingredient',
            style: TextStyle(
              color: ProductUi.forest,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: relatedProducts,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ProductUi.empty(
                  'Could not load related products.',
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
                  'No linked published products are available.',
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
          const SizedBox(height: 16),
          const Text(
            'Ingredient information is educational. '
                'Concentration, formulation, and individual '
                'tolerance can affect how a product behaves.',
            style: TextStyle(
              color: ProductUi.muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}
