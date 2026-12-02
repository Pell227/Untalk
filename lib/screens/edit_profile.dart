import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../components/gradient_button.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/media_firestore_service.dart';
import '../services/user_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _subnameController = TextEditingController();
  final _bioController = TextEditingController();

  final _passwordFormKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _authService = AuthService();
  final _userService = UserService();
  final _mediaFirestoreService = MediaFirestoreService();
  final _picker = ImagePicker();

  bool _isLoadingProfile = true;
  bool _isSaving = false;
  bool _isChangingPassword = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;

  File? _pickedAvatarFile;
  File? _pickedCoverFile;
  String? _currentPhotoUrl;
  String? _currentCoverUrl;

  bool get _isEmailPasswordUser {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    return user.providerData.any((info) => info.providerId == 'password');
  }

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  Future<void> _loadCurrentProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoadingProfile = false);
      return;
    }

    try {
      final model = await _userService.watchUser(user.uid).first;
      if (!mounted) return;

      final fallbackName =
          (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? '');

      _nameController.text = (model?.name.isNotEmpty ?? false)
          ? model!.name
          : fallbackName;
      _subnameController.text = model?.altName ?? '';
      _bioController.text = model?.bio ?? '';
      _currentPhotoUrl = model?.photoUrl ?? user.photoURL;
      _currentCoverUrl = model?.coverUrl;
    } catch (_) {
      if (!mounted) return;
      _nameController.text =
          user.displayName ?? user.email?.split('@').first ?? '';
      _currentPhotoUrl = user.photoURL;
    } finally {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  Future<void> _pickAvatar() async {
    if (_isSaving) return;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _pickedAvatarFile = File(picked.path);
    });
  }

  Future<void> _pickCover() async {
    if (_isSaving) return;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _pickedCoverFile = File(picked.path);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subnameController.dispose();
    _bioController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final name = _nameController.text.trim();
    final subname = _subnameController.text.trim();
    final bio = _bioController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama tidak boleh kosong.')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      String? uploadedPhotoUrl = _currentPhotoUrl;
      String? uploadedCoverUrl = _currentCoverUrl;

      if (_pickedAvatarFile != null) {
        uploadedPhotoUrl = await _mediaFirestoreService.updateUserPhotoUrl(
          imageFile: _pickedAvatarFile!,
          uid: user.uid,
        );
      }

      if (_pickedCoverFile != null) {
        uploadedCoverUrl = await _mediaFirestoreService.updateUserCoverUrl(
          imageFile: _pickedCoverFile!,
          uid: user.uid,
        );
      }

      await _userService.updateProfile(
        uid: user.uid,
        name: name,
        altName: subname,
        bio: bio,
        photoUrl: uploadedPhotoUrl,
        coverUrl: uploadedCoverUrl,
      );

      if (user.displayName != name) {
        await user.updateDisplayName(name);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan!')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan profil: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleChangePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    setState(() => _isChangingPassword = true);
    try {
      await _authService.changePassword(
        currentPassword: _currentPasswordController.text.trim(),
        newPassword: _newPasswordController.text.trim(),
      );

      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui!')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String pesan = 'Gagal mengganti kata sandi.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        pesan = 'Kata sandi lama tidak sesuai.';
      } else if (e.code == 'weak-password') {
        pesan = 'Kata sandi baru terlalu lemah (minimal 6 karakter).';
      } else if (e.code == 'requires-recent-login') {
        pesan = 'Sesi terlalu lama. Silakan logout dan login ulang terlebih dahulu.';
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(pesan)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  Widget _buildBoxField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = isDark
        ? const Color(0xFF1E1E1E)
        : Colors.white.withValues(alpha: 0.92);
    final borderColor = isDark
        ? Colors.white24
        : const Color(0xFFAB1FCA).withValues(alpha: 0.25);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: fillColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFAB1FCA),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? avatarProvider;
    if (_pickedAvatarFile != null) {
      avatarProvider = FileImage(_pickedAvatarFile!);
    } else if (_currentPhotoUrl != null && _currentPhotoUrl!.isNotEmpty) {
      avatarProvider = NetworkImage(_currentPhotoUrl!);
    }

    ImageProvider? coverProvider;
    if (_pickedCoverFile != null) {
      coverProvider = FileImage(_pickedCoverFile!);
    } else if (_currentCoverUrl != null && _currentCoverUrl!.isNotEmpty) {
      coverProvider = NetworkImage(_currentCoverUrl!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Simpan',
                    style: TextStyle(
                      color: Color(0xFFAB1FCA),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pickCover,
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(16),
                        image: coverProvider != null
                            ? DecorationImage(
                                image: coverProvider,
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: Stack(
                        children: [
                          if (coverProvider == null)
                            const Center(
                              child: Text(
                                'Ketuk untuk memilih foto cover',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFAB1FCA),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _pickAvatar,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 42,
                                backgroundColor: Colors.grey[200],
                                backgroundImage: avatarProvider,
                                child: avatarProvider == null
                                    ? const Icon(Icons.person, size: 36)
                                    : null,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFAB1FCA),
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
                          const SizedBox(width: 12),
                          const Text(
                            'Ganti Foto Profil',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFAB1FCA),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildBoxField(
                    controller: _nameController,
                    label: 'Nama',
                    hint: 'Masukkan nama tampilan',
                  ),
                  const SizedBox(height: 14),
                  _buildBoxField(
                    controller: _subnameController,
                    label: 'Subname / Nama Alternatif',
                    hint: 'Masukkan nama alternatif',
                  ),
                  const SizedBox(height: 14),
                  _buildBoxField(
                    controller: _bioController,
                    label: 'Bio',
                    hint: 'Tulis bio singkatmu...',
                    maxLines: 3,
                  ),
                  if (_isEmailPasswordUser) ...[
                    const SizedBox(height: 32),
                    const Divider(),
                    const SizedBox(height: 16),
                    const Text(
                      'Ganti Kata Sandi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Form(
                      key: _passwordFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _currentPasswordController,
                            obscureText: _obscureCurrent,
                            decoration: InputDecoration(
                              labelText: 'Kata Sandi Lama',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureCurrent
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(
                                    () => _obscureCurrent = !_obscureCurrent,
                                  );
                                },
                              ),
                            ),
                            validator: (v) => (v == null || v.isEmpty)
                                ? 'Masukkan kata sandi lama'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _newPasswordController,
                            obscureText: _obscureNew,
                            decoration: InputDecoration(
                              labelText: 'Kata Sandi Baru',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureNew
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() => _obscureNew = !_obscureNew);
                                },
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Masukkan kata sandi baru';
                              }
                              if (v.length < 6) {
                                return 'Minimal 6 karakter';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureNew,
                            decoration: const InputDecoration(
                              labelText: 'Konfirmasi Kata Sandi Baru',
                            ),
                            validator: (v) {
                              if (v != _newPasswordController.text) {
                                return 'Konfirmasi kata sandi tidak cocok';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          GradientButton(
                            text: 'Perbarui Kata Sandi',
                            isLoading: _isChangingPassword,
                            onPressed: _handleChangePassword,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
