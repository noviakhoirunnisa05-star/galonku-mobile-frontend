import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:galonku_mobile_frontend/core/api/api_config.dart';
import 'package:galonku_mobile_frontend/features/order_tracking/presentation/screens/order_tracking_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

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

  void _goToOrderTracking() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(
          orderId: widget.orderId ?? 1,
        ),
      ),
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
            const Text(
              'Pesanan kamu sudah masuk ke depot dan sedang diproses oleh kurir GalonKu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0057D9),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _goToOrderTracking();
                },
                child: const Text(
                  'Lacak Kurir Sekarang',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkPaymentStatus() async {
    if (widget.midtransOrderId == null || widget.midtransOrderId!.isEmpty) {
      _showPaymentSuccessDialog();
      return;
    }

    setState(() => _isChecking = true);
    try {
      final token = await ApiConfig.getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/orders/payment-status/${widget.midtransOrderId}'),
        headers: ApiConfig.headers(token: token),
      );
      final data = jsonDecode(response.body);

      if (!mounted) return;
      final status = (data['status'] ?? '').toString().toLowerCase();

      if (status == 'settlement' || status == 'capture' || status == 'paid') {
        _showPaymentSuccessDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status: ${status.toUpperCase()} — Bayar via Simulator Midtrans atau klik Konfirmasi Demo di bawah.'),
            action: SnackBarAction(
              label: 'Lacak',
              textColor: Colors.amberAccent,
              onPressed: _goToOrderTracking,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengecek status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayOrderNo =
        widget.midtransOrderId ?? (widget.orderId != null ? '#GK-${widget.orderId}' : '#GK-882190');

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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Color(0xFF111827), size: 22),
                        onPressed: () {
                          if (Navigator.canPop(context)) Navigator.pop(context);
                        },
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.paymentMethod == 'bca_va' ? 'Pembayaran BCA VA' : 'Pembayaran QRIS',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.help_outline_rounded, color: Color(0xFF374151), size: 22),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Gunakan Midtrans Sandbox Simulator atau tombol konfirmasi di bawah.'),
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
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timer_outlined, color: Colors.white, size: 17),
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
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Total Pembayaran',
                                        style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Rp ${_formatPrice(widget.totalAmount)}',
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
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        const Text(
                                          'No. Pesanan',
                                          style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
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
                              const SizedBox(height: 16),
                              if (widget.paymentMethod == 'bca_va' && (widget.vaNumber ?? '').isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF2F6FF),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text('Nomor BCA Virtual Account', style: TextStyle(fontSize: 12)),
                                      const SizedBox(height: 6),
                                      SelectableText(
                                        widget.vaNumber!,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0057D9),
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Container(
                                  width: 224,
                                  height: 224,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: (widget.qrUrl != null && widget.qrUrl!.isNotEmpty)
                                      ? Image.network(
                                          widget.qrUrl!,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) =>
                                              CustomPaint(painter: _GalonKuQrisPainter()),
                                        )
                                      : CustomPaint(painter: _GalonKuQrisPainter()),
                                ),
                              const SizedBox(height: 18),
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xFF15803D)),
                                  SizedBox(width: 6),
                                  Text(
                                    'Terhubung ke Midtrans Sandbox',
                                    style: TextStyle(fontSize: 11.5, color: Color(0xFF4B5563)),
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
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 19),
                          label: Text(
                            _isChecking ? 'Mengecek...' : 'Cek Status Pembayaran',
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0057D9),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: OutlinedButton(
                          onPressed: _showPaymentSuccessDialog,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF0057D9)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text(
                            'Konfirmasi Bayar & Lacak Kurir',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0057D9)),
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

class _GalonKuQrisPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double cell = size.width / 21;
    final Paint darkPaint = Paint()..color = const Color(0xFF0F172A);
    final Paint bluePaint = Paint()..color = const Color(0xFF0057D9);
    final Paint whitePaint = Paint()..color = Colors.white;

    void drawFinder(double x, double y) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 7 * cell, 7 * cell), const Radius.circular(10)), darkPaint);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x + cell, y + cell, 5 * cell, 5 * cell), const Radius.circular(6)),
          whitePaint);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x + 2 * cell, y + 2 * cell, 3 * cell, 3 * cell), const Radius.circular(4)),
          bluePaint);
    }

    drawFinder(0, 0);
    drawFinder(14 * cell, 0);
    drawFinder(0, 14 * cell);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}