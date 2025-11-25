// filepath: lib/repositories/product_repository.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';

class ProductRepository {
  final _c = Supabase.instance.client;

  /// List products owned by current authenticated user
  Future<List<Product>> listMine({String? category}) async {
    final u = _c.auth.currentUser;
    if (u == null) return [];

    var query = _c.from('products').select().eq('owner_id', u.id);

    if (category != null && category != 'Semua') {
      query = query.eq('category', category);
    }

    final rows = await query.order('created_at', ascending: false);
    return rows.map<Product>((r) => _mapProduct(r)).toList();
  }

  /// List ALL products (for peminjam/borrower view)
  Future<List<Product>> listAll({String? category}) async {
    try {
      debugPrint('🔍 ProductRepository.listAll() - Fetching all products...');

      var query = _c.from('products').select();

      if (category != null && category != 'Semua') {
        query = query.eq('category', category);
        debugPrint('🔍 Filter by category: $category');
      }

      final rows = await query.order('created_at', ascending: false);
      debugPrint(
        '✅ ProductRepository.listAll() - Fetched ${rows.length} products',
      );

      return rows.map<Product>((r) => _mapProduct(r)).toList();
    } catch (e) {
      debugPrint('❌ ProductRepository.listAll() - Error: $e');
      rethrow;
    }
  }

  /// List products by owner username (for profile view)
  Future<List<Product>> listByOwner(String ownerUsername) async {
    final rows = await _c
        .from('products')
        .select()
        .eq('owner_username', ownerUsername)
        .order('created_at', ascending: false);

    return rows.map<Product>((r) => _mapProduct(r)).toList();
  }

  /// Add a new product
  Future<Product> add(Product p, {String? imageUrl}) async {
    final u = _c.auth.currentUser;
    if (u == null) throw Exception('Not authenticated');

    final data = {
      'name': p.name,
      'image_url': imageUrl ?? p.imageAsset,
      'price_per_day': p.pricePerDay,
      'rating': p.rating,
      'owner_id': u.id,
      'owner_username': p.owner,
      'description': p.description,
      'category': p.category,
      'is_booked': p.isBooked,
    };

    final row = await _c.from('products').insert(data).select().single();
    return _mapProduct(row);
  }

  /// Update existing product
  Future<Product> update(Product p, {String? imageUrl}) async {
    final u = _c.auth.currentUser;
    if (u == null) throw Exception('Not authenticated');

    final data = {
      'name': p.name,
      'image_url': imageUrl ?? p.imageAsset,
      'price_per_day': p.pricePerDay,
      'rating': p.rating,
      'description': p.description,
      'category': p.category,
      'is_booked': p.isBooked,
    };

    final row = await _c
        .from('products')
        .update(data)
        .eq('id', p.id)
        .eq('owner_id', u.id)
        .select()
        .single();

    return _mapProduct(row);
  }

  /// Delete product by ID
  Future<void> remove(String id) async {
    final u = _c.auth.currentUser;
    if (u == null) throw Exception('Not authenticated');

    await _c.from('products').delete().eq('id', id).eq('owner_id', u.id);
  }

  /// Map database row to Product model
  Product _mapProduct(Map<String, dynamic> r) {
    debugPrint('📦 Mapping product: ${r['name']} (id: ${r['id']})');

    return Product(
      id: r['id'] as String,
      name: r['name'] as String,
      imageAsset: r['image_url'] as String? ?? '',
      pricePerDay: (r['price_per_day'] as num).toDouble(),
      rating: (r['rating'] as num?)?.toDouble() ?? 4.0, // Default rating
      owner: (r['owner_username'] as String?) ?? 'Unknown',
      ownerId: r['owner_id'] as String, // UUID from database
      description: (r['description'] as String?) ?? '',
      category: r['category'] as String?,
      isBooked: (r['is_booked'] as bool?) ?? false,
    );
  }
}
