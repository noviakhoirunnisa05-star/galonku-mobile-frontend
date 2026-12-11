import 'package:flutter/material.dart';
import '../../../../core/api/cart_service.dart';
import '../../../../core/api/profile_service.dart';
import '../../../delivery/presentation/screens/delivery_method_screen.dart';

class CartItem {
  final String id;
  final String productId;
  final String title;
  final String subtitle;
  final int unitPrice;
  final String imagePath;
  final String badgeText;
  int quantity;
  bool isSelected;

  CartItem({
    required this.id,
    required this.productId,
    required this.title,
    required this.subtitle,
    required this.unitPrice,
    required this.imagePath,
    required this.badgeText,
    this.quantity = 1,
    this.isSelected = true,
  });

  int get totalPrice => unitPrice * quantity;

  Map toMap() => {
        'id': id,
        'productId': productId,
        'title': title,
        'subtitle': subtitle,
        'unitPrice': unitPrice,
        'imagePath': imagePath,
        'badgeText': badgeText,
        'quantity': quantity,
        'totalPrice': totalPrice,
      };
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const Color primaryBlue = Color(0xFF0061D5);
  static const Color lightBgColor = Color(0xFFF8FAFF);

  List<CartItem> _cartItems = [];
  bool _isLoading = true;

  String _addressTitle = 'Alamat Utama';
  String _addressDetail = 'Jalan Kelompok Asri No. 112';
  String _deliveryMethod = 'Drop Off (Diantar Kurir)';
  String _deliveryDesc = 'Kurir antar langsung ke depan pintu hunian Anda';
  int _shippingFee = 0;

  @override
  void initState() {
    super.initState();
    _initCartAndAddress();
  }

  Future<void> _initCartAndAddress() async {
    await _loadAddressFromProfile();
    await _loadCartFromService();
  }

  Future<void> _loadAddressFromProfile() async {
    try {
      final result = await ProfileService.getProfile();
      if (!mounted) return;
      final data = (result['data'] ?? {}) as Map;
      final userName = data['name']?.toString().trim() ?? 'Alamat Utama';
      final userPhone = data['phone']?.toString().trim() ?? '';
      final fullAddress = data['address']?.toString().trim() ?? '';

      if (fullAddress.isNotEmpty) {
        setState(() {
          _addressTitle =
              userPhone.isNotEmpty ? '$userName • $userPhone' : userName;
          _addressDetail = fullAddress;
        });
      }
    } catch (_) {}
  }

  String _resolveAssetImage(String title, String? rawImage) {
    final lower = title.toLowerCase();
    if (lower.contains('amidis') || lower.contains('amdis')) {
      return 'assets/amidis.png';
    }
    if (lower.contains('le minerale') || lower.contains('leminerale')) {
      return 'assets/leminerale.png';
    }
    if (lower.contains('cleo')) {
      return 'assets/cleo.png';
    }
    if (lower.contains('vit')) {
      return 'assets/vit.png';
    }
    if (lower.contains('aqua')) {
      return 'assets/aqua.png';
    }
    if (rawImage != null &&
        rawImage.trim().isNotEmpty &&
        !rawImage.contains('assets/images/')) {
      return rawImage;
    }
    return 'assets/aqua.png';
  }

  Future<void> _loadCartFromService() async {
    final res = await CartService.getCart();
    final List rawItems = res['items'] ?? [];
    _mapServiceItems(rawItems);
  }

  void _mapServiceItems(List rawItems) {
    setState(() {
      _cartItems = rawItems.map((item) {
        final name = item['name']?.toString() ?? 'Galon Air 19L';
        return CartItem(
          id: item['id']?.toString() ?? '1',
          productId: item['productId']?.toString() ?? '1',
          title: name,
          subtitle:
              item['variant']?.toString() ?? 'Refill / Tukar Galon Kosong',
          unitPrice: (item['price'] as num?)?.toInt() ?? 20000,
          imagePath: _resolveAssetImage(name, item['image']?.toString()),
          badgeText: name.contains('15L') ? '15L' : '19L',
          quantity: (item['qty'] as num?)?.toInt() ?? 1,
          isSelected: item['selected'] ?? true,
        );
      }).toList();
      _isLoading = false;
    });
  }

  List<CartItem> get _selectedItems =>
      _cartItems.where((e) => e.isSelected).toList();
  int get _subtotalPrice =>
      _selectedItems.fold(0, (sum, item) => sum + item.totalPrice);
  int get _totalPrice => _subtotalPrice + _shippingFee;
  int get _totalGalonCount =>
      _selectedItems.fold(0, (sum, item) => sum + item.quantity);
  bool get _isAllSelected =>
      _cartItems.isNotEmpty && _cartItems.every((e) => e.isSelected);

