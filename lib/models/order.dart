class Order {
  final String id, orderNumber, status, paymentStatus;
  final double subtotal, deliveryFee, total;
  final String? deliveryAddress, notes;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order({
    required this.id, required this.orderNumber, required this.status,
    this.paymentStatus = 'pending', required this.subtotal,
    this.deliveryFee = 0, required this.total,
    this.deliveryAddress, this.notes, required this.createdAt,
    this.items = const [],
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    id: j['id'] ?? '',
    orderNumber: j['orderNumber'] ?? '',
    status: j['status'] ?? 'new',
    paymentStatus: j['paymentStatus'] ?? 'pending',
    subtotal: (j['subtotal'] ?? 0).toDouble(),
    deliveryFee: (j['deliveryFee'] ?? 0).toDouble(),
    total: (j['total'] ?? 0).toDouble(),
    deliveryAddress: j['deliveryAddress'],
    notes: j['notes'],
    createdAt: DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
    items: (j['items'] as List?)?.map((i) => OrderItem.fromJson(i)).toList() ?? [],
  );

  String get statusLabel => switch (status) {
    'new' => 'Order Received',
    'confirmed' => 'Order Confirmed',
    'preparing' => 'Preparing Your Jaba Waba',
    'dispatched' => 'Rider On The Way',
    'delivered' => 'Delivered',
    'cancelled' => 'Cancelled',
    _ => status,
  };
}

class OrderItem {
  final String id, productId;
  final int quantity;
  final double unitPrice, total;
  final String? productName;

  OrderItem({required this.id, required this.productId, required this.quantity,
    required this.unitPrice, required this.total, this.productName});

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
    id: j['id'] ?? '',
    productId: j['productId'] ?? '',
    quantity: j['quantity'] ?? 1,
    unitPrice: (j['unitPrice'] ?? 0).toDouble(),
    total: (j['total'] ?? 0).toDouble(),
    productName: j['product']?['name'],
  );
}
