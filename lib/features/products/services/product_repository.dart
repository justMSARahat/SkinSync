
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductRepository {
  ProductRepository._();

  static final instance = ProductRepository._();
  final SupabaseClient db = Supabase.instance.client;

  String get userId {
    final id = db.auth.currentUser?.id;
    if (id == null) {
      throw StateError('Please sign in to continue.');
    }
    return id;
  }

  Future<List<Map<String, dynamic>>> products() async {
    final rows = await db
        .from('products')
        .select(
      'id,name,brand,description,category_id,'
          'image_path,suitable_skin_types,is_published,created_at',
    )
        .eq('is_published', true)
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> categories() async {
    final rows = await db
        .from('product_categories')
        .select('id,name,description')
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> ingredients() async {
    final rows = await db
        .from('ingredients')
        .select('id,name,description,benefits,cautions,is_published')
        .eq('is_published', true)
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> productIngredients(
      String productId,
      ) async {
    final links = await db
        .from('product_ingredients')
        .select('ingredient_id')
        .eq('product_id', productId);

    final ids = links
        .map((row) => row['ingredient_id'].toString())
        .toList();

    if (ids.isEmpty) return [];

    final rows = await db
        .from('ingredients')
        .select('id,name,description,benefits,cautions,is_published')
        .inFilter('id', ids)
        .eq('is_published', true)
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> ingredientProducts(
      String ingredientId,
      ) async {
    final links = await db
        .from('product_ingredients')
        .select('product_id')
        .eq('ingredient_id', ingredientId);

    final ids = links
        .map((row) => row['product_id'].toString())
        .toList();

    if (ids.isEmpty) return [];

    final rows = await db
        .from('products')
        .select(
      'id,name,brand,description,category_id,'
          'image_path,suitable_skin_types,is_published,created_at',
    )
        .inFilter('id', ids)
        .eq('is_published', true)
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Set<String>> favoriteIds() async {
    final rows = await db
        .from('favorite_products')
        .select('product_id')
        .eq('user_id', userId);

    return rows
        .map((row) => row['product_id'].toString())
        .toSet();
  }

  Future<List<Map<String, dynamic>>> favorites() async {
    final ids = await favoriteIds();

    if (ids.isEmpty) return [];

    final rows = await db
        .from('products')
        .select(
      'id,name,brand,description,category_id,'
          'image_path,suitable_skin_types,is_published,created_at',
    )
        .inFilter('id', ids.toList())
        .eq('is_published', true)
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<bool> isFavorite(String productId) async {
    final rows = await db
        .from('favorite_products')
        .select('product_id')
        .eq('user_id', userId)
        .eq('product_id', productId);

    return rows.isNotEmpty;
  }

  Future<void> setFavorite(
      String productId,
      bool favorite,
      ) async {
    if (favorite) {
      await db.from('favorite_products').upsert({
        'user_id': userId,
        'product_id': productId,
      }, onConflict: 'user_id,product_id');
    } else {
      await db
          .from('favorite_products')
          .delete()
          .eq('user_id', userId)
          .eq('product_id', productId);
    }
  }
}
