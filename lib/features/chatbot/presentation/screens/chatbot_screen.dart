import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../../core/api/api_config.dart';
import '../../../../core/api/cart_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final String time;
  final Widget? customCard;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.customCard,
  });
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  static const Color primaryBlue = Color(0xFF0061D5);
  static const Color lightBgColor = Color(0xFFF8FAFF);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late List<ChatMessage> _messages;
  String _userAddress = 'Kost Sakura, Kamar 204';
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _messages = [
      ChatMessage(
        text:
            'Halo Kak! 👋 Ada yang bisa GalonKu Bot bantu hari ini? Mau pesan ulang galon, cek status kurir, atau tanya rekomendasi air mineral berkualitas?',
        isUser: false,
        time: _currentTimeString(),
      ),
      ChatMessage(
        text: 'Mau pesan 2 Aqua galon isi ulang buat ke Kost Sakura kamar 204 dong',
        isUser: true,
        time: _currentTimeString(),
      ),
      ChatMessage(
        text:
            'Tentu! Saya sudah meracik ringkasan pesanan instan Kakak sesuai lokasi terdaftar:',
        isUser: false,
        time: _currentTimeString(),
        customCard: _buildQuickOrderCard(),
      ),
    ];
    _loadUserAddress();
  }

  Future<void> _loadUserAddress() async {
    final addr = await ApiConfig.getAddress();
    final addrStr = addr?.toString() ?? '';
    if (mounted && addrStr.isNotEmpty) {
      setState(() {
        _userAddress = addrStr;
      });
    }
  }

  String _currentTimeString() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showNotification(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: primaryBlue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _generateSmartReply(String userMessage) {
    final q = userMessage.toLowerCase();
    if (q.contains('estimasi') || q.contains('lama') || q.contains('kurir')) {
      return 'Estimasi pengantaran kurir GalonKu rata-rata 20–35 menit untuk jarak ≤ 3 km dari depot terdekat. Kakak juga bisa pantau posisi kurir secara langsung di menu Tracking Pesanan ya!';
    }
    if (q.contains('cod') || q.contains('bayar') || q.contains('qris')) {
      return 'Bisa banget Kak! GalonKu mendukung pembayaran Tunai saat tiba (COD) maupun QRIS instan (GoPay, OVO, DANA, ShopeePay, dan Mobile Banking).';
    }
    if (q.contains('aqua') || q.contains('le minerale') || q.contains('beda')) {
      return 'Aqua 19L menggunakan sistem tukar galon isi ulang yang disterilisasi higienis di depot resmi (Rp 20.000). Sedangkan Le Minerale 15L memakai galon sekali pakai bersegel pabrik (Rp 22.000), praktis tanpa perlu tukar galon kosong.';
    }
    if (q.contains('pesan') || q.contains('order') || q.contains('galon')) {
      return 'Siap Kak! Silakan klik tombol "Pesan Sekarang" pada kartu rincian di atas atau pilih jumlah galon yang diinginkan di halaman Produk.';
    }
    return 'Siap Kak! Pesan Kakak sudah diteruskan ke layanan pelanggan & kurir GalonKu. Ada lagi yang bisa kami bantu?';
  }

  Future<void> _sendMessage([String? textToSend]) async {
    final text = textToSend ?? _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(
        ChatMessage(
          text: text,
          isUser: true,
          time: _currentTimeString(),
        ),
      );
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    String replyText = _generateSmartReply(text);
    bool attachOrderCard = text.toLowerCase().contains('pesan 2');

    try {
      final token = await ApiConfig.getToken();
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/chatbot'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.toString().isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'message': text}),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final serverReply = data['reply'] ?? data['message'] ?? data['response'];
        if (serverReply != null && serverReply.toString().trim().isNotEmpty) {
          replyText = serverReply.toString();
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isTyping = false;
      _messages.add(
        ChatMessage(
          text: replyText,
          isUser: false,
          time: _currentTimeString(),
          customCard: attachOrderCard ? _buildQuickOrderCard() : null,
        ),
      );
    });
    _scrollToBottom();
  }

  Future<void> _processQuickOrderCheckout() async {
    await CartService.addToCart(
      productId: '1',
      name: 'Aqua Galon Isi Ulang 19L',
      price: 20000,
      qty: 2,
      image: 'assets/images/Aqua.png',
    );
    if (!mounted) return;
    Navigator.pushNamed(context, '/checkout');
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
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
            } else {
              Navigator.pushReplacementNamed(context, '/dashboard');
            }
          },
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFFEFF5FF),
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/login-galonku.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.smart_toy,
                    color: primaryBlue,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Ai Chat',
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/profile'),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.grey.shade200,
                child: const Icon(Icons.person, size: 20, color: primaryBlue),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildAiStatusHeader(),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EEF9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Hari Ini',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF5B6E8C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._messages.map((msg) => _buildMessageBubble(msg)),
                    if (_isTyping)
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 40, bottom: 12),
                          child: Text(
                            'GalonKu Bot sedang mengetik...',
                            style: TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _buildQuickSuggestions(),
            _buildChatInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildAiStatusHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFEFF5FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront, color: primaryBlue, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'GalonKu AI Assistant',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDF5F7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '24/7 AI',
                        style: TextStyle(
                          color: Color(0xFF009688),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Row(
                  children: [
                    Icon(Icons.circle, color: Colors.green, size: 8),
                    SizedBox(width: 4),
                    Text(
                      'Online • Siap membantu pesanan instan',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.teal,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.grey, size: 20),
            onPressed: () {
              setState(() {
                _messages = [
                  ChatMessage(
                    text:
                        'Halo Kak! 👋 Percakapan sudah dimuat ulang. Ada yang bisa GalonKu Bot bantu?',
                    isUser: false,
                    time: _currentTimeString(),
                  ),
                ];
              });
              _showNotification('Percakapan AI dimuat ulang');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!msg.isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: primaryBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.storefront, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: msg.isUser ? primaryBlue : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
                      bottomRight: Radius.circular(msg.isUser ? 4 : 16),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.03),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      color: msg.isUser ? Colors.white : const Color(0xFF2C3E50),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
                if (msg.customCard != null) ...[
                  const SizedBox(height: 10),
                  msg.customCard!,
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      msg.time,
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                    ),
                    if (msg.isUser) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.done_all, size: 14, color: primaryBlue),
                      const SizedBox(width: 2),
                      Icon(Icons.person, size: 12, color: Colors.grey.shade400),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickOrderCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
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
              Icon(Icons.water_drop, color: Colors.teal, size: 18),
              SizedBox(width: 6),
              Text(
                'Rincian Pesanan Cepat',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F7FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/Aqua.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.water_drop, color: primaryBlue),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Aqua Galon Isi Ulang 19L',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '2 Galon x Rp 20.000',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Rp 40.000',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, color: primaryBlue, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'TUJUAN PENGANTARAN',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _userAddress,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                      const Text(
                        'Jl. Cempaka No. 12, Kel. Menteng',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined,
                            color: Colors.teal, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Ongkir Reguler (≤3 km)',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    const Text(
                      'Rp 5.000',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(fontSize: 12, color: Colors.black87),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Rp 45.000',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: primaryBlue,
                    ),
                  ),
                  Text(
                    'Estimasi sampai: ~25-35 menit',
                    style: TextStyle(fontSize: 9, color: Colors.teal.shade700),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              onPressed: _processQuickOrderCheckout,
              icon: const Icon(Icons.shopping_cart_outlined, size: 16, color: Colors.white),
              label: const Text(
                'Pesan Sekarang',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: TextButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/cart');
              },
              icon: const Icon(Icons.tune, size: 16, color: primaryBlue),
              label: const Text(
                'Ubah Pesanan atau Alamat',
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFFEEF4FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSuggestions() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.my_location, size: 14, color: primaryBlue),
                const SizedBox(width: 4),
                Text(
                  'Saran Cepat',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildSuggestionChip('⏱ Berapa lama estimasi kurir?'),
                const SizedBox(width: 8),
                _buildSuggestionChip('↗ Apakah bisa bayar COD?'),
                const SizedBox(width: 8),
                _buildSuggestionChip('💧 Bedanya Aqua vs Le Minerale?'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(String label) {
    return InkWell(
      onTap: () => _sendMessage(label),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color.fromRGBO(0, 97, 213, 0.15)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: primaryBlue,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildChatInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.05),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.add_box_outlined, color: Colors.grey.shade500),
            onPressed: () => _showNotification('Fitur lampiran gambar/dokumen'),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (val) => _sendMessage(),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Ketik pesan atau perintah s...',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => _showNotification('Merekam suara...'),
                    child: Icon(Icons.mic_none, size: 20, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _sendMessage(),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: primaryBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}