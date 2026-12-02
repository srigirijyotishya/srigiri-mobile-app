import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_models.dart';

class CartService extends ChangeNotifier {
  static final CartService instance = CartService._internal();
  factory CartService() => instance;

  CartService._internal() {
    _ready = _loadFromPrefs();
  }

  static const String _storageKey = 'astro-cart-storage';
  final List<CartItemModel> _items = [];
  bool _loaded = false;
  late final Future<void> _ready;

  List<CartItemModel> get items => List.unmodifiable(_items);
  bool get isLoaded => _loaded;

  int get totalItems =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      _items.fold(0.0, (sum, item) => sum + (item.price * item.quantity));

  CartItemModel? findItem(String productId) {
    for (final item in _items) {
      if (item.id == productId) return item;
    }
    return null;
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(CartItemModel.fromJson),
          );
      }
    } catch (e) {
      debugPrint('Error loading cart: $e');
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  Future<void> addToCart(ProductItem product, {int quantity = 1}) async {
    final index = _items.indexWhere((item) => item.id == product.id);
    if (index >= 0) {
      final existing = _items[index];
      _items[index] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
    } else {
      _items.add(
        CartItemModel(
          id: product.id,
          name: product.productTitle,
          price: product.displayPrice,
          quantity: quantity,
          image: product.primaryImageUrl,
          category: product.categoryName,
          slug: product.slug,
        ),
      );
    }
    notifyListeners();
    await _saveToPrefs();
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    if (quantity <= 0) {
      await removeFromCart(productId);
      return;
    }
    final index = _items.indexWhere((item) => item.id == productId);
    if (index >= 0) {
      _items[index] = _items[index].copyWith(quantity: quantity);
      notifyListeners();
      await _saveToPrefs();
    }
  }

  Future<void> removeFromCart(String productId) async {
    _items.removeWhere((item) => item.id == productId);
    notifyListeners();
    await _saveToPrefs();
  }

  /// Takes bought quantities out of the cart; anything added since then stays.
  Future<void> removePurchased(Map<String, int> bought) async {
    await _ready;
    for (final e in bought.entries) {
      final item = findItem(e.key);
      if (item != null) await updateQuantity(e.key, item.quantity - e.value);
    }
  }

  Future<void> clearCart() async {
    _items.clear();
    notifyListeners();
    await _saveToPrefs();
  }
}
