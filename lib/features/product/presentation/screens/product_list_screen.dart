import 'package:flutter/material.dart';
import '../../../../core/api/cart_service.dart';
import '../../../../core/api/product_service.dart';
import '../../../../core/api/profile_service.dart';
import '../widgets/product_card.dart';

class _Product {
  final String id;
  final String name;
  final String description;
  final String brand;
  final String category;
  final String image;
  final String rating;
  final String unit;
  final int price;
  final int? originalPrice;

  const _Product({
    required this.id,
    required this.name,
    required this.description,
    required this.brand,
    required this.category,
    required this.image,
    required this.rating,
    required this.unit,
    required this.price,
    this.originalPrice,
  });

  static String resolveAssetImage(
      String rawName, String rawBrand, String? rawImage) {
    final text = '$rawName $rawBrand'.toLowerCase();
    if (text.contains('amidis') || text.contains('amdis')) {
      return 'assets/amidis.png';
    }
    if (text.contains('le minerale') || text.contains('leminerale')) {
      return 'assets/leminerale.png';
    }
    if (text.contains('cleo')) {
      return 'assets/cleo.png';
    }
    if (text.contains('vit')) {
      return 'assets/vit.png';
    }
    if (text.contains('aqua')) {
      return 'assets/aqua.png';
    }
    if (rawImage != null &&
        rawImage.trim().isNotEmpty &&
        !rawImage.contains('assets/images/')) {
      return rawImage;
    }
    return 'assets/aqua.png';
  }

  static String resolveBrand(String rawName, String? rawBrand) {
    if (rawBrand != null && rawBrand.trim().isNotEmpty) {
      final b = rawBrand.toLowerCase();
      if (b.contains('amdis') || b.contains('amidis')) return 'Amidis';
      if (b.contains('le minerale') || b.contains('leminerale')) {
        return 'Le Minerale';
      }
      if (b.contains('cleo')) return 'Cleo';
      if (b.contains('vit')) return 'Vit';
      if (b.contains('aqua')) return 'Aqua';
      return rawBrand;
    }
    final n = rawName.toLowerCase();
    if (n.contains('amdis') || n.contains('amidis')) return 'Amidis';
    if (n.contains('le minerale') || n.contains('leminerale')) {
      return 'Le Minerale';
    }
    if (n.contains('cleo')) return 'Cleo';
    if (n.contains('vit')) return 'Vit';
    return 'Aqua';
  }

  factory _Product.fromJson(Map<String, dynamic> json) {
    final parsedName =
        (json['name'] ?? json['nama_produk'] ?? 'Galon').toString();
    final parsedBrand = resolveBrand(
      parsedName,
      (json['brand'] ?? json['merek'])?.toString(),
    );
    final rawImage = (json['image'] ?? json['gambar'])?.toString();

    return _Product(
      id: (json['id'] ?? json['_id'] ?? parsedName).toString(),
      name: parsedName,
      description: (json['description'] ?? json['deskripsi'] ?? '').toString(),
      brand: parsedBrand,
      category: (json['category'] ?? json['kategori'] ?? 'Isi Ulang (Tukar)')
          .toString(),
      image: resolveAssetImage(parsedName, parsedBrand, rawImage),
      rating: (json['rating'] ?? '4.9 (500+)').toString(),
      unit: (json['unit'] ?? json['satuan'] ?? 'Galon Resmi').toString(),
      price: int.tryParse((json['price'] ?? json['harga'] ?? 20000).toString()) ??
          20000,
      originalPrice: json['originalPrice'] != null || json['harga_asli'] != null
          ? int.tryParse(
              (json['originalPrice'] ?? json['harga_asli']).toString())
          : null,
    );
  }

