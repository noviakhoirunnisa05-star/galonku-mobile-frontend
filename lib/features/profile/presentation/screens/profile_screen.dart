 Fira
﻿import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/api/api_config.dart';
import '../../../../core/api/profile_service.dart';

import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../../../core/api/api_config.dart';
import '../../../../core/api/profile_service.dart';
import '../../../auth/presentation/screens/login_screen.dart';
 main

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
 Fira
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;

  static const Color primaryBlue = Color(0xFF0061D5);
  static const Color lightBgColor = Color(0xFFF4F7FF);

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  String _displayName = 'Pengguna GalonKu';
  final String _avatarAssetPath = 'assets/Profile.png';
  Uint8List? _uploadedAvatarBytes;
  bool _isPickingPhoto = false;
  bool _isSaving = false;

  final _addresses = [
    {
      'title': 'Alamat Utama',
      'recipient': 'Pengguna GalonKu • -',
      'detail': 'Belum ada alamat tersimpan',
      'isPrimary': 'true',
    },
    {
      'title': 'Rumah Keluarga',
      'recipient': 'Pengguna GalonKu • -',
      'detail':
          'Jl. Soekarno Hatta No. 45, Lowokwaru, Kota Malang, Jawa Timur',
      'isPrimary': 'false',
    },
  ];
 main

  String _displayName = 'Pengguna GalonKu';
  String _avatarUrl = '';
  bool _isLoading = true;
  bool _isSaving = false;
  int _currentIndex = 3;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
 Fira
    _addressController = TextEditingController();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final result = await ProfileService.getProfile();
    if (!mounted) return;
    final data = (result['data'] ?? {}) as Map<String, dynamic>;
    setState(() {
      _displayName = data['name']?.toString() ?? 'Pengguna GalonKu';
      _nameController.text = _displayName;
      _phoneController.text = data['phone']?.toString() ?? '';
      _addressController.text = data['address']?.toString() ??
          'Kost Sakura, Kamar 204, Jl. Kemang Timur No. 12';
      _avatarUrl = data['avatar']?.toString() ?? '';
      _isLoading = false;
    });
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    final result = await ProfileService.updateProfile(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (result['success'] == true) {
        _displayName = _nameController.text.trim();
      }
    });
    _showNotification(
      result['message']?.toString() ?? 'Perubahan profil disimpan',
      isError: result['success'] != true,
    );
  }

  Future<void> _pickAvatar() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() {
          _avatarUrl = picked.path;
        });
        _showNotification('Foto profil dipilih. Klik SIMPAN PERUBAHAN untuk menyimpan.');
      }
    } catch (_) {
      _showNotification('Gagal membuka galeri foto', isError: true);
    }
  }

  void _showEditAddressDialog() {
    final tempController = TextEditingController(text: _addressController.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Ubah Alamat Pengiriman'),
        content: TextField(
          controller: tempController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Masukkan alamat lengkap...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _addressController.text = tempController.text.trim();
              });
              Navigator.of(ctx).pop();
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );

    _loadUserProfile();
 main
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    final res = await ProfileService.getProfile();
    if (!mounted) return;
    final userData = Map<String, dynamic>.from(res['data'] ?? {});

    final loadedName = userData['name']?.toString() ?? '';
    final loadedPhone = userData['phone']?.toString() ?? '';
    final loadedAddress = userData['address']?.toString() ?? '';

    setState(() {
      if (loadedName.isNotEmpty) {
        _displayName = loadedName;
        _nameController.text = loadedName;
      }
      if (loadedPhone.isNotEmpty) {
        _phoneController.text = loadedPhone;
      }
      final primaryIndex =
          _addresses.indexWhere((item) => item['isPrimary'] == 'true');
      if (primaryIndex != -1) {
        _addresses[primaryIndex]['recipient'] =
            '${loadedName.isNotEmpty ? loadedName : _displayName} • ${loadedPhone.isNotEmpty ? loadedPhone : '-'}';
        if (loadedAddress.isNotEmpty) {
          _addresses[primaryIndex]['detail'] = loadedAddress;
        }
      }
    });
  }

  void _showNotification(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : primaryBlue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Map<String, String> get _activeAddress {
    return _addresses.firstWhere(
      (item) => item['isPrimary'] == 'true',
      orElse: () => _addresses.first,
    );
  }

  Widget _buildAvatarContent() {
    if (_uploadedAvatarBytes != null && _uploadedAvatarBytes!.isNotEmpty) {
      return Image.memory(
        _uploadedAvatarBytes!,
        width: 100,
        height: 100,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildAssetAvatarFallback(),
      );
    }

    return _buildAssetAvatarFallback();
  }

  Widget _buildAssetAvatarFallback() {
    return Image.asset(
      _avatarAssetPath,
      width: 100,
      height: 100,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) {
        return const Icon(
          Icons.person,
          size: 48,
          color: primaryBlue,
        );
      },
    );
  }

  Future<void> _pickPhotoFromDevice() async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);

    try {
      final List<PlatformFile> pickedFiles = await FilePicker.pickFiles(
        type: FileType.image,
      );

      if (!mounted) return;
      if (pickedFiles.isNotEmpty) {
        final PlatformFile file = pickedFiles.first;
        Uint8List? fileBytes;

        try {
          fileBytes = await file.xFile.readAsBytes();
        } catch (_) {
          if (!kIsWeb && file.path != null && file.path!.isNotEmpty) {
            fileBytes = await File(file.path!).readAsBytes();
          }
        }

        if (!mounted) return;
        if (fileBytes != null && fileBytes.isNotEmpty) {
          setState(() {
            _uploadedAvatarBytes = fileBytes;
          });
          _showNotification('Foto profil berhasil dipilih dari perangkat!');
        } else {
          _showNotification(
            'File foto tidak terbaca. Coba pilih file gambar lain.',
            isError: true,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        _showNotification(
          'Gagal membuka pemilih file.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  Future<void> _openPhotoSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Ubah Foto Profil',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF5FF),
                  child: Icon(Icons.folder_open, color: primaryBlue),
                ),
                title: const Text(
                  'Upload Foto dari Perangkat',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Pilih foto baru langsung dari galeri / folder perangkat',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await _pickPhotoFromDevice();
                },
              ),
              if (_uploadedAvatarBytes != null)
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF1F2),
                    child: Icon(Icons.restore, color: Colors.red),
                  ),
                  title: const Text(
                    'Kembalikan ke Foto Awal',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.red,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    setState(() {
                      _uploadedAvatarBytes = null;
                    });
                    _showNotification('Foto profil dikembalikan ke awal');
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    final newName = _nameController.text.trim();
    final newPhone = _phoneController.text.trim();

    if (newName.isEmpty) {
      _showNotification('Nama lengkap tidak boleh kosong', isError: true);
      return;
    }
    if (newPhone.isEmpty) {
      _showNotification('Nomor WhatsApp / HP tidak boleh kosong', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final activeAddrDetail = _activeAddress['detail'] ?? '';
    final res = await ProfileService.updateProfile(
      name: newName,
      phone: newPhone,
      address: activeAddrDetail,
    );

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (res['success'] == true) {
        _displayName = newName;
        final primaryIndex =
            _addresses.indexWhere((item) => item['isPrimary'] == 'true');
        if (primaryIndex != -1) {
          _addresses[primaryIndex]['recipient'] = '$newName • $newPhone';
        }
      }
    });

    _showNotification(
      res['message']?.toString() ?? 'Perubahan profil berhasil disimpan!',
      isError: res['success'] != true,
    );
  }

  Future<void> _editAddressDialog({
    Map<String, String>? existing,
    bool isNew = false,
  }) async {
    final titleCtrl = TextEditingController(text: existing?['title'] ?? '');
    final recipientCtrl = TextEditingController(
      text: existing?['recipient'] ??
          '${_nameController.text.trim()} • ${_phoneController.text.trim()}',
    );
    final detailCtrl = TextEditingController(text: existing?['detail'] ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            isNew ? 'Tambah Alamat Baru' : 'Ubah Alamat Pengiriman',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Label Tempat (cth: Kost Sakura)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: recipientCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Penerima & No. HP',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Lengkap',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty ||
                    detailCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child:
                  const Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (saved == true && mounted) {
      setState(() {
        if (isNew) {
          for (final item in _addresses) {
            item['isPrimary'] = 'false';
          }
          _addresses.insert(0, {
            'title': titleCtrl.text.trim(),
            'recipient': recipientCtrl.text.trim(),
            'detail': detailCtrl.text.trim(),
            'isPrimary': 'true',
          });
        } else if (existing != null) {
          existing['title'] = titleCtrl.text.trim();
          existing['recipient'] = recipientCtrl.text.trim();
          existing['detail'] = detailCtrl.text.trim();
        }
      });

      await ProfileService.updateProfile(
        name: _nameController.text.trim().isNotEmpty
            ? _nameController.text.trim()
            : _displayName,
        phone: _phoneController.text.trim(),
        address: _activeAddress['detail'] ?? '',
      );

      _showNotification(
        isNew ? 'Alamat baru ditambahkan' : 'Alamat berhasil diperbarui',
      );
    }

    titleCtrl.dispose();
    recipientCtrl.dispose();
    detailCtrl.dispose();
  }

  Future<void> _openAllAddressesSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Semua Alamat Pengiriman',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ..._addresses.map((addr) {
                    final isPrimary = addr['isPrimary'] == 'true';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isPrimary
                            ? const Color(0xFFF2F6FF)
                            : const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPrimary
                              ? primaryBlue.withValues(alpha: 0.35)
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                addr['title'] ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (isPrimary)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryBlue.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Utama',
                                  style: TextStyle(
                                    color: primaryBlue,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            addr['detail'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                        onTap: () async {
                          setState(() {
                            for (final item in _addresses) {
                              item['isPrimary'] = 'false';
                            }
                            addr['isPrimary'] = 'true';
                          });
                          setSheetState(() {});
                          Navigator.pop(sheetContext);

                          await ProfileService.updateProfile(
                            name: _nameController.text.trim().isNotEmpty
                                ? _nameController.text.trim()
                                : _displayName,
                            phone: _phoneController.text.trim(),
                            address: addr['detail'] ?? '',
                          );

                          _showNotification(
                            'Alamat utama diubah ke ${addr['title']}',
                          );
                        },
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Keluar Akun'),
          content:
              const Text('Apakah Anda yakin ingin keluar dari akun GalonKu?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ApiConfig.clearSession();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                  (route) => false,
                );
              },
              child:
                  const Text('Keluar', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryAddr = _activeAddress;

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
 Fira
              Navigator.pushReplacementNamed(context, '/dashboard');

              _showNotification('Anda berada di halaman utama profil');
 main
            }
          },
        ),
        centerTitle: true,
        title: const Text(
          'Profil Akun',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.water_drop_outlined, color: primaryBlue),
            onPressed: () {
              _showNotification('GalonKu • Pengantaran Galon Cepat & Aman');
            },
          ),
        ],
      ),
 Fira
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                child: Column(
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor: Colors.grey.shade300,
                                backgroundImage: _avatarUrl.startsWith('http')
                                    ? NetworkImage(_avatarUrl) as ImageProvider
                                    : const AssetImage('assets/images/Profile.png'),
                              ),
                              InkWell(
                                onTap: _pickAvatar,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: primaryBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _displayName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pengguna GalonKu',

      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          child: Column(
            children: [
              Center(
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEFF5FF),
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: _buildAvatarContent(),
                          ),
                        ),
                        InkWell(
                          onTap: _openPhotoSheet,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _displayName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pengguna GalonKu',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.04),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nama Lengkap',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person_outline, size: 20),
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: primaryBlue),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Nomor WhatsApp / HP',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: primaryBlue),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Alamat Pengiriman',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        InkWell(
                          onTap: _openAllAddressesSheet,
                          child: const Text(
                            'Semua Alamat >',
 main
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
 Fira
                    const SizedBox(height: 24),

                    const SizedBox(height: 10),
 main
                    Container(
                      decoration: BoxDecoration(
 Fira
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color.fromRGBO(0, 0, 0, 0.04),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],

                        color: const Color(0xFFF2F6FF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color.fromRGBO(0, 97, 213, 0.15),
                        ),
 main
                      ),
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Nama Lengkap',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.person_outline, size: 20),
                              filled: true,
                              fillColor: const Color(0xFFF8F9FA),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: primaryBlue),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Nomor WhatsApp / HP',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                              filled: true,
                              fillColor: const Color(0xFFF8F9FA),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: primaryBlue),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
 Fira
                              const Text(
                                'Alamat Pengiriman',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                              InkWell(
                                onTap: _showEditAddressDialog,

                              const Icon(Icons.location_on_outlined,
                                  color: primaryBlue, size: 20),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  primaryAddr['title'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () =>
                                    _editAddressDialog(existing: primaryAddr),
 main
                                child: const Text(
                                  'Ubah Alamat >',
                                  style: TextStyle(
                                    color: primaryBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
 Fira
                            padding: const EdgeInsets.all(14),

                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
 main
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2F6FF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: const Color.fromRGBO(0, 97, 213, 0.15)),
                            ),
 Fira
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined,
                                        color: primaryBlue, size: 20),
                                    const SizedBox(width: 6),
                                    const Expanded(
                                      child: Text(
                                        'Alamat Utama',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: _showEditAddressDialog,
                                      child: const Text(
                                        'Ubah >',
                                        style: TextStyle(
                                          color: primaryBlue,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '$_displayName • ${_phoneController.text}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _addressController.text,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _saveProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryBlue,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 0,
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'SIMPAN PERUBAHAN',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextButton.icon(
                      onPressed: () => _showLogoutDialog(context),
                      icon: const Icon(Icons.logout, color: Colors.red, size: 18),
                      label: const Text(
                        'Keluar dari Akun',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,

                            child: const Text(
                              'Utama',
                              style: TextStyle(
                                color: primaryBlue,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            primaryAddr['recipient'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            primaryAddr['detail'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _editAddressDialog(isNew: true),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(
                              color: Color.fromRGBO(0, 97, 213, 0.4)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          backgroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add_circle_outline,
                            color: primaryBlue, size: 18),
                        label: const Text(
                          'Tambah Alamat Baru',
                          style: TextStyle(
                            color: primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          _isSaving ? 'MENYIMPAN...' : 'SIMPAN PERUBAHAN',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
 main
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
 Fira
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
          const routes = ['/dashboard', '/products', '/history', '/profile'];
          if (index != 3) {
            Navigator.pushReplacementNamed(context, routes[index]);

              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: () => _showLogoutDialog(context),
                icon: const Icon(Icons.logout, color: Colors.red, size: 18),
                label: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 0) {
            Navigator.pushReplacementNamed(context, '/dashboard');
          } else if (index == 1) {
            Navigator.pushReplacementNamed(context, '/products');
          } else if (index == 2) {
            Navigator.pushReplacementNamed(context, '/history');
 main
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: primaryBlue,
        unselectedItemColor: Colors.grey.shade500,
        showUnselectedLabels: true,
        selectedFontSize: 11,
        unselectedFontSize: 11,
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
    );
  }
 Fira

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Keluar Akun'),
          content: const Text('Apakah Anda yakin ingin keluar dari akun GalonKu?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ApiConfig.clearSession();
                if (!mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                    this.context, '/login', (route) => false);
              },
              child: const Text('Keluar', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

 main
}