  void _showNotification(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryBlue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      final bool checkVal = value ?? false;
      for (var item in _cartItems) {
        item.isSelected = checkVal;
      }
    });
  }

  Future<void> _deleteSelectedItems() async {
    if (_selectedItems.isEmpty) {
      _showNotification('Tidak ada produk yang dipilih', isError: true);
      return;
    }
    for (var item in _selectedItems) {
      await CartService.removeItem(item.id);
    }
    setState(() {
      _cartItems.removeWhere((item) => item.isSelected);
    });
    _showNotification('Item berhasil dihapus dari keranjang');
  }

  Future<void> _removeItemAt(int index) async {
    final targetId = _cartItems[index].id;
    await CartService.removeItem(targetId);
    setState(() {
      _cartItems.removeAt(index);
    });
    _showNotification('Produk berhasil dihapus');
  }

  void _showEditAddressDialog() {
    final titleCtrl = TextEditingController(text: _addressTitle);
    final detailCtrl = TextEditingController(text: _addressDetail);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Alamat Pengantaran',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nama Penerima / Tempat',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: detailCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Alamat Lengkap', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
            onPressed: () async {
              final newTitle = titleCtrl.text.trim().isEmpty
                  ? _addressTitle
                  : titleCtrl.text.trim();
              final newDetail = detailCtrl.text.trim().isEmpty
                  ? _addressDetail
                  : detailCtrl.text.trim();
              setState(() {
                _addressTitle = newTitle;
                _addressDetail = newDetail;
              });
              final prof = await ProfileService.getProfile();
              final data = (prof['data'] ?? {}) as Map;
              await ProfileService.updateProfile(
                name: data['name']?.toString() ?? 'Pengguna GalonKu',
                phone: data['phone']?.toString() ?? '',
                address: newDetail,
                avatarBase64: data['avatar']?.toString() ?? '',
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _showNotification('Alamat pengantaran diperbarui');
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _openDeliveryMethodScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeliveryMethodScreen(
          initialAddress: _addressDetail,
          subtotal: _subtotalPrice,
        ),
      ),
    );

    if (result is Map && mounted) {
      setState(() {
        final title = result['title']?.toString() ?? _deliveryMethod;
        final fee = (result['shippingFee'] as num?)?.toInt() ?? 0;
        final eta = result['etaLabel']?.toString() ?? '';
        final depot = result['depotInfo']?.toString() ?? '';
        final newAddr = result['address']?.toString() ?? '';

        _deliveryMethod = title;
        _shippingFee = fee;

        if (title.toLowerCase().contains('pick')) {
          _deliveryDesc = depot.isNotEmpty
              ? 'Ambil langsung di $depot ($eta)'
              : 'Ambil langsung di depot resmi GalonKu tanpa ongkir';
        } else {
          _deliveryDesc = eta.isNotEmpty
              ? 'Kurir antar langsung ke depan pintu hunian Anda ($eta)'
              : 'Kurir antar langsung ke depan pintu hunian Anda';
        }

        if (newAddr.isNotEmpty) {
          _addressDetail = newAddr;
        }
      });

      _showNotification('Metode pengiriman: $_deliveryMethod');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        centerTitle: true,
        title: const Text(
          'Keranjang Galonku',
          style: TextStyle(
              color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.black54),
            onPressed: () =>
                _showNotification('Pilih produk galon lalu klik Lanjut Bayar'),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAddressCard(),
                          const SizedBox(height: 16),
                          _buildSelectAllHeader(),
                          const SizedBox(height: 12),
                          if (_cartItems.isEmpty)
                            _buildEmptyCartView()
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _cartItems.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) =>
                                  _buildCartTile(index),
                            ),
                          const SizedBox(height: 16),
                          _buildDeliveryMethodCard(),
                          const SizedBox(height: 16),
                          _buildPaymentSummaryCard(),
                          const SizedBox(height: 16),
                          _buildQualityBanner(),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  _buildBottomActionBar(context),
                ],
              ),
      ),
    );
  }

  Widget _buildAddressCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.04),
              blurRadius: 8,
              offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      color: primaryBlue, size: 18),
                  SizedBox(width: 6),
                  Text('ALAMAT PENGANTARAN',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                          letterSpacing: 0.5)),
                ],
              ),
              InkWell(
                onTap: _showEditAddressDialog,
                child: const Text('Ubah',
                    style: TextStyle(
                        color: primaryBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_addressTitle,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.black87)),
          const SizedBox(height: 2),
          Text(_addressDetail,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildSelectAllHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: _isAllSelected,
                activeColor: primaryBlue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4)),
                onChanged: _toggleSelectAll,
              ),
            ),
            const SizedBox(width: 8),
            Text('Pilih Semua (${_cartItems.length} produk)',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.black87)),
          ],
        ),
        InkWell(
          onTap: _deleteSelectedItems,
          child: const Row(
            children: [
              Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
              SizedBox(width: 4),
              Text('Hapus',
                  style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCartTile(int index) {
    final item = _cartItems[index];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.04),
              blurRadius: 8,
              offset: Offset(0, 2))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: item.isSelected,
              activeColor: primaryBlue,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4)),
              onChanged: (val) => setState(() => item.isSelected = val ?? false),
            ),
          ),
          const SizedBox(width: 8),
          Stack(
            children: [
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    item.imagePath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(Icons.water_drop,
                        color: primaryBlue, size: 32),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                      color: primaryBlue,
                      borderRadius: BorderRadius.circular(4)),
                  child: Text(item.badgeText,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(item.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.black87),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    InkWell(
                      onTap: () => _removeItemAt(index),
                      child: Icon(Icons.close,
                          size: 18, color: Colors.grey.shade400),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(item.subtitle,
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Rp ${_formatPrice(item.totalPrice)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.black87)),
                        Text('Rp ${_formatPrice(item.unitPrice)} / galon',
                            style: TextStyle(
                                fontSize: 10, color: Colors.grey.shade500)),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                          color: const Color(0xFFF2F6FF),
                          borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () async {
                              if (item.quantity > 1) {
                                setState(() => item.quantity--);
                                await CartService.updateQty(
                                    itemId: item.id, qty: item.quantity);
                              } else {
                                await _removeItemAt(index);
                              }
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border:
                                      Border.all(color: Colors.grey.shade300)),
                              child: const Icon(Icons.remove,
                                  size: 14, color: Colors.black54),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text('${item.quantity}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          InkWell(
                            onTap: () async {
                              setState(() => item.quantity++);
                              await CartService.updateQty(
                                  itemId: item.id, qty: item.quantity);
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                  color: primaryBlue,
                                  borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.add,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryMethodCard() {
    return InkWell(
      onTap: _openDeliveryMethodScreen,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.04),
                blurRadius: 8,
                offset: Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.local_shipping_outlined,
                        color: primaryBlue, size: 18),
                    SizedBox(width: 6),
                    Text('METODE PENGIRIMAN',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                            letterSpacing: 0.5)),
                  ],
                ),
                InkWell(
                  onTap: _openDeliveryMethodScreen,
                  child: const Text('Ubah>',
                      style: TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(_deliveryMethod,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87)),
                ),
                Text(
                  _shippingFee == 0
                      ? 'Gratis'
                      : 'Rp ${_formatPrice(_shippingFee)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: Color(0xFF15803D)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(_deliveryDesc,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.04),
              blurRadius: 8,
              offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ringkasan Pembayaran',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.black87)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                  'Subtotal Produk (${_selectedItems.length} jenis, $_totalGalonCount galon)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              Text('Rp ${_formatPrice(_subtotalPrice)}',
                  style: const TextStyle(fontSize: 12, color: Colors.black87)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Biaya Pengiriman',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              Text(
                _shippingFee == 0
                    ? 'Gratis'
                    : 'Rp ${_formatPrice(_shippingFee)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _shippingFee == 0
                      ? const Color(0xFF15803D)
                      : Colors.black87,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Tagihan',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.black87)),
                  const SizedBox(height: 2),
                  Text('Termasuk biaya layanan',
                      style:
                          TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                ],
              ),
              Text('Rp ${_formatPrice(_totalPrice)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: primaryBlue)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQualityBanner() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.verified_outlined, color: Colors.teal, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text('Tutup galon sanitasi ganda & pengantaran anti-tumpah',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.06),
              blurRadius: 10,
              offset: Offset(0, -4))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total Tagihan',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              const SizedBox(height: 2),
              Text('Rp ${_formatPrice(_totalPrice)}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87)),
              Text('$_totalGalonCount galon dipilih',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            ],
          ),
          ElevatedButton(
            onPressed: _selectedItems.isEmpty
                ? null
                : () {
                    Navigator.pushNamed(
                      context,
                      '/checkout',
                      arguments: {
                        'items': _selectedItems.map((e) => e.toMap()).toList(),
                        'addressTitle': _addressTitle,
                        'addressDetail': _addressDetail,
                        'deliveryMethod': _deliveryMethod,
                        'shippingFee': _shippingFee,
                        'subtotal': _subtotalPrice,
                      },
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              disabledBackgroundColor: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Row(
              children: [
                Text('Lanjut Bayar',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward, color: Colors.white, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCartView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.shopping_cart_outlined,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text('Keranjang Belanjaan Kosong',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  String _formatPrice(int amount) {
    return amount.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
  }
}