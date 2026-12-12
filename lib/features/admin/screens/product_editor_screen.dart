
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductEditorScreen extends StatefulWidget {
  const ProductEditorScreen({
    super.key,
    this.product,
  });

  final Map<String, dynamic>? product;

  @override
  State<ProductEditorScreen> createState() =>
      _ProductEditorScreenState();
}

class _ProductEditorScreenState
    extends State<ProductEditorScreen> {
  final SupabaseClient db = Supabase.instance.client;

  static const Color background = Color(0xFFE8D8C6);
  static const Color forest = Color(0xFF2D4A3E);
  static const Color paper = Color(0xFFFAF8F4);
  static const Color sage = Color(0xFF78917C);
  static const Color muted = Color(0xFF886F6D);

  final nameController = TextEditingController();
  final brandController = TextEditingController();
  final descriptionController = TextEditingController();
  final imageController = TextEditingController();

  List<Map<String, dynamic>> categories = [];
  final Set<String> selectedSkinTypes = {};

  static const List<String> skinTypes = [
    'Normal',
    'Dry',
    'Oily',
    'Combination',
    'Sensitive',
  ];

  String? categoryId;
  bool published = false;
  bool loading = true;
  bool saving = false;
  String? error;

  bool get editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    final product = widget.product;

    if (product != null) {
      nameController.text =
          (product['name'] ?? '').toString();

      brandController.text =
          (product['brand'] ?? '').toString();

      descriptionController.text =
          (product['description'] ?? '').toString();

      imageController.text =
          (product['image_path'] ?? '').toString();

      categoryId =
          product['category_id']?.toString();

      published =
          product['is_published'] == true;

      final types =
      product['suitable_skin_types'] as List?;

      if (types != null) {
        selectedSkinTypes.addAll(
          types.map((item) => item.toString()),
        );
      }
    }

    try {
      final isAdmin =
      await db.rpc('skinsync_is_admin');

      if (isAdmin != true) {
        throw StateError(
          'Only authorized administrators '
              'can edit products.',
        );
      }

      final rows = await db
          .from('product_categories')
          .select('id,name')
          .order('name');

      if (!mounted) return;

      final loadedCategories =
      List<Map<String, dynamic>>.from(rows);

      setState(() {
        categories = loadedCategories;

        if (!categories.any(
              (category) =>
          category['id'].toString() == categoryId,
        )) {
          categoryId = null;
        }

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

  @override
  void dispose() {
    nameController.dispose();
    brandController.dispose();
    descriptionController.dispose();
    imageController.dispose();
    super.dispose();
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

  Future<void> saveProduct() async {
    if (saving) return;

    final name = nameController.text.trim();
    final brand = brandController.text.trim();
    final description =
    descriptionController.text.trim();
    final imagePath = imageController.text.trim();

    if (name.isEmpty) {
      showMessage('Product name is required.');
      return;
    }

    if (name.length > 160) {
      showMessage('Product name is too long.');
      return;
    }

    if (imagePath.startsWith('http://')) {
      showMessage(
        'Use HTTPS for external product images.',
      );
      return;
    }

    if (imagePath.contains('://') &&
        !imagePath.startsWith('https://')) {
      showMessage('Invalid image URL.');
      return;
    }

    setState(() => saving = true);

    try {
      final record = <String, dynamic>{
        'name': name,
        'brand': brand.isEmpty ? null : brand,
        'description':
        description.isEmpty ? null : description,
        'category_id': categoryId,
        'image_path':
        imagePath.isEmpty ? null : imagePath,
        'suitable_skin_types':
        selectedSkinTypes.toList()..sort(),
        'is_published': published,
      };

      if (editing) {
        await db
            .from('products')
            .update(record)
            .eq('id', widget.product!['id']);
      } else {
        await db
            .from('products')
            .insert(record);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      showMessage('Could not save product: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  InputDecoration inputDecoration(
      String hint, {
        IconData? icon,
      }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon == null
          ? null
          : Icon(icon, color: sage),
      filled: true,
      fillColor: paper,
      contentPadding: const EdgeInsets.all(18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 9,
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: forest,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget gap([double height = 20]) {
    return SizedBox(height: height);
  }

  Widget imagePreview() {
    final path = imageController.text.trim();

    if (path.isEmpty) {
      return Container(
        height: 210,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFE6ECE5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              color: sage,
              size: 45,
            ),
            SizedBox(height: 12),
            Text(
              'Product image preview',
              style: TextStyle(color: forest),
            ),
          ],
        ),
      );
    }

    final url = path.startsWith('https://')
        ? path
        : db.storage.from('products').getPublicUrl(path);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.network(
        url,
        width: double.infinity,
        height: 210,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) {
          return Container(
            height: 210,
            color: const Color(0xFFE6ECE5),
            alignment: Alignment.center,
            child: const Text(
              'Image unavailable.\nCheck the image path.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
          );
        },
      ),
    );
  }

  Widget buildSkinTypes() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skinTypes.map((type) {
        final selected =
        selectedSkinTypes.contains(type);

        return FilterChip(
          label: Text(type),
          selected: selected,
          selectedColor:
          sage.withOpacity(0.25),
          backgroundColor: paper,
          checkmarkColor: forest,
          labelStyle: const TextStyle(
            color: forest,
          ),
          onSelected: (value) {
            setState(() {
              if (value) {
                selectedSkinTypes.add(type);
              } else {
                selectedSkinTypes.remove(type);
              }
            });
          },
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text(
          editing
              ? 'Edit Product'
              : 'Add Product',
          style: const TextStyle(
            color: forest,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
        backgroundColor: background,
        foregroundColor: forest,
        elevation: 0,
      ),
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
          const EdgeInsets.all(25),
          child: Text(
            error!,
            textAlign: TextAlign.center,
          ),
        ),
      )
          : ListView(
        padding:
        const EdgeInsets.fromLTRB(
          22, 22, 22, 35,
        ),
        children: [
          const Text(
            'SKINSYNC / PRODUCT EDITOR',
            style: TextStyle(
              color: sage,
              fontSize: 12,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
          gap(18),
          Text(
            editing
                ? 'Refine your\nproduct.'
                : 'Add something\nbeautiful.',
            style: const TextStyle(
              color: forest,
              fontSize: 38,
              height: 1.15,
            ),
          ),
          gap(10),
          const Text(
            'Keep your product library '
                'organized and easy to explore.',
            style: TextStyle(
              color: muted,
              fontSize: 14,
            ),
          ),
          gap(27),

          // PRODUCT IMAGE
          imagePreview(),
          gap(14),
          fieldLabel('Product image'),
          TextField(
            controller: imageController,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            decoration: inputDecoration(
              'HTTPS image URL or storage path',
              icon: Icons.image_outlined,
            ),
          ),
          gap(7),
          const Text(
            'Use a public HTTPS image URL or '
                'a path inside the products Storage bucket.',
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          gap(24),

          // NAME
          fieldLabel('Product name *'),
          TextField(
            controller: nameController,
            maxLength: 160,
            decoration: inputDecoration(
              'Example: Centella Soothing Cream',
            ),
          ),
          gap(12),

          // BRAND
          fieldLabel('Brand'),
          TextField(
            controller: brandController,
            maxLength: 120,
            decoration: inputDecoration(
              'Example: SKIN1004',
            ),
          ),
          gap(),

          // CATEGORY
          fieldLabel('Product category'),
          DropdownButtonFormField<String>(
            value: categoryId,
            isExpanded: true,
            decoration: inputDecoration(
              'Choose a category',
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('Uncategorized'),
              ),
              ...categories.map((category) {
                return DropdownMenuItem<String>(
                  value: category['id'].toString(),
                  child: Text(
                    category['name'].toString(),
                  ),
                );
              }),
            ],
            onChanged: (value) {
              setState(() {
                categoryId = value;
              });
            },
          ),
          gap(),

          // DESCRIPTION
          fieldLabel('Product description'),
          TextField(
            controller: descriptionController,
            minLines: 4,
            maxLines: 7,
            maxLength: 1500,
            decoration: inputDecoration(
              'Describe the product, texture, '
                  'intended use and general features...',
            ),
          ),
          gap(12),

          // SKIN TYPES
          fieldLabel('Suitable skin types'),
          const Text(
            'Select all applicable skin types. '
                'Leave empty if suitability is unknown.',
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          gap(12),
          buildSkinTypes(),
          gap(25),

          // PUBLISH STATUS
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: paper,
              borderRadius:
              BorderRadius.circular(18),
            ),
            child: SwitchListTile(
              activeColor: forest,
              value: published,
              title: const Text(
                'Publish product',
                style: TextStyle(
                  color: forest,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Published products are visible '
                    'in the SkinSync product catalog.',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  published = value;
                });
              },
            ),
          ),
          gap(25),

          // SAVE BUTTON
          SizedBox(
            height: 58,
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
              saving ? null : saveProduct,
              style: ElevatedButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(17),
                ),
              ),
              child: Text(
                saving
                    ? 'Saving...'
                    : editing
                    ? 'Save Changes'
                    : 'Create Product',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          gap(14),
          const Center(
            child: Text(
              'Product details can be updated later.',
              style: TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
