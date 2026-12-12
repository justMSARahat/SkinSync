
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class ProductIngredientsScreen extends StatefulWidget {
  const ProductIngredientsScreen({super.key});

  @override
  State<ProductIngredientsScreen> createState() =>
      _ProductIngredientsScreenState();
}

class _ProductIngredientsScreenState
    extends State<ProductIngredientsScreen> {
  Map<String, dynamic>? product;
  Future<List<Map<String, dynamic>>>? future;
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (initialized) return;
    initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      product = args;
      future = ProductRepository.instance.productIngredients(
        args['id'].toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Product Ingredients',
      children: [
        ProductUi.heading(
          'Inside the\nformula.',
          product == null
              ? 'Choose a product to explore its ingredients.'
              : 'Ingredients linked to '
              '${ProductUi.text(product!['name'])}.',
        ),
        if (future == null)
          ProductUi.empty('No product selected.')
        else
          FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ProductUi.empty(
                  'Unable to load ingredients: ${snapshot.error}',
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final ingredients = snapshot.data!;

              if (ingredients.isEmpty) {
                return ProductUi.empty(
                  'No published ingredients are linked '
                      'to this product yet.',
                );
              }

              return Column(
                children: ingredients
                    .map(
                      (ingredient) => ProductUi.ingredientCard(
                    context,
                    ingredient,
                  ),
                )
                    .toList(),
              );
            },
          ),
        const SizedBox(height: 16),
        ProductUi.action(
          'Search Ingredient Library',
              () => ProductUi.go(context, 39),
          icon: Icons.search,
        ),
      ],
    );
  }
}
