
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class IngredientSearchScreen extends StatefulWidget {
  const IngredientSearchScreen({super.key});

  @override
  State<IngredientSearchScreen> createState() =>
      _IngredientSearchScreenState();
}

class _IngredientSearchScreenState
    extends State<IngredientSearchScreen> {
  final search = TextEditingController();

  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = ProductRepository.instance.ingredients();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Ingredient Search',
      children: [
        ProductUi.heading(
          'Know what\nyou use.',
          'Understand the skincare ingredients '
              'behind your everyday products.',
        ),
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search ingredients...',
            prefixIcon: const Icon(Icons.search),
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
                'Unable to load ingredients: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final query = search.text.trim().toLowerCase();

            final results = snapshot.data!.where((item) {
              return [
                item['name'],
                item['description'],
                item['benefits'],
              ].join(' ').toLowerCase().contains(query);
            }).toList();

            if (results.isEmpty) {
              return ProductUi.empty(
                'No matching ingredients found.',
              );
            }

            return Column(
              children: results
                  .map(
                    (item) =>
                    ProductUi.ingredientCard(context, item),
              )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}
