class Product {
  final String id, name, slug, type, flavour, image;
  final double price;
  final bool available, bestSeller;
  final String? description, tasteProfile;
  final List<String> ingredients, benefits, goals;
  final List<ProductPrice> prices;

  Product({
    required this.id, required this.name, this.slug = '', required this.type,
    this.flavour = '', required this.price, this.image = '',
    this.available = true, this.bestSeller = false,
    this.description, this.tasteProfile,
    this.ingredients = const [], this.benefits = const [],
    this.goals = const [], this.prices = const [],
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'] ?? '',
    name: j['name'] ?? '',
    slug: j['slug'] ?? (j['name'] ?? '').toString().toLowerCase().replaceAll(' ', '-'),
    type: j['type'] ?? 'cold-pressed',
    flavour: j['flavour'] ?? '',
    price: (j['price'] ?? 0).toDouble(),
    image: j['image'] ?? '',
    available: j['available'] ?? true,
    bestSeller: j['bestSeller'] ?? false,
    description: j['description'],
    tasteProfile: j['tasteProfile'],
    ingredients: List<String>.from(j['ingredients'] ?? []),
    benefits: List<String>.from(j['benefits'] ?? []),
    goals: List<String>.from(j['goals'] ?? []),
    prices: (j['prices'] as List?)?.map((p) => ProductPrice.fromJson(p)).toList() ?? [],
  );
}

class ProductPrice {
  final String size;
  final double price;
  ProductPrice({required this.size, required this.price});
  factory ProductPrice.fromJson(Map<String, dynamic> j) => ProductPrice(
    size: j['size'] ?? '', price: (j['price'] ?? 0).toDouble(),
  );
}
