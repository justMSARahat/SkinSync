
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'product_editor_screen.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState
    extends State<ProductManagementScreen> {
  final SupabaseClient db = Supabase.instance.client;
  final TextEditingController searchController =
  TextEditingController();

  static const Color background = Color(0xFFE8D8C6);
  static const Color forest = Color(0xFF2D4A3E);
  static const Color paper = Color(0xFFFAF8F4);
  static const Color sage = Color(0xFF78917C);
  static const Color muted = Color(0xFF886F6D);

  bool loading = true;
  bool isAdmin = false;
  String? error;
  String filter = 'All';
  String categoryFilter = 'all';

  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> categories = [];

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadProducts() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      if (db.auth.currentUser == null) {
        throw Exception('Please sign in first.');
      }

      final adminResult =
      await db.rpc('skinsync_is_admin');

      if (adminResult != true) {
        if (!mounted) return;

        setState(() {
          isAdmin = false;
          products = [];
          categories = [];
          loading = false;
        });
        return;
      }

      final productRows = await db
          .from('products')
          .select(
        'id,name,brand,description,category_id,'
            'image_path,suitable_skin_types,'
            'is_published,created_at',
      )
          .order('created_at', ascending: false);

      final categoryRows = await db
          .from('product_categories')
          .select('id,name,description')
          .order('name');

      if (!mounted) return;

      setState(() {
        isAdmin = true;
        products = List<Map<String, dynamic>>.from(
          productRows,
        );
        categories = List<Map<String, dynamic>>.from(
          categoryRows,
        );
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  String getCategoryName(dynamic categoryId) {
    for (final category in categories) {
      if (category['id'] == categoryId) {
        return category['name'].toString();
      }
    }

    return 'Uncategorized';
  }

  List<Map<String, dynamic>> get filteredProducts {
    final query =
    searchController.text.trim().toLowerCase();

    return products.where((product) {
      final published =
          product['is_published'] == true;

      if (filter == 'Published' && !published) {
        return false;
      }

      if (filter == 'Drafts' && published) {
        return false;
      }

      if (categoryFilter != 'all' &&
          product['category_id'] != categoryFilter) {
        return false;
      }

      final name = (product['name'] ?? '')
          .toString()
          .toLowerCase();

      final brand = (product['brand'] ?? '')
          .toString()
          .toLowerCase();

      final description =
      (product['description'] ?? '')
          .toString()
          .toLowerCase();

      return name.contains(query) ||
          brand.contains(query) ||
          description.contains(query);
    }).toList();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> openEditor({
    Map<String, dynamic>? product,
  }) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductEditorScreen(
          product: product,
        ),
      ),
    );

    if (changed == true && mounted) {
      await loadProducts();
    }
  }

  Future<void> togglePublished(
      Map<String, dynamic> product,
      ) async {
    final current =
        product['is_published'] == true;

    try {
      await db
          .from('products')
          .update({
        'is_published': !current,
      })
          .eq('id', product['id']);

      showMessage(
        current
            ? 'Product unpublished'
            : 'Product published',
      );

      await loadProducts();
    } catch (e) {
      showMessage('Could not update product: $e');
    }
  }

  Future<void> deleteProduct(
      Map<String, dynamic> product,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: paper,
        title: const Text('Delete product?'),
        content: Text(
          'Are you sure you want to delete '
              '"${product['name']}"?\n\n'
              'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await db
          .from('products')
          .delete()
          .eq('id', product['id']);

      showMessage('Product deleted');
      await loadProducts();
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  Widget filterChip(String text) {
    final selected = filter == text;

    return ChoiceChip(
      label: Text(text),
      selected: selected,
      selectedColor: sage.withOpacity(0.23),
      backgroundColor: paper,
      labelStyle: TextStyle(
        color: forest,
        fontWeight: selected
            ? FontWeight.w600
            : FontWeight.w400,
      ),
      onSelected: (_) {
        setState(() => filter = text);
      },
    );
  }

  Widget productImage(String? path) {
    if (path == null || path.isEmpty) {
      return Container(
        width: 94,
        height: 108,
        decoration: BoxDecoration(
          color: const Color(0xFFE6ECE5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.spa_outlined,
          size: 35,
          color: sage,
        ),
      );
    }

    // The schema stores image_path. This supports:
    // - Full HTTPS image URLs
    // - Public storage paths in the products bucket
    final url = path.startsWith('https://')
        ? path
        : db.storage.from('products').getPublicUrl(path);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        url,
        width: 94,
        height: 108,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: 94,
            height: 108,
            color: const Color(0xFFE6ECE5),
            child: const Icon(
              Icons.image_not_supported_outlined,
              color: sage,
            ),
          );
        },
      ),
    );
  }

  Widget productCard(
      Map<String, dynamic> product,
      ) {
    final name =
    (product['name'] ?? '').toString();

    final brand =
    (product['brand'] ?? '').toString();

    final description =
    (product['description'] ?? '').toString();

    final published =
        product['is_published'] == true;

    final skinTypes =
        (product['suitable_skin_types'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
            [];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              productImage(
                product['image_path']?.toString(),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      brand.toUpperCase(),
                      style: const TextStyle(
                        color: sage,
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      style: const TextStyle(
                        color: forest,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      getCategoryName(
                        product['category_id'],
                      ),
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Container(
                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: published
                            ? const Color(0xFFE1EBDF)
                            : const Color(0xFFF1E6DC),
                        borderRadius:
                        BorderRadius.circular(20),
                      ),
                      child: Text(
                        published
                            ? 'Published'
                            : 'Draft',
                        style: TextStyle(
                          color:
                          published ? forest : muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: muted,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
            ),
          ],
          if (skinTypes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: skinTypes.map((type) {
                  return Container(
                    padding:
                    const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6ECE5),
                      borderRadius:
                      BorderRadius.circular(16),
                    ),
                    child: Text(
                      type,
                      style: const TextStyle(
                        color: forest,
                        fontSize: 11,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(),
          Row(
            children: [
              TextButton.icon(
                onPressed: () =>
                    openEditor(product: product),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 17,
                ),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  foregroundColor: forest,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: published
                    ? 'Unpublish'
                    : 'Publish',
                onPressed: () =>
                    togglePublished(product),
                icon: Icon(
                  published
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: forest,
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () =>
                    deleteProduct(product),
                icon: const Icon(
                  Icons.delete_outline,
                  color: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget statCard(
      String title,
      String value,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Icon(icon, color: sage, size: 21),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 27,
                color: forest,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final publishedCount = products
        .where((p) => p['is_published'] == true)
        .length;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Product Management',
          style: TextStyle(
            color: forest,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
        backgroundColor: background,
        foregroundColor: forest,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: loadProducts,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        onPressed: () => openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      )
          : null,
      body: loading
          ? const Center(
        child: CircularProgressIndicator(
          color: forest,
        ),
      )
          : error != null
          ? Center(
        child: Padding(
          padding:
          const EdgeInsets.all(24),
          child: Column(
            mainAxisSize:
            MainAxisSize.min,
            children: [
              Text(
                error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: loadProducts,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      )
          : !isAdmin
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Only authorized SkinSync '
                'administrators can manage products.',
            textAlign: TextAlign.center,
          ),
        ),
      )
          : RefreshIndicator(
        onRefresh: loadProducts,
        child: ListView(
          padding:
          const EdgeInsets.fromLTRB(
            22, 20, 22, 110,
          ),
          children: [
            const Text(
              'SKINSYNC / PRODUCT STUDIO',
              style: TextStyle(
                color: sage,
                fontSize: 12,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 17),
            const Text(
              'Curate your\nskin library.',
              style: TextStyle(
                color: forest,
                fontSize: 39,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Organize and manage skincare '
                  'products for your community.',
              style: TextStyle(
                color: muted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                statCard(
                  'Total products',
                  '${products.length}',
                  Icons.inventory_2_outlined,
                ),
                const SizedBox(width: 12),
                statCard(
                  'Published',
                  '$publishedCount',
                  Icons.check_circle_outline,
                ),
              ],
            ),
            const SizedBox(height: 22),
            TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.search,
                  color: forest,
                ),
                hintText:
                'Search products or brands...',
                filled: true,
                fillColor: paper,
                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(17),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                filterChip('All'),
                filterChip('Published'),
                filterChip('Drafts'),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding:
              const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              decoration: BoxDecoration(
                color: paper,
                borderRadius:
                BorderRadius.circular(16),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: categoryFilter,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: 'all',
                      child:
                      Text('All categories'),
                    ),
                    ...categories.map(
                          (category) =>
                          DropdownMenuItem(
                            value: category['id']
                                .toString(),
                            child: Text(
                              category['name']
                                  .toString(),
                            ),
                          ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        categoryFilter = value;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Products',
                    style: TextStyle(
                      color: forest,
                      fontSize: 23,
                    ),
                  ),
                ),
                Text(
                  '${filteredProducts.length} items',
                  style: const TextStyle(
                    color: muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (filteredProducts.isEmpty)
              Container(
                padding:
                const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius:
                  BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.spa_outlined,
                      size: 40,
                      color: sage,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No products found',
                      style: TextStyle(
                        color: forest,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Try changing your filters '
                          'or add a new product.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...filteredProducts.map(
                productCard,
              ),
          ],
        ),
      ),
    );
  }
}
