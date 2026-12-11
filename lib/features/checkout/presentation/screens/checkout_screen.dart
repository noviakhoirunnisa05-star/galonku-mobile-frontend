import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:galonku_mobile_frontend/core/api/cart_service.dart';
import 'package:galonku_mobile_frontend/core/api/order_service.dart';
import 'package:galonku_mobile_frontend/core/api/profile_service.dart';
import 'package:galonku_mobile_frontend/features/payment/presentation/screens/qris_payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const Color primaryBlue = Color(0xFF0061D5);
  static const Color lightBgColor = Color(0xFFF4F7FF);

  static const String _adminBcaAccountNumber = '8841029384';
  static const String _adminBcaAccountName = 'GalonKu Official Admin';

  List _orderItems = [];
  String _recipientName = 'Pengguna GalonKu';
  String _recipientPhone = '0812-3456-7890';
  String _addressTitle = 'Alamat Utama';
  String _addressDetail = 'Jalan Kelompok Asri No. 112';
  String _deliveryNote =
      'Taruh di depan pintu kamar 204 lantai 2, ketuk 2x jika galon sudah ditaruh.';
  String _deliveryMethod = 'Drop Off (Diantar Kurir)';
  int _shippingFee = 5000;
  static const int _appServiceFee = 1000;

  String _selectedPayment = 'QRIS';
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInitialized) return;
    _isInitialized = true;
    _initCheckoutData();
  }

  bool _isPickUpSelf(String method) {
    final lower = method.toLowerCase();
    return lower.contains('pick up') ||
        lower.contains('pickup') ||
        lower.contains('ambil sendiri') ||
        lower.contains('self');
  }

  bool get _isSelfPickup => _isPickUpSelf(_deliveryMethod);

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

  Future<void> _initCheckoutData() async {
    try {
      final prof = await ProfileService.getProfile();
      final pData = (prof['data'] ?? {}) as Map;
      if (pData['name'] != null && pData['name'].toString().trim().isNotEmpty) {
        _recipientName = pData['name'].toString().trim();
      }
      if (pData['phone'] != null &&
          pData['phone'].toString().trim().isNotEmpty) {
        _recipientPhone = pData['phone'].toString().trim();
      }
      if (pData['address'] != null &&
          pData['address'].toString().trim().isNotEmpty) {
        _addressTitle = _recipientPhone.isNotEmpty
            ? '$_recipientName • $_recipientPhone'
            : _recipientName;
        _addressDetail = pData['address'].toString().trim();
      }
    } catch (_) {}

    if (!mounted) return;
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map &&
        args['items'] is List &&
        (args['items'] as List).isNotEmpty) {
      final rawList = args['items'] as List;
      final parsedItems = rawList.map((e) {
        final m = Map.from(e as Map);
        final qty = (m['quantity'] ?? m['qty'] ?? 1) as int;
        final unitPrice = (m['unitPrice'] ?? m['price'] ?? 20000) as int;
        final title = m['title']?.toString() ??
            m['name']?.toString() ??
            'Aqua Galon Isi Ulang 19L';
        return {
          'id': m['id']?.toString() ?? '1',
          'productId': m['productId']?.toString() ?? '1',
          'title': title,
          'subtitle': m['subtitle']?.toString() ??
              m['variant']?.toString() ??
              'Refill / Tukar Galon Kosong',
          'unitPrice': unitPrice,
          'quantity': qty,
          'totalPrice': unitPrice * qty,
          'imagePath': _resolveAssetImage(
            title,
            (m['imagePath'] ?? m['image'])?.toString(),
          ),
        };
      }).toList();

      final methodFromArgs =
          args['deliveryMethod']?.toString() ?? _deliveryMethod;
      final selfPickup = _isPickUpSelf(methodFromArgs);
      final feeFromArgs = (args['shippingFee'] as num?)?.toInt();

      setState(() {
        _orderItems = parsedItems;
        if (args['addressTitle'] != null &&
            args['addressTitle'].toString().trim().isNotEmpty) {
          _addressTitle = args['addressTitle'].toString().trim();
        }
        if (args['addressDetail'] != null &&
            args['addressDetail'].toString().trim().isNotEmpty) {
          _addressDetail = args['addressDetail'].toString().trim();
        }
        _deliveryMethod = methodFromArgs;
        _shippingFee = selfPickup
            ? 0
            : ((feeFromArgs != null && feeFromArgs > 0) ? feeFromArgs : 5000);
        _isLoading = false;
      });
      return;
    }

    final cartRes = await CartService.getCart();
    final List cartItems = cartRes['items'] ?? [];
    if (!mounted) return;

    setState(() {
      _orderItems = cartItems.map((item) {
        final m = Map.from(item as Map);
        final qty = (m['qty'] ?? m['quantity'] ?? 1) as int;
        final price = (m['price'] ?? m['unitPrice'] ?? 20000) as int;
        final title = m['name']?.toString() ??
            m['title']?.toString() ??
            'Aqua Galon Isi Ulang 19L';
        return {
          'id': m['id']?.toString() ?? '1',
          'productId': m['productId']?.toString() ?? '1',
          'title': title,
          'subtitle': m['variant']?.toString() ?? 'Refill / Tukar Galon Kosong',
          'unitPrice': price,
          'quantity': qty,
          'totalPrice': price * qty,
          'imagePath': _resolveAssetImage(title, m['image']?.toString()),
        };
      }).toList();
      _shippingFee = _isSelfPickup ? 0 : 5000;
      _isLoading = false;
    });
  }

  int get _subtotal => _orderItems.fold(
        0,
        (sum, item) => sum + ((item['totalPrice'] as num?)?.toInt() ?? 0),
      );

  int get _totalGalon => _orderItems.fold(
        0,
        (sum, item) => sum + ((item['quantity'] as num?)?.toInt() ?? 1),
      );

  int get _activeDeliveryFee => _isSelfPickup ? 0 : _shippingFee;

  int get _grandTotal => _subtotal + _activeDeliveryFee + _appServiceFee;

  String _formatPrice(int amount) {
    return amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  void _showNotification(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : primaryBlue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showEditAddressDialog() {
    final titleCtrl = TextEditingController(text: _addressTitle);
    final detailCtrl = TextEditingController(text: _addressDetail);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Ubah Alamat Pengantaran',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Penerima / Tempat',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: detailCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat Lengkap',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
            onPressed: () {
              setState(() {
                if (titleCtrl.text.trim().isNotEmpty) {
                  _addressTitle = titleCtrl.text.trim();
                }
                if (detailCtrl.text.trim().isNotEmpty) {
                  _addressDetail = detailCtrl.text.trim();
                }
              });
              Navigator.pop(ctx);
              _showNotification('Alamat diperbarui');
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditNoteDialog() {
    final noteCtrl = TextEditingController(text: _deliveryNote);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Catatan Pengantaran',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Tulis catatan untuk kurir...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
            onPressed: () {
              setState(() {
                _deliveryNote = noteCtrl.text.trim();
              });
              Navigator.pop(ctx);
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _showManualBcaDialog(Map<String, dynamic> navArgs) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'BCA',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: Color(0xFF00529C),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Transfer Bank BCA',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Silakan transfer sesuai total tagihan ke rekening BCA Admin berikut:',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6FD),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFDBEAFE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NOMOR REKENING BCA ADMIN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SelectableText(
                        _adminBcaAccountNumber,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF00529C),
                          letterSpacing: 1.2,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(
                            const ClipboardData(text: _adminBcaAccountNumber),
                          );
                          _showNotification('Nomor rekening BCA disalin');
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.copy, size: 14, color: primaryBlue),
                              SizedBox(width: 4),
                              Text(
                                'Salin',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'a.n. $_adminBcaAccountName',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Transfer',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        'Rp ${_formatPrice(_grandTotal)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: _grandTotal.toString()),
                          );
                          _showNotification('Nominal transfer disalin');
                        },
                        child: const Icon(
                          Icons.copy,
                          size: 15,
                          color: primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'ID Pesanan: ${navArgs['orderId']}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacementNamed(context, '/history');
            },
            child: const Text(
              'Lihat Riwayat',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              if (_isSelfPickup) {
                _showNotification(
                    'Pesanan dicatat! Silakan ambil di Depot GalonKu.');
                Navigator.pushReplacementNamed(context, '/history');
              } else {
                Navigator.pushReplacementNamed(
                  context,
                  '/tracking',
                  arguments: navArgs,
                );
              }
            },
            child: const Text(
              'Saya Sudah Transfer',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitOrder() async {
    if (_orderItems.isEmpty) {
      _showNotification('Tidak ada produk di pesanan', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final productSummary = _orderItems
        .map((e) => '${e['quantity']}× ${e['title']}')
        .join(', ');

    final typedItems = _orderItems.map((e) {
      final raw = e as Map;
      return {
        'id': raw['id']?.toString() ?? '1',
        'productId': raw['productId']?.toString() ?? '1',
        'title': raw['title']?.toString() ?? '',
        'subtitle': raw['subtitle']?.toString() ?? '',
        'unitPrice': raw['unitPrice'] ?? 0,
        'quantity': raw['quantity'] ?? 1,
        'totalPrice': raw['totalPrice'] ?? 0,
        'imagePath': raw['imagePath']?.toString() ?? '',
      };
    }).toList();

    final normalizedPaymentForApi =
        _selectedPayment == 'Tunai (COD)' ? 'cod' : _selectedPayment;

    final res = await OrderService.createOrder(
      items: typedItems,
      addressTitle: _addressTitle,
      addressDetail: _addressDetail,
      deliveryMethod: _deliveryMethod,
      paymentMethod: normalizedPaymentForApi,
      subtotal: _subtotal,
      deliveryFee: _activeDeliveryFee,
      totalAmount: _grandTotal,
      notes: _deliveryNote,
    );

    await CartService.clearCart();

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final orderMap = res['order'] is Map ? res['order'] as Map : {};
    final orderId = orderMap['id']?.toString() ??
        res['orderId']?.toString() ??
        'GK-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}';

    final snapUrl = (orderMap['redirect_url'] ??
            orderMap['snapUrl'] ??
            res['redirect_url'] ??
            res['snapUrl'])
        ?.toString();

    final navArgs = <String, dynamic>{
      'orderId': orderId,
      'productName': productSummary,
      'totalPrice': _grandTotal,
      'paymentMethod': _selectedPayment,
      'deliveryMethod': _deliveryMethod,
      'address': '$_addressTitle, $_addressDetail',
      if (snapUrl != null && snapUrl.isNotEmpty) 'snapUrl': snapUrl,
    };

    if (_selectedPayment == 'Transfer Bank BCA') {
      await _showManualBcaDialog(navArgs);
    } else if (_selectedPayment == 'QRIS' || _selectedPayment == 'GoPay') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: RouteSettings(arguments: navArgs),
          builder: (_) => QrisPaymentScreen(
            totalAmount: _grandTotal,
            midtransOrderId: orderId,
            paymentMethod: _selectedPayment,
          ),
        ),
      );
    } else {
      _showNotification(
        _isSelfPickup
            ? 'Pesanan COD dicatat! Silakan ambil & bayar di Depot GalonKu.'
            : 'Pesanan COD berhasil dibuat! Cek status di Riwayat Pesanan.',
      );
      Navigator.pushNamedAndRemoveUntil(context, '/history', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/cart');
            }
          },
        ),
        centerTitle: true,
        title: const Text(
          'Checkout',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon:
                const Icon(Icons.help_outline, color: Colors.black54, size: 20),
            onPressed: () => _showNotification(
                'Periksa rincian pesanan lalu klik Buat Pesanan'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAddressFigmaCard(),
                          const SizedBox(height: 12),
                          _buildDepotAndItemsFigmaCard(),
                          const SizedBox(height: 12),
                          _buildPaymentMethodFigmaCard(),
                          const SizedBox(height: 12),
                          _buildPaymentSummaryFigmaCard(),
                          const SizedBox(height: 12),
                          _buildSafetyGuaranteeBanner(),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),
                  _buildBottomCheckoutBar(),
                ],
              ),
            ),
    );
  }

  Widget _buildAddressFigmaCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 4,
              width: double.infinity,
              child: CustomPaint(painter: _EnvelopeStripePainter()),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: _showEditAddressDialog,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAF2FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: primaryBlue,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _addressTitle,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE6F0FF),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: const Text(
                                      'Utama',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: primaryBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$_recipientName • $_recipientPhone',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _addressDetail,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right,
                          color: Colors.grey,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _showEditNoteDialog,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F6FD),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.edit_note,
                            size: 16,
                            color: primaryBlue,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: Colors.grey.shade700,
                                  height: 1.35,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Catatan: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  TextSpan(
                                    text: _deliveryNote.isEmpty
                                        ? 'Tambah catatan pengantaran...'
                                        : '"$_deliveryNote"',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDepotAndItemsFigmaCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: primaryBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.storefront,
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Depot GalonKu Resmi - Malang',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: Colors.black87,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.verified, color: Color(0xFF0EA5E9), size: 15),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Resmi',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _orderItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = _orderItems[index];
              final qty = (item['quantity'] as num?)?.toInt() ?? 1;
              final unitPrice = (item['unitPrice'] as num?)?.toInt() ?? 20000;
              final total =
                  (item['totalPrice'] as num?)?.toInt() ?? (qty * unitPrice);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Image.asset(
                      item['imagePath']?.toString() ?? 'assets/aqua.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.water_drop,
                        color: primaryBlue,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title']?.toString() ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.sync,
                              size: 12,
                              color: Color(0xFF0284C7),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                item['subtitle']?.toString() ??
                                    'Refill / Tukar Galon Kosong',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: Color(0xFF0284C7),
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${qty}x @ Rp ${_formatPrice(unitPrice)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              'Rp ${_formatPrice(total)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const Divider(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _isSelfPickup
                    ? Icons.storefront_outlined
                    : Icons.local_shipping_outlined,
                color: primaryBlue,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSelfPickup
                          ? 'Opsi Pengiriman: Pick Up (Ambil Sendiri)'
                          : 'Opsi Pengiriman: Drop Off (Kurir GalonKu)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isSelfPickup
                          ? 'Ambil langsung di Depot GalonKu tanpa ongkir'
                          : 'Tiba hari ini, 14:00 - 15:30 WIB',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _isSelfPickup
                    ? 'Gratis'
                    : 'Rp ${_formatPrice(_activeDeliveryFee)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Color(0xFF15803D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodFigmaCard() {
    final paymentOptions = [
      {
        'id': 'QRIS',
        'title': 'QRIS',
        'subtitle': 'GoPay, OVO, DANA, BCA, dll • Scan QR Instan (Midtrans)',
        'badge': null,
        'leadingType': 'qris',
      },
      {
        'id': 'GoPay',
        'title': 'GoPay',
        'subtitle': 'Bayar instan via Midtrans GoPay',
        'badge': null,
        'leadingType': 'gopay',
      },
      {
        'id': 'Transfer Bank BCA',
        'title': 'Transfer Bank BCA',
        'subtitle': 'Transfer ke nomor rekening BCA Admin',
        'badge': null,
        'leadingType': 'bca',
      },
      {
        'id': 'Tunai (COD)',
        'title': _isSelfPickup
            ? 'Bayar di Tempat (COD Depot)'
            : 'Bayar di Tempat (COD Kurir)',
        'subtitle': _isSelfPickup
            ? 'Bayar tunai langsung saat mengambil di depot'
            : 'Siapkan uang pas saat kurir tiba',
        'badge': null,
        'leadingType': 'cod',
      },
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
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
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: primaryBlue,
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Metode Pembayaran',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => _showNotification(
                    'Semua metode pembayaran tersedia di bawah'),
                child: const Text(
                  'Pilih Metode Lain>',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...paymentOptions.map((opt) {
            final id = opt['id'] as String;
            final isSelected = _selectedPayment == id;
            final badgeText = opt['badge'];

            return InkWell(
              onTap: () => setState(() => _selectedPayment = id),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? primaryBlue : Colors.grey.shade200,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    _buildPaymentLogoBox(opt['leadingType'] as String),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  opt['title'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              if (badgeText != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryBlue,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    badgeText,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            opt['subtitle'] as String,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSelected ? primaryBlue : Colors.grey.shade400,
                      size: 20,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPaymentLogoBox(String type) {
    switch (type) {
      case 'qris':
        return Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.qr_code_2, color: primaryBlue, size: 20),
        );
      case 'gopay':
        return Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFE0F7FA),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.account_balance_wallet,
            color: Color(0xFF00AED6),
            size: 19,
          ),
        );
      case 'bca':
        return Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'BCA',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11,
              color: Color(0xFF00529C),
            ),
          ),
        );
      default:
        return Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.payments_outlined,
            color: Color(0xFFEA580C),
            size: 19,
          ),
        );
    }
  }

  Widget _buildPaymentSummaryFigmaCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_long_outlined, color: primaryBlue, size: 17),
              SizedBox(width: 6),
              Text(
                'Rincian Pembayaran',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal untuk Produk ($_totalGalon Galon)',
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
              ),
              Text(
                'Rp ${_formatPrice(_subtotal)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isSelfPickup
                    ? 'Biaya Pengiriman (Pick Up Ambil Sendiri)'
                    : 'Biaya Pengiriman',
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
              ),
              Text(
                _isSelfPickup
                    ? 'Gratis (Rp 0)'
                    : 'Rp ${_formatPrice(_activeDeliveryFee)}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _isSelfPickup
                      ? const Color(0xFF15803D)
                      : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Biaya Layanan Aplikasi',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.info_outline,
                      size: 13, color: Colors.grey.shade400),
                ],
              ),
              Text(
                'Rp ${_formatPrice(_appServiceFee)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  color: Colors.black87,
                ),
              ),
              Text(
                'Rp ${_formatPrice(_grandTotal)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: primaryBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyGuaranteeBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF4FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: primaryBlue,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Galonku menjamin galon steril, bersegel asli pabrik, dan diantar langsung oleh kurir terverifikasi.',
              style: TextStyle(
                fontSize: 10.5,
                color: Colors.grey.shade700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCheckoutBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.06),
            blurRadius: 10,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Pembayaran',
                style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                'Rp ${_formatPrice(_grandTotal)}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue,
                ),
              ),
            ],
          ),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submitOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Row(
                    children: [
                      Text(
                        'Buat Pesanan',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EnvelopeStripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double stripeWidth = 18;
    const double gap = 8;
    final redPaint = Paint()..color = const Color(0xFFEF4444);
    final bluePaint = Paint()..color = const Color(0xFF2563EB);

    double x = 0;
    bool isRed = true;
    while (x < size.width) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, stripeWidth, size.height),
        isRed ? redPaint : bluePaint,
      );
      x += stripeWidth + gap;
      isRed = !isRed;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}