  Map<String, dynamic> toCartMap(int quantity) {
    return {
      'id': id,
      'name': name,
      'description': description,
      'brand': brand,
      'category': category,
      'image': image,
      'price': price,
      'quantity': quantity,
      'subtotal': price * quantity,
    };
  }
}

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  static const Color primaryBlue = Color(0xFF0756C9);
  static const Color pageBackground = Color(0xFFF5F6FC);

  final TextEditingController searchController = TextEditingController();

  String selectedBrand = 'Semua';
  String selectedCategory = 'Semua Galon';
  String deliveryAddress = 'Memuat alamat profil...';

  int selectedBottomIndex = 1;
  bool isLoadingProducts = false;
  bool isSyncingCart = false;

  final Map<String, int> quantities = {};
  final Map<String, String> cartItemIds = {};

  final List<_Product> _defaultProducts = const [
    _Product(
      id: 'aqua',
      name: 'Aqua Galon Isi Ulang 19L',
      description: 'Tukar galon kosong dengan galon resmi.',
      brand: 'Aqua',
      category: 'Isi Ulang (Tukar)',
      image: 'assets/aqua.png',
      rating: '4.9 (1.2k)',
      unit: 'Galon Baru Setiap Beli',
      price: 20000,
      originalPrice: 22000,
    ),
    _Product(
      id: 'le_minerale',
      name: 'Le Minerale 15L',
      description: 'Galon baru dan higienis sekali pakai.',
      brand: 'Le Minerale',
      category: 'Galon Baru',
      image: 'assets/leminerale.png',
      rating: '4.9 (890)',
      unit: 'Galon Baru Setiap Beli',
      price: 22000,
    ),
    _Product(
      id: 'cleo',
      name: 'Cleo Pure Water Galon 19L',
      description: 'Air murni bebas mineral anorganik.',
      brand: 'Cleo',
      category: 'Isi Ulang (Tukar)',
      image: 'assets/cleo.png',
      rating: '4.9 (470)',
      unit: 'Isi Ulang & Baru',
      price: 19000,
    ),
    _Product(
      id: 'vit',
      name: 'Vit 19L',
      description: 'Pilihan hemat dan terpercaya.',
      brand: 'Vit',
      category: 'Isi Ulang (Tukar)',
      image: 'assets/vit.png',
      rating: '4.8 (520)',
      unit: 'Refill Galon Resmi',
      price: 16000,
    ),
    _Product(
      id: 'amidis',
      name: 'Amidis 19L',
      description: 'Air demineralisasi murni pilihan.',
      brand: 'Amidis',
      category: 'Galon Baru',
      image: 'assets/amidis.png',
      rating: '4.9 (310)',
      unit: 'Bebas Mineral Berat',
      price: 24000,
    ),
  ];

  late List<_Product> products;

  @override
  void initState() {
    super.initState();
    products = List.from(_defaultProducts);
    _initScreenData();
  }

  Future<void> _initScreenData() async {
    await _loadAddressFromProfile();
    await _fetchProductsFromBackend();
    await _syncQuantitiesFromCartService();
  }

  Future<void> _loadAddressFromProfile() async {
    try {
      final result = await ProfileService.getProfile();
      if (!mounted) return;
      final data = (result['data'] ?? {}) as Map;
      final profileAddress = data['address']?.toString().trim() ?? '';
      setState(() {
        deliveryAddress = profileAddress.isNotEmpty
            ? profileAddress
            : 'Jalan Kelompok Asri No. 112';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          deliveryAddress = 'Jalan Kelompok Asri No. 112';
        });
      }
    }
  }

  String _matchProductIdFromCartItem(Map item) {
    final pid = item['productId']?.toString() ?? '';
    final cartName = (item['name'] ?? '').toString().toLowerCase();

    for (final p in products) {
      if (p.id == pid) return p.id;
    }
    for (final p in products) {
      final pName = p.name.toLowerCase();
      final pBrand = p.brand.toLowerCase();
      if (cartName == pName ||
          (pBrand.isNotEmpty && cartName.contains(pBrand))) {
        return p.id;
      }
    }
    return pid;
  }

  Future<void> _syncQuantitiesFromCartService() async {
    try {
      final res = await CartService.getCart();
      final List rawItems = res['items'] ?? [];
      final Map<String, int> syncedQty = {};
      final Map<String, String> syncedCartIds = {};

      for (final raw in rawItems) {
        final item = Map<String, dynamic>.from(raw as Map);
        final matchedId = _matchProductIdFromCartItem(item);
        final qty = (item['qty'] as num?)?.toInt() ?? 0;
        final cartId = item['id']?.toString() ?? '';
        if (matchedId.isNotEmpty && qty > 0) {
          syncedQty[matchedId] = (syncedQty[matchedId] ?? 0) + qty;
          if (cartId.isNotEmpty) {
            syncedCartIds[matchedId] = cartId;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        quantities
          ..clear()
          ..addAll(syncedQty);
        cartItemIds
          ..clear()
          ..addAll(syncedCartIds);
      });
    } catch (_) {}
  }

  Future<void> _fetchProductsFromBackend() async {
    setState(() => isLoadingProducts = true);
    try {
      final listData = await ProductService.getProducts();
      if (!mounted) return;
      if (listData.isNotEmpty) {
        setState(() {
          products = listData
              .map((item) => _Product.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Menggunakan katalog lokal: $e');
    } finally {
      if (mounted) {
        setState(() => isLoadingProducts = false);
      }
    }
  }

  Future<void> _goToCartScreen() async {
    if (totalItems == 0) {
      showMessage('Silakan pilih minimal 1 galon terlebih dahulu.');
      return;
    }

    final selectedCartItems = products
        .where((product) => (quantities[product.id] ?? 0) > 0)
        .map((product) => product.toCartMap(quantities[product.id]!))
        .toList();

    final cartPayload = {
      'address': deliveryAddress,
      'items': selectedCartItems,
      'totalItems': totalItems,
      'totalPrice': totalPrice,
    };

    setState(() => isSyncingCart = true);
    try {
      await ProductService.syncCart(cartPayload);
    } catch (e) {
      debugPrint('Sync keranjang ke backend dilewati: $e');
    } finally {
      if (mounted) {
        setState(() => isSyncingCart = false);
      }
    }

    if (!mounted) return;
    await Navigator.pushNamed(
      context,
      '/cart',
      arguments: cartPayload,
    );
    await _syncQuantitiesFromCartService();
    await _loadAddressFromProfile();
  }

  int get totalItems {
    return quantities.values.fold(0, (total, quantity) => total + quantity);
  }

  int get totalPrice {
    int total = 0;
    for (final product in products) {
      total += product.price * (quantities[product.id] ?? 0);
    }
    return total;
  }

  String formatPrice(int price) {
    final value = price.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < value.length; i++) {
      buffer.write(value[i]);
      final remaining = value.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }
    return 'Rp $buffer';
  }

  List<_Product> get filteredProducts {
    final keyword = searchController.text.toLowerCase().trim();
    return products.where((product) {
      final brandMatch =
          selectedBrand == 'Semua' || product.brand == selectedBrand;
      final categoryMatch = selectedCategory == 'Semua Galon' ||
          product.category == selectedCategory;
      final searchMatch = product.name.toLowerCase().contains(keyword) ||
          product.brand.toLowerCase().contains(keyword);
      return brandMatch && categoryMatch && searchMatch;
    }).toList();
  }

  Future<void> updateQuantity(_Product product, int change) async {
    final current = quantities[product.id] ?? 0;
    final next = current + change;

    setState(() {
      if (next <= 0) {
        quantities.remove(product.id);
      } else {
        quantities[product.id] = next;
      }
    });

    final existingCartId = cartItemIds[product.id];

    if (next <= 0) {
      if (existingCartId != null && existingCartId.isNotEmpty) {
        await CartService.removeItem(existingCartId);
        cartItemIds.remove(product.id);
      } else {
        final res = await CartService.getCart();
        final List items = res['items'] ?? [];
        for (final raw in items) {
          final item = Map<String, dynamic>.from(raw as Map);
          if (_matchProductIdFromCartItem(item) == product.id) {
            await CartService.removeItem(item['id'].toString());
          }
        }
      }
      return;
    }

    if (change > 0 && current == 0) {
      final res = await CartService.addToCart(
        productId: product.id,
        name: product.name,
        price: product.price,
        qty: next,
        image: product.image,
        variant: product.category,
      );
      final List items = res['items'] ?? [];
      for (final raw in items) {
        final item = Map<String, dynamic>.from(raw as Map);
        if (_matchProductIdFromCartItem(item) == product.id) {
          cartItemIds[product.id] = item['id'].toString();
        }
      }
    } else if (existingCartId != null && existingCartId.isNotEmpty) {
      await CartService.updateQty(itemId: existingCartId, qty: next);
    } else {
      await _syncQuantitiesFromCartService();
      final refreshedId = cartItemIds[product.id];
      if (refreshedId != null && refreshedId.isNotEmpty) {
        await CartService.updateQty(itemId: refreshedId, qty: next);
      } else {
        await CartService.addToCart(
          productId: product.id,
          name: product.name,
          price: product.price,
          qty: next,
          image: product.image,
          variant: product.category,
        );
      }
    }
  }

  void _editAddressDialog() {
    final controller = TextEditingController(text: deliveryAddress);
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Ubah Alamat Pengantaran',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Masukkan alamat lengkap...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updated = controller.text.trim();
                if (updated.isNotEmpty) {
                  setState(() {
                    deliveryAddress = updated;
                  });
                  final prof = await ProfileService.getProfile();
                  final data = (prof['data'] ?? {}) as Map;
                  await ProfileService.updateProfile(
                    name: data['name']?.toString() ?? 'Pengguna GalonKu',
                    phone: data['phone']?.toString() ?? '',
                    address: updated,
                    avatarBase64: data['avatar']?.toString() ?? '',
                  );
                }
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.asset(
                    'assets/login-galonku.png',
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.two_wheeler,
                        color: primaryBlue,
                        size: 20,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'GalonKu',
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _editAddressDialog,
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: primaryBlue,
                  size: 17,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kirim ke: $deliveryAddress',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF172337),
                    ),
                  ),
                ),
                const Text(
                  'Ubah',
                  style: TextStyle(
                    fontSize: 11,
                    color: primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(13, 5, 13, 10),
      child: Container(
        height: 43,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE5E9F1)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, size: 20, color: Colors.grey),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Cari Aqua, Le Minerale, Cleo, Club...',
                  hintStyle: TextStyle(fontSize: 11),
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ),
            if (searchController.text.isNotEmpty)
              InkWell(
                onTap: () {
                  searchController.clear();
                  setState(() {});
                },
                child: const Icon(Icons.close, size: 18),
              ),
            const SizedBox(width: 6),
            InkWell(
              onTap: _fetchProductsFromBackend,
              child: const Icon(Icons.tune, size: 19, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBrandFilter() {
    const brands = [
      'Semua',
      'Aqua',
      'Vit',
      'Cleo',
      'Le Minerale',
      'Amidis',
    ];

    return Container(
      color: Colors.white,
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: brands.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final brand = brands[index];
          final selected = selectedBrand == brand;

          return Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => setState(() => selectedBrand = brand),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selected ? primaryBlue : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color:
                        selected ? primaryBlue : const Color(0xFFE7EAF0),
                  ),
                ),
                child: Text(
                  brand,
                  style: TextStyle(
                    fontSize: 10,
                    color: selected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildCategoryFilter() {
    const categories = [
      'Semua Galon',
      'Isi Ulang (Tukar)',
      'Galon Baru',
    ];

    return Container(
      height: 43,
      color: Colors.white,
      child: Row(
        children: categories.map((category) {
          final selected = selectedCategory == category;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => selectedCategory = category),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          category,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            color: selected
                                ? primaryBlue
                                : const Color(0xFF657084),
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    height: 2,
                    width: 55,
                    color: selected ? primaryBlue : Colors.transparent,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildHygieneBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 7),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F5FC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFB8EDFA),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: Color(0xFF0086A6),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jaminan Higienis & Tersegel',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 3),
                Text(
                  'Semua galon dicuci steril & tutup segel ganda resmi.',
                  style: TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProductCard(_Product product) {
    final quantity = quantities[product.id] ?? 0;
    return ProductCard(
      product: product,
      quantity: quantity,
      onQuantityChanged: (change) => updateQuantity(product, change),
    );
  }

  Widget buildCartBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 14,
                      color: primaryBlue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$totalItems Galon Terpilih',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                Text(
                  formatPrice(totalPrice),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 38,
            child: ElevatedButton(
              onPressed: isSyncingCart ? null : _goToCartScreen,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    isSyncingCart ? 'Memuat...' : 'Lihat Keranjang',
                    style: const TextStyle(fontSize: 10),
                  ),
                  const SizedBox(width: 7),
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: Colors.white,
                    child: Text(
                      '$totalItems',
                      style: const TextStyle(
                        color: primaryBlue,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBottomNavigation() {
    const labels = ['Beranda', 'Produk', 'Riwayat', 'Profil'];
    const icons = [
      Icons.home_outlined,
      Icons.storefront_outlined,
      Icons.receipt_long_outlined,
      Icons.person_outline,
    ];
    const routes = ['/dashboard', '/products', '/history', '/profile'];

    return Container(
      height: 55,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE6E9F0))),
      ),
      child: Row(
        children: List.generate(4, (index) {
          final active = selectedBottomIndex == index;
          return Expanded(
            child: InkWell(
              onTap: () {
                if (index == selectedBottomIndex) return;
                setState(() => selectedBottomIndex = index);
                Navigator.pushReplacementNamed(context, routes[index]);
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icons[index],
                    size: 19,
                    color: active ? primaryBlue : Colors.black54,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    labels[index],
                    style: TextStyle(
                      fontSize: 9,
                      color: active ? primaryBlue : Colors.black54,
                      fontWeight:
                          active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = filteredProducts;

    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            buildHeader(),
            buildSearchBar(),
            buildBrandFilter(),
            buildCategoryFilter(),
            if (isLoadingProducts)
              const LinearProgressIndicator(minHeight: 2, color: primaryBlue),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await _loadAddressFromProfile();
                  await _fetchProductsFromBackend();
                  await _syncQuantitiesFromCartService();
                },
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    buildHygieneBanner(),
                    if (visibleProducts.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(35),
                        child: Center(
                          child: Text(
                            'Produk tidak ditemukan',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ),
                      )
                    else
                      ...visibleProducts.map(
                        (product) => buildProductCard(product),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            buildCartBar(),
            buildBottomNavigation(),
          ],
        ),
      ),
    );
  }
}