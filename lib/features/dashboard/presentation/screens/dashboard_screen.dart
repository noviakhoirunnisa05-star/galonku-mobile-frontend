import 'package:flutter/material.dart';
import '../../../../core/api/dashboard_service.dart';
import '../../models/dashboard_model.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color _primaryBlue = Color(0xFF0B4FD6);
  static const Color _bgColor = Color(0xFFF6F8FC);

  final DashboardService _dashboardService = DashboardService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _aiController = TextEditingController();

  int _selectedCategoryIndex = 0;
  final int _selectedNavIndex = 0;
  String _searchQuery = '';

  List<ProductModel> _latestProducts = [];
  final Map<int, int> _cartItems = {};

  final List<String> _categories = [
    'Semua',
    'Isi Ulang (Refill)',
    'Galon Baru',
    'Air Mineral',
  ];

  late Future<List<ProductModel>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = _loadAndCacheProducts();
  }

  Future<List<ProductModel>> _loadAndCacheProducts() async {
    final products = await _dashboardService.fetchProducts();
    if (mounted) {
      setState(() {
        _latestProducts = products;
      });
    }
    return products;
  }

  void _reloadProducts() {
    setState(() {
      _productsFuture = _loadAndCacheProducts();
    });
  }

  void _navigateSafely(String routeName, {Object? arguments}) {
    try {
      Navigator.pushNamed(context, routeName, arguments: arguments);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Rute $routeName belum terdaftar di main.dart'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  int get _totalCartQty {
    int total = 0;
    for (final qty in _cartItems.values) {
      total += qty;
    }
    return total;
  }

  int get _totalCartPrice {
    int total = 0;
    for (final entry in _cartItems.entries) {
      final product = _findProductById(entry.key);
      if (product != null) {
        total += product.price * entry.value;
      }
    }
    return total;
  }

  ProductModel? _findProductById(int id) {
    for (final p in _latestProducts) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _addToCart(ProductModel item, {int qty = 1}) {
    if (item.stock <= 0) return;
    final currentQty = _cartItems[item.id] ?? 0;
    if (currentQty + qty > item.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stok ${item.name} tersisa ${item.stock}'),
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    setState(() {
      _cartItems[item.id] = currentQty + qty;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('+$qty ${item.name} masuk ke keranjang'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _updateCartQty(ProductModel item, int delta) {
    final currentQty = _cartItems[item.id] ?? 0;
    final nextQty = currentQty + delta;
    if (nextQty > item.stock) return;

    setState(() {
      if (nextQty <= 0) {
        _cartItems.remove(item.id);
      } else {
        _cartItems[item.id] = nextQty;
      }
    });
  }

  void _openChatbot({String? initialPrompt}) {
    _navigateSafely('/chatbot', arguments: initialPrompt);
  }

  void _openCartSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final entries = _cartItems.entries
                .where((e) => e.value > 0 && _findProductById(e.key) != null)
                .toList();

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Keranjang Pesanan',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '$_totalCartQty item',
                        style: const TextStyle(
                          color: _primaryBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (entries.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('Keranjang masih kosong')),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: entries.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (_, idx) {
                          final product = _findProductById(entries[idx].key)!;
                          final qty = entries[idx].value;
                          return Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      _formatRupiah(product.price * qty),
                                      style: const TextStyle(
                                        color: _primaryBlue,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () {
                                  _updateCartQty(product, -1);
                                  setSheetState(() {});
                                },
                              ),
                              Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () {
                                  _updateCartQty(product, 1);
                                  setSheetState(() {});
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total', style: TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        _formatRupiah(_totalCartPrice),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: entries.isEmpty
                          ? null
                          : () {
                              Navigator.pop(sheetContext);
                              _navigateSafely('/checkout');
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text(
                        'Lanjut Pesan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  bool _matchesCategory(ProductModel item, int categoryIndex) {
    final lower = item.name.toLowerCase();
    switch (categoryIndex) {
      case 1:
        return lower.contains('aqua') ||
            lower.contains('cleo') ||
            lower.contains('vit') ||
            lower.contains('amidis') ||
            lower.contains('amdis') ||
            lower.contains('refill') ||
            lower.contains('isi ulang') ||
            lower.contains('19l');
      case 2:
        return lower.contains('le minerale') ||
            lower.contains('leminerale') ||
            lower.contains('15l') ||
            lower.contains('baru');
      case 3:
        return lower.contains('aqua') ||
            lower.contains('cleo') ||
            lower.contains('le minerale') ||
            lower.contains('leminerale') ||
            lower.contains('vit') ||
            lower.contains('amidis') ||
            lower.contains('amdis') ||
            lower.contains('air');
      case 0:
      default:
        return true;
    }
  }

  String _formatRupiah(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buffer.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) buffer.write('.');
    }
    return 'Rp ${buffer.toString().split('').reversed.join()}';
  }

  String? _volumeLabel(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('15l') || lower.contains('15 l')) return '15L';
    if (lower.contains('19l') || lower.contains('19 l')) return '19L';
    return null;
  }

  String _badgeLabel(ProductModel item) {
    if (item.stock <= 0) return 'Habis';
    final lower = item.name.toLowerCase();
    if (lower.contains('le minerale') || lower.contains('leminerale')) {
      return 'Segel Pabrik';
    }
    if (lower.contains('amidis') || lower.contains('amdis')) return 'Bebas BPA';
    if (lower.contains('vit')) return 'Higienis';
    return '• Tersedia';
  }

  String _subtitleLabel(ProductModel item) {
    final lower = item.name.toLowerCase();
    if (lower.contains('le minerale') || lower.contains('leminerale')) {
      return 'Galon Sekali Pakai';
    }
    if (lower.contains('amidis') || lower.contains('amdis')) {
      return 'Air Murni Oksigen • Stok ${item.stock}';
    }
    return 'Refill Air Alami • Stok ${item.stock}';
  }

  String? _localAssetPath(String productName) {
    final lower = productName.toLowerCase();
    if (lower.contains('aqua')) return 'assets/aqua.png';
    if (lower.contains('cleo')) return 'assets/cleo.png';
    if (lower.contains('le minerale') || lower.contains('leminerale')) {
      return 'assets/leminerale.png';
    }
    if (lower.contains('vit')) return 'assets/vit.png';
    if (lower.contains('amidis') || lower.contains('amdis')) {
      return 'assets/amidis.png';
    }
    return null;
  }

  Widget _buildBrandLogoImage({double size = 44, BoxFit fit = BoxFit.cover}) {
    return Image.asset(
      'assets/login-galonku.png',
      width: size,
      height: size,
      fit: fit,
      errorBuilder: (_, _, _) => Icon(
        Icons.two_wheeler,
        color: _primaryBlue,
        size: size * 0.6,
      ),
    );
  }

  Widget _buildProductFallbackImage(String productName) {
    final assetPath = _localAssetPath(productName);
    if (assetPath != null) {
      return Image.asset(
        assetPath,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        errorBuilder: (_, _, _) => const Icon(
          Icons.water_drop,
          size: 46,
          color: _primaryBlue,
        ),
      );
    }
    return const Icon(Icons.water_drop, size: 46, color: _primaryBlue);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _aiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _reloadProducts();
            await _productsFuture;
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopHeader(),
                _buildBlueSearchSection(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAboutCard(),
                      const SizedBox(height: 14),
                      _buildAiAssistantCard(),
                      const SizedBox(height: 20),
                      _buildCategorySection(),
                      const SizedBox(height: 20),
                      _buildPopularHeader(),
                      const SizedBox(height: 12),
                      _buildProductGrid(),
                      const SizedBox(height: 16),
                      _buildActiveOrderBanner(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEAF1FF),
              border: Border.all(color: const Color(0xFFDBEAFE), width: 1.5),
            ),
            child: ClipOval(
              child: _buildBrandLogoImage(size: 44, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'GalonKu',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _primaryBlue,
            ),
          ),
          const Spacer(),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _navigateSafely('/profile'),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'Profil',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(width: 8),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(0xFFDBEAFE),
                      child: Icon(Icons.person, size: 18, color: _primaryBlue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlueSearchSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: const BoxDecoration(
        color: _primaryBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _searchQuery = value.trim().toLowerCase());
                },
                decoration: const InputDecoration(
                  hintText: 'Cari galon air mineral...',
                  hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: Color(0xFF64748B)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined, color: _primaryBlue),
                  onPressed: _openCartSheet,
                ),
              ),
              if (_totalCartQty > 0)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: _primaryBlue,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                    child: Center(
                      child: Text(
                        '$_totalCartQty',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified, size: 15, color: _primaryBlue),
                    SizedBox(width: 4),
                    Text(
                      'TENTANG GALONKU',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _primaryBlue,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  'Layanan Pesan Antar & Isi Ulang Galon Resmi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Langsung ke rumah Anda. Higienis, terpercaya, dan praktis tanpa repot angkat galon.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF1F5F9),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
            ),
            child: ClipOval(
              child: _buildBrandLogoImage(size: 84, fit: BoxFit.cover),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiAssistantCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.smart_toy_outlined, color: _primaryBlue, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GalonKu AI',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    Text(
                      'Asisten Cerdas Pesan Air • Ketuk Buka AI',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Material(
                color: const Color(0xFFEAF1FF),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openChatbot(),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      '✦ Buka AI',
                      style: TextStyle(
                        color: _primaryBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '👋 Mau pesan galon apa hari ini? Ketik pesan atau pilih cepat di bawah:',
              style: TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickChip('💧 Pesan 2 Aqua 19L'),
                const SizedBox(width: 8),
                _buildQuickChip('⚡ Refill Kilat'),
                const SizedBox(width: 8),
                _buildQuickChip('♻ Tukar Kosong'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: _aiController,
                    onSubmitted: (val) {
                      final text = val.trim();
                      _aiController.clear();
                      _openChatbot(initialPrompt: text.isEmpty ? null : text);
                    },
                    decoration: const InputDecoration(
                      hintText: 'Tanya AI atau ketik pesanan galonmu...',
                      hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _primaryBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white, size: 18),
                  onPressed: () {
                    final text = _aiController.text.trim();
                    _aiController.clear();
                    _openChatbot(initialPrompt: text.isEmpty ? null : text);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String label) {
    return OutlinedButton(
      onPressed: () {
        if (_latestProducts.isNotEmpty) {
          _addToCart(_latestProducts.first, qty: label.contains('2') ? 2 : 1);
        } else {
          _openChatbot(initialPrompt: label);
        }
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF1E293B),
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        visualDensity: VisualDensity.compact,
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Kategori Air',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _navigateSafely('/products'),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'Lihat Semua',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _primaryBlue),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_categories.length, (index) {
              final selected = _selectedCategoryIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_categories[index]),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategoryIndex = index),
                  selectedColor: _primaryBlue,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: selected ? _primaryBlue : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildPopularHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Paling Sering Dipesan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            ),
            SizedBox(height: 2),
            Text(
              'Siap kirim ekspres dalam 30 menit',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF1FF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            '⚡ Kilat',
            style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildProductGrid() {
    return FutureBuilder<List<ProductModel>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              children: [
                Text('Gagal memuat produk: ${snapshot.error}', textAlign: TextAlign.center),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _reloadProducts,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          );
        }

        final allItems = snapshot.data ?? [];
        final items = allItems.where((item) {
          final matchCategory = _matchesCategory(item, _selectedCategoryIndex);
          final matchQuery =
              _searchQuery.isEmpty || item.name.toLowerCase().contains(_searchQuery);
          return matchCategory && matchQuery;
        }).toList();

        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('Produk tidak ditemukan pada kategori ini')),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.58,
          ),
          itemBuilder: (context, index) => _buildProductCard(items[index]),
        );
      },
    );
  }

  Widget _buildProductCard(ProductModel item) {
    final String? imageUrl = item.imageUrl;
    final String? volume = _volumeLabel(item.name);
    final int qtyInCart = _cartItems[item.id] ?? 0;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _badgeLabel(item),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _primaryBlue,
                  ),
                ),
              ),
              const Icon(Icons.favorite_border, size: 18, color: Color(0xFF94A3B8)),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 110,
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: (imageUrl != null && imageUrl.isNotEmpty)
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.contain,
                              alignment: Alignment.center,
                              errorBuilder: (_, _, _) =>
                                  _buildProductFallbackImage(item.name),
                            )
                          : _buildProductFallbackImage(item.name),
                    ),
                  ),
                  if (volume != null)
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          volume,
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          Text(
            _subtitleLabel(item),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
          ),
          const Spacer(),
          Text(
            _formatRupiah(item.price),
            style: const TextStyle(
              color: _primaryBlue,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton(
              onPressed: item.stock > 0 ? () => _addToCart(item) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: Text(
                qtyInCart > 0 ? '+ Tambah ($qtyInCart)' : '+ Tambah',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.local_shipping_outlined, color: _primaryBlue),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PESANAN AKTIF #GK-8821',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _primaryBlue,
                  ),
                ),
                Text(
                  'Kurir Budi sedang menuju lokasi',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _navigateSafely('/tracking'),
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFEAF1FF),
              foregroundColor: _primaryBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Lacak', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _selectedNavIndex,
      onTap: (index) {
        if (index == 0) return;
        if (index == 1) {
          _navigateSafely('/products');
        } else if (index == 2) {
          _navigateSafely('/history');
        } else if (index == 3) {
          _navigateSafely('/profile');
        }
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: _primaryBlue,
      unselectedItemColor: const Color(0xFF64748B),
      selectedFontSize: 11.5,
      unselectedFontSize: 11.5,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.water_drop), label: 'Beranda'),
        BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Produk'),
        BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Riwayat'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profil'),
      ],
    );
  }
}