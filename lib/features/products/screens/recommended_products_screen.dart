
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class RecommendedProductsScreen extends StatefulWidget {
  const RecommendedProductsScreen({super.key});

  @override
  State<RecommendedProductsScreen> createState() =>
      _RecommendedProductsScreenState();
}

class _RecommendedProductsScreenState
    extends State<RecommendedProductsScreen> {
  static const types = [
    'All',
    'Normal',
    'Dry',
    'Oily',
    'Combination',
    'Sensitive',
  ];

  String selectedType = 'All';
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = ProductRepository.instance.products();
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Recommended Products',
      children: [
        ProductUi.heading(
          'Find your\nskin companions.',
          'Explore products listed for different '
              'skin types.',
        ),
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            color: ProductUi.paper,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a skin type',
                style: TextStyle(
                  color: ProductUi.forest,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: types.map((type) {
                  return ChoiceChip(
                    label: Text(type),
                    selected: selectedType == type,
                    selectedColor:
                    const Color(0xFFE0EBDF),
                    onSelected: (_) {
                      setState(() => selectedType = type);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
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

            final results = snapshot.data!.where((product) {
              if (selectedType == 'All') return true;

              final skinTypes =
                  (product['suitable_skin_types'] as List?)
                      ?.map(
                        (value) => value
                        .toString()
                        .toLowerCase(),
                  )
                      .toList() ??
                      [];

              return skinTypes.contains(
                selectedType.toLowerCase(),
              );
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${results.length} matching products',
                  style: const TextStyle(
                    color: ProductUi.forest,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 15),
                if (results.isEmpty)
                  ProductUi.empty(
                    'No published products are currently '
                        'listed for this skin type.',
                  )
                else
                  ...results.map(
                        (product) =>
                        ProductUi.productCard(context, product),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 17),
        const Text(
          'Skin type alone is not enough to determine '
              'whether a product is suitable. Always consider '
              'ingredients, sensitivity and prior reactions.',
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
