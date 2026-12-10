import 'package:flutter/material.dart';
import '../../../../core/api/api_config.dart';
import '../../../../core/api/order_service.dart';
import '../../../../core/api/cart_service.dart';
import '../../../order_tracking/presentation/screens/order_tracking_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  String _selectedTab = 'Semua';
  int _selectedNavIndex = 2;
  String _userName = 'Rosi';
  bool _isLoading = true;

  final List _defaultOrders = [
    {
      'date': 'Hari Ini',
      'orderId': '#GK-882190',
      'rawId': 882190,
      'status': 'SEDANG DIANTAR',
      'category': 'Dalam Proses',
      'isOngoing': true,
      'items': [
        {
          'productId': '1',
          'image': 'assets/images/Aqua.png',
          'name': 'Aqua Galon Isi Ulang 19L',
          'desc': 'Isi ulang higienis sterilisasi',
          'price': 'Rp 40.000',
          'unitPrice': 20000,
          'qtyInt': 2,
          'qty': '2x',
        },
        {
          'productId': '2',
          'image': 'assets/images/leminerale.png',
          'name': 'Le Minerale 15L',
          'desc': 'Galon sekali pakai higienis',
          'price': 'Rp 22.000',
          'unitPrice': 22000,
          'qtyInt': 1,
          'qty': '1x',
        },
      ],
      'totalLabel': 'Total Pesanan (3 Galon)',
      'totalPrice': 'Rp 68.000',
    },
    {
      'date': '03 Okt 2026',
      'orderId': '#GK-871032',
      'rawId': 871032,
      'status': 'SELESAI',
      'category': 'Selesai',
      'isOngoing': false,
      'items': [
        {
          'productId': '1',
          'image': 'assets/images/Aqua.png',
          'name': 'Aqua Galon Isi Ulang 19L',
          'desc': 'Diterima oleh Pak Rahmat (Satpam)',
          'price': 'Rp 40.000',
          'unitPrice': 20000,
          'qtyInt': 2,
          'qty': '2x',
        },
      ],
      'totalLabel': 'Total Belanja',
      'totalPrice': 'Rp 40.000',
    },
    {
      'date': '25 Sep 2026',
      'orderId': '#GK-859421',
      'rawId': 859421,
      'status': 'SELESAI',
      'category': 'Selesai',
      'isOngoing': false,
      'items': [
        {
          'productId': '2',
          'image': 'assets/images/leminerale.png',
          'name': 'Le Minerale 15L',
          'desc': 'Diterima langsung di depan pintu',
          'price': 'Rp 22.000',
          'unitPrice': 22000,
          'qtyInt': 1,
          'qty': '1x',
        },
      ],
      'totalLabel': 'Total Belanja',
      'totalPrice': 'Rp 22.000',
    },
  ];

  List _orders = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = await ApiConfig.getUser();
    final fetched = await OrderService.getOrders();

    final List mappedFromApi = fetched.map((raw) {
      final statusRaw = (raw['status'] ?? 'DIPROSES').toString().toUpperCase();
      final isDone = statusRaw == 'SELESAI' || statusRaw == 'COMPLETED' || statusRaw == 'DELIVERED';
      final isCancelled = statusRaw == 'DIBATALKAN' || statusRaw == 'CANCELLED';
      final rawItems = (raw['items'] is List) ? raw['items'] as List : [];

      final mappedItems = rawItems.isEmpty
          ? [
              {
                'productId': '1',
                'image': 'assets/images/Aqua.png',
                'name': 'Galon Air Mineral 19L',
                'desc': 'Pesanan GalonKu Resmi',
                'price': 'Rp ${_formatPrice((raw['total_amount'] ?? raw['totalAmount'] ?? 25000) as num)}',
                'unitPrice': 20000,
                'qtyInt': 1,
                'qty': '1x',
              }
            ]
          : rawItems.map((it) {
              final qty = (it['quantity'] ?? it['qty'] ?? 1) as num;
              final price = (it['price'] ?? 20000) as num;
              return {
                'productId': (it['productId'] ?? '1').toString(),
                'image': 'assets/images/Aqua.png',
                'name': (it['title'] ?? it['name'] ?? 'Galon Air Mineral 19L').toString(),
                'desc': 'Isi ulang higienis sterilisasi',
                'price': 'Rp ${_formatPrice(price * qty)}',
                'unitPrice': price.toInt(),
                'qtyInt': qty.toInt(),
                'qty': '${qty.toInt()}x',
              };
            }).toList();

      final totalNum = (raw['total_amount'] ?? raw['totalAmount'] ?? 45000) as num;
      final idStr = (raw['id'] ?? raw['orderId'] ?? '882190').toString();

      return {
        'date': 'Terbaru',
        'orderId': idStr.startsWith('#') || idStr.startsWith('ORD') ? idStr : '#GK-$idStr',
        'rawId': int.tryParse(idStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1,
        'status': isDone
            ? 'SELESAI'
            : (isCancelled ? 'DIBATALKAN' : 'SEDANG DIANTAR'),
        'category': isDone
            ? 'Selesai'
            : (isCancelled ? 'Dibatalkan' : 'Dalam Proses'),
        'isOngoing': !isDone && !isCancelled,
        'items': mappedItems,
        'totalLabel': 'Total Pesanan',
        'totalPrice': 'Rp ${_formatPrice(totalNum)}',
      };
    }).toList();

    if (!mounted) return;
    setState(() {
      if (user != null && (user['name'] ?? '').toString().isNotEmpty) {
        _userName = user['name'].toString().split(' ').first;
      }
      _orders = [...mappedFromApi, ..._defaultOrders];
      _isLoading = false;
    });
  }

  String _formatPrice(num amount) {
    return amount.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  void _openOrderDetailModal(Map order) {
    final List items = order['items'] ?? [];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Detail Pesanan ${order['orderId']}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order['status'],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0057D9),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...items.map((item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.water_drop, color: Color(0xFF0057D9)),
                  title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                  subtitle: Text('${item['qty']} • ${item['desc']}', style: const TextStyle(fontSize: 12)),
                  trailing: Text(item['price'], style: const TextStyle(fontWeight: FontWeight.bold)),
                )),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Pembayaran', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  order['totalPrice'],
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0057D9)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (order['isOngoing'] == true)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0057D9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderTrackingScreen(orderId: order['rawId'] as int?),
                      ),
                    );
                  },
                  icon: const Icon(Icons.two_wheeler, color: Colors.white, size: 18),
                  label: const Text('Lacak Kurir Sekarang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _reorderItems(Map order) async {
    final List items = order['items'] ?? [];
    for (var item in items) {
      await CartService.addToCart(
        productId: (item['productId'] ?? '1').toString(),
        name: item['name'].toString(),
        price: (item['unitPrice'] as num?)?.toInt() ?? 20000,
        qty: (item['qtyInt'] as num?)?.toInt() ?? 1,
        image: item['image']?.toString(),
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Produk ditambahkan kembali ke keranjang!'),
        backgroundColor: Color(0xFF0057D9),
      ),
    );
    Navigator.pushNamed(context, '/cart');
  }

  @override
  Widget build(BuildContext context) {
    final filteredOrders = _selectedTab == 'Semua'
        ? _orders
        : _orders.where((o) => o['category'] == _selectedTab).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFF),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(
                          'assets/images/kurir_galon.png',
                          width: 26,
                          height: 26,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.water_drop,
                            color: Color(0xFF0057D9),
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'GalonKu',
                        style: TextStyle(
                          color: Color(0xFF0057D9),
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _userName,
                        style: const TextStyle(
                          color: Color(0xFF1F2937),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.pushReplacementNamed(context, '/profile'),
                        child: const CircleAvatar(
                          radius: 15,
                          backgroundColor: Color(0xFFDBEAFE),
                          child: Icon(
                            Icons.person,
                            size: 18,
                            color: Color(0xFF0057D9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  color: const Color(0xFFFAFBFF),
                  padding: const EdgeInsets.fromLTRB(16, 12, 0, 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        'Semua',
                        'Dalam Proses',
                        'Selesai',
                        'Dibatalkan',
                      ].map((tab) {
                        final isSelected = _selectedTab == tab;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedTab = tab),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF0057D9)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF0057D9)
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Text(
                                tab,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF374151),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        size: 16,
                        color: Color(0xFF0057D9),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Riwayat & Status Pengiriman',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${filteredOrders.length} Pesanan',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filteredOrders.isEmpty
                          ? const Center(
                              child: Text(
                                'Belum ada pesanan pada kategori ini',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                              itemCount: filteredOrders.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                return _buildOrderCard(filteredOrders[index]);
                              },
                            ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                  ),
                  child: BottomNavigationBar(
                    currentIndex: _selectedNavIndex,
                    onTap: (index) {
                      setState(() => _selectedNavIndex = index);
                      const routes = ['/dashboard', '/products', '/history', '/profile'];
                      if (index != 2) {
                        Navigator.pushReplacementNamed(context, routes[index]);
                      }
                    },
                    type: BottomNavigationBarType.fixed,
                    backgroundColor: Colors.white,
                    selectedItemColor: const Color(0xFF0057D9),
                    unselectedItemColor: const Color(0xFF6B7280),
                    selectedFontSize: 11,
                    unselectedFontSize: 11,
                    elevation: 0,
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.water_drop_outlined),
                        activeIcon: Icon(Icons.water_drop),
                        label: 'Beranda',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.storefront_outlined),
                        activeIcon: Icon(Icons.storefront),
                        label: 'Produk',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.receipt_long_outlined),
                        activeIcon: Icon(Icons.receipt_long),
                        label: 'Riwayat',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.person_outline),
                        activeIcon: Icon(Icons.person),
                        label: 'Profil',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(Map order) {
    final bool isOngoing = order['isOngoing'] == true;
    final List items = order['items'] ?? [];

    return InkWell(
      onTap: () => _openOrderDetailModal(order),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          order['date'],
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order['orderId'],
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isOngoing
                        ? const Color(0xFFE0F2FE)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isOngoing
                            ? Icons.circle
                            : Icons.check_circle_outline_rounded,
                        size: isOngoing ? 8 : 13,
                        color: isOngoing
                            ? const Color(0xFF0057D9)
                            : const Color(0xFF15803D),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        order['status'],
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: isOngoing
                              ? const Color(0xFF0057D9)
                              : const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: List.generate(items.length, (idx) {
                  final item = items[idx];
                  return Padding(
                    padding: EdgeInsets.only(bottom: idx == items.length - 1 ? 0 : 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Image.asset(
                            item['image'],
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.water_drop,
                              color: Color(0xFF0057D9),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['name'],
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item['desc'],
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['price'],
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          item['qty'],
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0057D9),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            if (isOngoing) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order['totalLabel'],
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order['totalPrice'],
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0057D9),
                        ),
                      ),
                    ],
                  ),
                  const Row(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 14,
                        color: Color(0xFF15803D),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Bebas Ongkir',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: OutlinedButton.icon(
                        onPressed: () => _openOrderDetailModal(order),
                        icon: const Icon(
                          Icons.receipt_outlined,
                          size: 17,
                          color: Color(0xFF1F2937),
                        ),
                        label: const Text(
                          'Detail',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderTrackingScreen(orderId: order['rawId'] as int?),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.two_wheeler_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Lacak Kurir',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0057D9),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order['totalLabel'],
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order['totalPrice'],
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton.icon(
                      onPressed: () => _reorderItems(order),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Pesan Lagi',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0057D9),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}