import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../models/session.dart';
import '../repositories/product_repository.dart';

class ProductProvider extends ChangeNotifier {
  final _repo = ProductRepository();
  List<Product> _products = [];

  // Getter untuk mendapatkan semua produk milik user yang sedang login
  List<Product> get products {
    // For pemilik: filter only their products
    if (Session.isPemilik) {
      return List.unmodifiable(
        _products.where((p) => p.owner == Session.username).toList(),
      );
    }
    // For peminjam: show all products
    return List.unmodifiable(_products);
  }

  // Getter untuk produk tersedia (tidak dibooking)
  List<Product> get availableProducts {
    // For pemilik: show only their available products
    if (Session.isPemilik) {
      final filtered = _products
          .where((p) => !p.isBooked && p.owner == Session.username)
          .toList();
      debugPrint('📊 availableProducts (PEMILIK): ${filtered.length} products');
      return filtered;
    }
    // For peminjam: show all available products from all owners
    final filtered = _products.where((p) => !p.isBooked).toList();
    debugPrint('📊 availableProducts (PEMINJAM): ${filtered.length} products');
    return filtered;
  }

  // Getter untuk produk yang dibooking
  List<Product> get bookedProducts {
    // For pemilik: show only their booked products
    if (Session.isPemilik) {
      return _products
          .where((p) => p.isBooked && p.owner == Session.username)
          .toList();
    }
    // For peminjam: show all booked products from all owners
    return _products.where((p) => p.isBooked).toList();
  }

  // Filter produk berdasarkan kategori
  List<Product> getProductsByCategory(String category) {
    if (category == 'Semua') {
      return availableProducts;
    }
    return availableProducts
        .where((p) => p.category?.toLowerCase() == category.toLowerCase())
        .toList();
  }

  // Filter produk berdasarkan owner (untuk halaman profil pemilik)
  List<Product> getProductsByOwner(String owner) {
    return _products.where((p) => p.owner == owner).toList();
  }

  /// Load products from Supabase
  Future<void> reloadFromSupabase({String? category}) async {
    try {
      debugPrint(
        '🔄 ProductProvider.reloadFromSupabase() - isPemilik: ${Session.isPemilik}',
      );

      // For pemilik: load only their products
      // For peminjam: load all products from all pemilik
      if (Session.isPemilik) {
        _products = await _repo.listMine(category: category);
        debugPrint('✅ Loaded ${_products.length} products (MINE)');
      } else {
        _products = await _repo.listAll(category: category);
        debugPrint('✅ Loaded ${_products.length} products (ALL)');
      }
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error loading products: $e');
      _products = [];
      notifyListeners();
    }
  }

  /// Legacy method: Initialize dummy data (kept for backward compatibility during migration)
  void initializeDummyData() {
    // No longer needed with Supabase, but kept to avoid breaking existing code
    // Data will be loaded from Supabase via reloadFromSupabase()
    notifyListeners();
  }

  // CREATE - Tambah produk baru
  Future<void> addProduct(Product product) async {
    try {
      final created = await _repo.add(product);
      _products.insert(0, created);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding product: $e');
      rethrow;
    }
  }

  // UPDATE - Edit produk
  Future<void> updateProduct(Product updatedProduct) async {
    try {
      final updated = await _repo.update(updatedProduct);
      final index = _products.indexWhere((p) => p.id == updated.id);
      if (index != -1) {
        _products[index] = updated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating product: $e');
      rethrow;
    }
  }

  // DELETE - Hapus produk
  Future<void> deleteProduct(String productId) async {
    try {
      await _repo.remove(productId);
      _products.removeWhere((p) => p.id == productId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting product: $e');
      rethrow;
    }
  }

  // DELETE - Hapus multiple produk
  void deleteProducts(List<String> productIds) {
    _products.removeWhere((p) => productIds.contains(p.id));
    notifyListeners();
  }

  // Toggle booking status
  void toggleBookingStatus(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final product = _products[index];
      _products[index] = Product(
        id: product.id,
        name: product.name,
        imageAsset: product.imageAsset,
        pricePerDay: product.pricePerDay,
        rating: product.rating,
        owner: product.owner,
        ownerId: product.ownerId,
        description: product.description,
        category: product.category,
        isBooked: !product.isBooked,
      );
      notifyListeners();
    }
  }

  // Mark product as booked (when booking is approved)
  void markProductAsBooked(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final product = _products[index];
      if (!product.isBooked) {
        _products[index] = Product(
          id: product.id,
          name: product.name,
          imageAsset: product.imageAsset,
          pricePerDay: product.pricePerDay,
          rating: product.rating,
          owner: product.owner,
          ownerId: product.ownerId,
          description: product.description,
          category: product.category,
          isBooked: true,
        );
        debugPrint('✅ Product ${product.name} marked as booked');
        notifyListeners();
      }
    }
  }

  // Mark product as available (when booking is completed/cancelled)
  void markProductAsAvailable(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final product = _products[index];
      if (product.isBooked) {
        _products[index] = Product(
          id: product.id,
          name: product.name,
          imageAsset: product.imageAsset,
          pricePerDay: product.pricePerDay,
          rating: product.rating,
          owner: product.owner,
          ownerId: product.ownerId,
          description: product.description,
          category: product.category,
          isBooked: false,
        );
        debugPrint('✅ Product ${product.name} marked as available');
        notifyListeners();
      }
    }
  }

  // Get single product by ID
  Product? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }
}
