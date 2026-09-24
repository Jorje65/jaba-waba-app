import 'package:flutter/material.dart';

class CartItem {
  final String id, name, size, type, image;
  final double price;
  int qty;

  CartItem({
    required this.id, required this.name, required this.size,
    required this.type, required this.price, this.image = '', this.qty = 1,
  });
}

class CartService extends ChangeNotifier {
  final List<CartItem> _items = [];
  String? _discountCode;
  double _discountAmount = 0;

  List<CartItem> get items => _items;
  int get count => _items.fold(0, (s, i) => s + i.qty);
  double get subtotal => _items.fold(0.0, (s, i) => s + i.price * i.qty);
  double get discountAmount => _discountAmount;
  String? get discountCode => _discountCode;
  double get total => (subtotal - _discountAmount).clamp(0, double.infinity);

  void add({required String id, required String name, required String size,
    required String type, required double price, String image = ''}) {
    final idx = _items.indexWhere((i) => i.id == id && i.size == size);
    if (idx >= 0) {
      _items[idx].qty++;
    } else {
      _items.add(CartItem(id: id, name: name, size: size, type: type, price: price, image: image));
    }
    notifyListeners();
  }

  void increment(int index) { _items[index].qty++; notifyListeners(); }
  void decrement(int index) {
    if (_items[index].qty > 1) { _items[index].qty--; } else { _items.removeAt(index); }
    notifyListeners();
  }
  void remove(int index) { _items.removeAt(index); notifyListeners(); }
  void clear() { _items.clear(); _discountCode = null; _discountAmount = 0; notifyListeners(); }

  void applyDiscount(String code, double amount) {
    _discountCode = code;
    _discountAmount = amount;
    notifyListeners();
  }

  List<Map<String, dynamic>> toJson() => _items.map((i) => {
    'productId': i.id, 'name': i.name, 'size': i.size,
    'price': i.price, 'qty': i.qty,
  }).toList();
}
