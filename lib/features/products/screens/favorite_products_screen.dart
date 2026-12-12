
import 'package:flutter/material.dart';

import '../services/product_repository.dart';
import '../widgets/product_ui.dart';

class FavoriteProductsScreen extends StatefulWidget {
  const FavoriteProductsScreen({super.key});

  @override
  State<FavoriteProductsScreen> createState() =>
      _FavoriteProductsScreenState();
}

class _FavoriteProductsScreenState
    extends State<FavoriteProductsScreen> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = ProductRepository.instance.favorites();
  }

  Future<void> removeFavorite(
      Map<String, dynamic> product,
      ) async {
    try {
      await ProductRepository.instance.setFavorite(
        product['id'].toString(),
        false,
      );

      if (mounted) setState(reload);
    } catch (e) {
      if (mounted) ProductUi.error(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProductPage(
      title: 'Favorite Products',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(reload),
        ),
      ],
      children: [
        ProductUi.heading(
          'Your little\nfavorites.',
          'Keep the products you want to remember '
              'in one beautiful place.',
        ),
        ProductUi.action(
          'Discover More Products',
              () => ProductUi.go(context, 34),
          icon: Icons.search,
        ),
        const SizedBox(height: 25),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProductUi.empty(
                'Unable to load favorites: ${snapshot.error}',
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
                'You have not saved any products yet. '
                    'Explore the library and tap the heart icon.',
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${products.length} saved products',
                  style: const TextStyle(
                    color: ProductUi.forest,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 15),
                ...products.map(
                      (product) => Column(
                    children: [
                      ProductUi.productCard(
                        context,
                        product,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              removeFavorite(product),
                          icon: const Icon(
                            Icons.favorite,
                            size: 17,
                          ),
                          label: const Text(
                            'Remove from Favorites',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor:
                            const Color(0xFFA95353),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
