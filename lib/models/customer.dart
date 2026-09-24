class Customer {
  final String id, name, phone;
  final String? email, address;
  final int orderCount;
  final double totalSpent;
  final int loyaltyPoints;
  final String tier;

  Customer({
    required this.id, required this.name, required this.phone,
    this.email, this.address, this.orderCount = 0,
    this.totalSpent = 0, this.loyaltyPoints = 0, this.tier = 'Fresh Starter',
  });

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
    id: j['id'] ?? '',
    name: j['name'] ?? '',
    phone: j['phone'] ?? '',
    email: j['email'],
    address: j['address'],
    orderCount: j['orderCount'] ?? 0,
    totalSpent: (j['totalSpent'] ?? 0).toDouble(),
    loyaltyPoints: j['loyaltyPoints'] ?? 0,
    tier: j['tier'] ?? 'Fresh Starter',
  );
}
