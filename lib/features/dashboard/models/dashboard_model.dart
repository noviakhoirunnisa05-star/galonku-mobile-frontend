class ProductModel {
  final int id;
  final String name;
  final int price;
  final String? imageUrl;
  final int stock;

  ProductModel({
    required this.id,
    required this.name,
    required this.price,
    this.imageUrl,
    required this.stock,
  });

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().replaceAll('.', '')) ?? fallback;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawImage = json['imageUrl'] ?? json['image_url'] ?? json['gambar'];
    String? resolvedImage;

    if (rawImage != null && rawImage.toString().isNotEmpty) {
      final imgStr = rawImage.toString();
      if (imgStr.startsWith('http://') || imgStr.startsWith('https://')) {
        resolvedImage = imgStr;
    if (imgStr.startsWith('/')) {
  resolvedImage = 'https://galonku-web-backend-production.up.railway.app$imgStr';
} else {
  resolvedImage = 'https://galonku-web-backend-production.up.railway.app/$imgStr';
}
      }
    }

    return ProductModel(
      id: _parseInt(json['id']),
      name: (json['name'] ?? json['nama_produk'] ?? '').toString(),
      price: _parseInt(json['price'] ?? json['harga']),
      imageUrl: resolvedImage,
      stock: _parseInt(json['stock'] ?? json['stok']),
    );
  }
}
