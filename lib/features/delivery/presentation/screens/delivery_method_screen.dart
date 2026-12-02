import 'package:flutter/material.dart';
import '../../models/delivery_method_model.dart';
import '../../service/delivery_service.dart';

class DeliveryMethodScreen extends StatefulWidget {
  final String? initialAddress;
  final int? subtotal;

  const DeliveryMethodScreen({
    super.key,
    this.initialAddress,
    this.subtotal,
  });

  @override
  State<DeliveryMethodScreen> createState() => _DeliveryMethodScreenState();
}

class _DeliveryMethodScreenState extends State<DeliveryMethodScreen> {
  final DeliveryService _deliveryService = DeliveryService();

  List<DeliveryOptionModel> _options = DeliveryService.fallbackOptions;
  int _selectedIndex = 0;
  bool _isLoading = true;
  late String _address;

  @override
  void initState() {
    super.initState();
    _address = (widget.initialAddress != null &&
            widget.initialAddress!.trim().isNotEmpty)
        ? widget.initialAddress!.trim()
        : 'Apartemen Kalibata City, Tower Flamboyan 08B';
    _loadDeliveryOptions();
  }

  Future<void> _loadDeliveryOptions() async {
    setState(() => _isLoading = true);
    final loadedOptions = await _deliveryService.fetchDeliveryOptions();
    if (!mounted) return;
    setState(() {
      _options =
          loadedOptions.isNotEmpty ? loadedOptions : DeliveryService.fallbackOptions;
      if (_selectedIndex >= _options.length) {
        _selectedIndex = 0;
      }
      _isLoading = false;
    });
  }

  DeliveryOptionModel get _selectedOption => _options[_selectedIndex];

  bool _isPickUpOption(DeliveryOptionModel option) {
    final code = option.code.toLowerCase();
    final title = option.title.toLowerCase();
    return code.contains('pickup') ||
        code.contains('pick_up') ||
        title.contains('pick up') ||
        title.contains('ambil');
  }

  String _formatRupiah(int amount) {
    final str = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  Future<void> _editAddressDialog() async {
    final controller = TextEditingController(text: _address);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Ubah Alamat Pengantaran',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (updated != null && updated.isNotEmpty && mounted) {
      setState(() => _address = updated);
    }
  }

  void _onContinuePressed() {
    final selected = _selectedOption;
    final payload = <String, dynamic>{
      'code': selected.code,
      'title': selected.title,
      'shippingFee': selected.shippingFee,
      'etaLabel': selected.etaLabel,
      'depotInfo': selected.depotInfo,
      'address': _address,
      if (widget.subtotal != null) 'subtotal': widget.subtotal,
      if (widget.subtotal != null)
        'totalWithShipping': widget.subtotal! + selected.shippingFee,
    };

    if (Navigator.canPop(context)) {
      Navigator.pop(context, payload);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Metode terpilih: ${selected.title} (${selected.shippingFee == 0 ? "Gratis" : _formatRupiah(selected.shippingFee)})',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedOption = _selectedOption;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFF),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                // 1. Top App Bar
                Container(
                  color: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Color(0xFF111827),
                          size: 22,
                        ),
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(
                          'assets/login-galonku.png',
                          width: 24,
                          height: 24,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Metode Pengiriman',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const Spacer(),
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFFDBEAFE),
                        child: Icon(
                          Icons.person,
                          size: 19,
                          color: Color(0xFF0057D9),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),

                // 2. Konten Scrollable
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _loadDeliveryOptions,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(18.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pilih Metode Pengiriman',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Tentukan cara pengantaran atau pengambilan galon air segar Anda sesuai preferensi.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.4,
                                    color: Color(0xFF4B5563),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Daftar Opsi Pengiriman dari Service / Fallback
                                for (int i = 0; i < _options.length; i++) ...[
                                  _buildOptionCard(
                                    option: _options[i],
                                    isSelected: i == _selectedIndex,
                                    onTap: () =>
                                        setState(() => _selectedIndex = i),
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                // CARD: Alamat Pengantaran
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                        color: const Color(0xFFF1F5F9)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.025),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFE0F2FE),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.location_on,
                                          color: Color(0xFF0F172A),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'ALAMAT PENGANTARAN',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.4,
                                                color: Color(0xFF6B7280),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              _address,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                height: 1.3,
                                                color: Color(0xFF111827),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: _editAddressDialog,
                                        child: const Text(
                                          'Ubah',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0057D9),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // CARD: SOP Penukaran Galon Kosong
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F6FF),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                        color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        margin: const EdgeInsets.only(top: 2),
                                        child: const Icon(
                                          Icons.info_outline,
                                          color: Color(0xFF0F172A),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'SOP Penukaran Galon Kosong',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Pastikan galon kosong Anda sudah diletakkan di dekat pintu depan saat kurir tiba untuk mempercepat proses penukaran higienis.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.4,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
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

                // 3. Bottom Bar Action
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.local_shipping_rounded,
                            size: 18,
                            color: Color(0xFF15803D),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Metode Terpilih:',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              selectedOption.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0057D9),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _onContinuePressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0057D9),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Pilih & Lanjutkan',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward,
                                color: Colors.white,
                                size: 19,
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
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required DeliveryOptionModel option,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isPickUp = _isPickUpOption(option);
    final hasBadge = option.badgeLabel.trim().isNotEmpty;
    final hasDepot =
        option.depotInfo != null && option.depotInfo!.trim().isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF0057D9) : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.03 : 0.02),
              blurRadius: isSelected ? 12 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              if (hasBadge)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0057D9),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.adjust_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          option.badgeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, hasBadge ? 20 : 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isPickUp
                                ? const Color(0xFFF1F5F9)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            isPickUp
                                ? Icons.storefront_outlined
                                : Icons.two_wheeler_rounded,
                            color: isPickUp
                                ? const Color(0xFF374151)
                                : const Color(0xFF0057D9),
                            size: isPickUp ? 24 : 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: isPickUp ? 0 : 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.title,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  option.subtitle,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: Color(0xFF4B5563),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: EdgeInsets.only(top: isPickUp ? 0 : 8),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF0057D9)
                                  : const Color(0xFFE2E8F0),
                              shape: BoxShape.circle,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    size: 15,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (hasDepot) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.near_me_outlined,
                                    size: 13,
                                    color: Color(0xFF0057D9),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    option.depotInfo!,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isPickUp
                                  ? const Color(0xFFE0F2FE)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isPickUp ? Icons.schedule : Icons.bolt,
                                  size: isPickUp ? 13 : 14,
                                  color: isPickUp
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF0057D9),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  option.etaLabel,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isPickUp) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.front_hand_outlined,
                                    size: 13,
                                    color: Color(0xFF15803D),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Bantu Angkat',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!isPickUp) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (option.originalFee != null &&
                              option.originalFee! > option.shippingFee) ...[
                            Text(
                              _formatRupiah(option.originalFee!),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF9CA3AF),
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            option.shippingFee == 0
                                ? 'Gratis Promo'
                                : _formatRupiah(option.shippingFee),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}