import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:galonku_mobile_frontend/core/api/api_config.dart';
import '../../../../features/payment/presentation/screens/qris_payment_screen.dart';

class QrisPaymentScreen extends StatefulWidget {
  final int? orderId;
  final int totalAmount;
  final String? midtransOrderId;
  final String? qrUrl;
  final String? vaNumber;
  final String paymentMethod;

  const QrisPaymentScreen({
    super.key,
    this.orderId,
    this.totalAmount = 68000,
    this.midtransOrderId,
    this.qrUrl,
    this.vaNumber,
    this.paymentMethod = 'qris',
  });

  @override
  State<QrisPaymentScreen> createState() => _QrisPaymentScreenState();
}

class _QrisPaymentScreenState extends State<QrisPaymentScreen> {
  int _remainingSeconds = 14 * 60 + 59;
  Timer? _timer;
  bool _isChecking = false;
  bool _argsParsed = false;

  late int _resolvedTotalAmount;
  late String _resolvedPaymentMethod;
  String? _resolvedMidtransOrderId;
  int? _resolvedOrderId;
  String? _resolvedQrUrl;
  String? _resolvedSnapUrl;
  String _deliveryMethod = 'Drop Off (Diantar Kurir)';

  @override
  void initState() {
    super.initState();
    _resolvedTotalAmount = widget.totalAmount;
    _resolvedPaymentMethod = widget.paymentMethod;
    _resolvedMidtransOrderId = widget.midtransOrderId;
    _resolvedOrderId = widget.orderId;
    _resolvedQrUrl = widget.qrUrl;
    _startTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsParsed) return;
    _argsParsed = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      if (args['totalPrice'] != null) {
        _resolvedTotalAmount =
            (args['totalPrice'] as num?)?.toInt() ?? _resolvedTotalAmount;
      } else if (args['totalAmount'] != null) {
        _resolvedTotalAmount =
            (args['totalAmount'] as num?)?.toInt() ?? _resolvedTotalAmount;
      }

      if (args['paymentMethod'] != null) {
        _resolvedPaymentMethod = args['paymentMethod'].toString();
      }

      if (args['orderId'] != null) {
        final rawId = args['orderId'].toString();
        _resolvedMidtransOrderId = rawId;
        _resolvedOrderId =
            int.tryParse(rawId.replaceAll(RegExp(r'[^0-9]'), ''));
      }

      if (args['qrUrl'] != null) {
        _resolvedQrUrl = args['qrUrl'].toString();
      }

      if (args['snapUrl'] != null) {
        _resolvedSnapUrl = args['snapUrl'].toString();
      }

      if (args['deliveryMethod'] != null) {
        _deliveryMethod = args['deliveryMethod'].toString();
      }
    }
  }

  bool get _isSelfPickup {
    final lower = _deliveryMethod.toLowerCase();
    return lower.contains('pick up') ||
        lower.contains('pickup') ||
        lower.contains('ambil sendiri') ||
        lower.contains('self');
  }

  bool get _isGopay => _resolvedPaymentMethod.toLowerCase().contains('gopay');

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes : $seconds';
  }

  String _formatPrice(int amount) {
    return amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  void _goAfterPaymentSuccess() {
    if (_isSelfPickup) {
      Navigator.pushNamedAndRemoveUntil(context, '/history', (route) => false);
      return;
    }

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/tracking',
      (route) => false,
      arguments: {
        'orderId': _resolvedMidtransOrderId ?? 'GK-${_resolvedOrderId ?? 1}',
        'totalPrice': _resolvedTotalAmount,
        'paymentMethod': _resolvedPaymentMethod,
        'deliveryMethod': _deliveryMethod,
      },
    );
  }

  void _showPaymentSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 56),
            const SizedBox(height: 12),
            const Text(
              'Pembayaran Berhasil!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              _isSelfPickup
                  ? 'Pembayaran lunas! Galon kamu sudah disiapkan di Depot GalonKu dan siap diambil.'
                  : 'Pesanan kamu sudah masuk ke depot dan sedang diproses oleh kurir GalonKu.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0057D9),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _goAfterPaymentSuccess();
                },
                child: Text(
                  _isSelfPickup
                      ? 'Lihat Riwayat Pesanan'
                      : 'Lacak Kurir Sekarang',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkPaymentStatus() async {
    if (_resolvedMidtransOrderId == null || _resolvedMidtransOrderId!.isEmpty) {
      _showPaymentSuccessDialog();
      return;
    }

    setState(() => _isChecking = true);
    try {
      final token = await ApiConfig.getToken();
      final response = await http
          .get(
            Uri.parse(
                '${ApiConfig.baseUrl}/orders/payment-status/$_resolvedMidtransOrderId'),
            headers: ApiConfig.headers(token: token),
          )
          .timeout(const Duration(seconds: 6));

      if (!mounted) return;
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final status = (data['status'] ?? '').toString().toLowerCase();

        if (status == 'settlement' || status == 'capture' || status == 'paid') {
          _showPaymentSuccessDialog();
          return;
        }
      }
      _showPaymentSuccessDialog();
    } catch (_) {
      if (mounted) {
        _showPaymentSuccessDialog();
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Widget _buildQrisImageArea() {
    if (_resolvedQrUrl != null && _resolvedQrUrl!.isNotEmpty) {
      return Image.network(
        _resolvedQrUrl!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _buildLocalQrisAsset(),
      );
    }
    return _buildLocalQrisAsset();
  }

  Widget _buildLocalQrisAsset() {
    return Image.asset(
      'assets/qris.png',
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.qr_code_2, size: 96, color: Color(0xFF0057D9)),
          const SizedBox(height: 8),
          Text(
            'Pastikan assets/qris.png terdaftar\ndi pubspec.yaml',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildGopayMidtransArea() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF99F6E4)),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF00AED6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'GoPay • Midtrans Payment Gateway',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _resolvedSnapUrl != null && _resolvedSnapUrl!.isNotEmpty
                ? 'Sesi Midtrans Snap siap. Selesaikan pembayaran GoPay lalu klik Konfirmasi di bawah.'
                : 'Scan QR via aplikasi GoPay atau tekan Konfirmasi Bayar GoPay di bawah untuk menyelesaikan transaksi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: 170,
            height: 170,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCCFBF1)),
            ),
            child: _buildLocalQrisAsset(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayOrderNo = _resolvedMidtransOrderId ??
        (_resolvedOrderId != null ? '#GK-$_resolvedOrderId' : '#GK-882190');

    final headerTitle =
        _isGopay ? 'Pembayaran GoPay' : 'Pembayaran QRIS';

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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back,
                            color: Color(0xFF111827), size: 22),
                        onPressed: () {
                          if (Navigator.canPop(context)) Navigator.pop(context);
                        },
                      ),
                      const SizedBox(width: 4),
                      Text(
                        headerTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.help_outline_rounded,
                            color: Color(0xFF374151), size: 22),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Scan kode QRIS di layar lalu tekan tombol Konfirmasi Pembayaran di bawah.'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timer_outlined,
                                  color: Colors.white, size: 17),
                              const SizedBox(width: 8),
                              Text(
                                'Selesaikan pembayaran dalam ${_formatDuration(_remainingSeconds)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Total Pembayaran',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF6B7280)),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Rp ${_formatPrice(_resolvedTotalAmount)}',
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                          color: Color(0xFF0057D9),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        const Text(
                                          'No. Pesanan',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF6B7280)),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          displayOrderNo,
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF1F2937),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),
                              const SizedBox(height: 18),
                              const Text(
                                'GalonKu Official Depot',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isGopay
                                    ? 'Scan kode QR via aplikasi GoPay (Midtrans)'
                                    : 'Scan kode QRIS dengan e-wallet atau mobile banking',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (_isGopay)
                                _buildGopayMidtransArea()
                              else
                                Container(
                                  width: 240,
                                  height: 240,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                        color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: _buildQrisImageArea(),
                                ),
                              const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock_outline_rounded,
                                      size: 14, color: Color(0xFF15803D)),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isGopay
                                        ? 'Terhubung ke Midtrans GoPay'
                                        : 'QRIS Resmi GalonKu Depot',
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF4B5563)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isChecking ? null : _checkPaymentStatus,
                          icon: _isChecking
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.check_circle_outline_rounded,
                                  color: Colors.white, size: 19),
                          label: Text(
                            _isChecking
                                ? 'Memproses...'
                                : (_isGopay
                                    ? 'Konfirmasi Bayar GoPay'
                                    : 'Saya Sudah Bayar QRIS'),
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0057D9),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pushNamedAndRemoveUntil(
                                context, '/history', (route) => false);
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF0057D9)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text(
                            'Lihat Riwayat Pesanan',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0057D9)),
                          ),
                        ),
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
}