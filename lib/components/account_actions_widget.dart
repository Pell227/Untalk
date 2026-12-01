import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../forgot_password.dart';
import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import 'gradient_button.dart';

class AccountActionsWidget extends StatefulWidget {
  const AccountActionsWidget({super.key});

  /// Panggil method ini untuk memunculkan menu Akun sebagai Bottom Sheet
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AccountActionsWidget(),
    );
  }

  @override
  State<AccountActionsWidget> createState() => _AccountActionsWidgetState();
}

class _AccountActionsWidgetState extends State<AccountActionsWidget> {
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _authService.saveCurrentAccountToHistory();
  }

  Future<void> _handleResetPassword() async {
    final user = FirebaseAuth.instance.currentUser;
    final emailController = TextEditingController(text: user?.email ?? '');
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);

    // Tutup bottom sheet lebih dulu agar dialog tampil bersih
    Navigator.pop(context);

    await showDialog(
      context: rootNavigator.context,
      builder: (dialogCtx) {
        bool isSending = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Reset Password',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kami akan mengirimkan tautan atur ulang kata sandi ke email berikut:',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Masukkan email akun',
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(dialogCtx);
                      rootNavigator.push(
                        MaterialPageRoute(
                          builder: (_) => const ForgotPassword(),
                        ),
                      );
                    },
                    child: const Text(
                      'Buka halaman Lupa Kata Sandi',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFAB1FCA),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSending ? null : () => Navigator.pop(dialogCtx),
                child: Text(
                  'Batal',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              SizedBox(
                width: 130,
                child: GradientButton(
                  text: 'Kirim Link',
                  isLoading: isSending,
                  onPressed: () async {
                    final email = emailController.text.trim();
                    if (email.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Alamat email tidak boleh kosong.'),
                        ),
                      );
                      return;
                    }
                    setDialogState(() => isSending = true);
                    try {
                      await _authService.resetPassword(email);
                      if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Tautan reset password dikirim ke $email',
                          ),
                        ),
                      );
                    } on FirebaseAuthException catch (e) {
                      setDialogState(() => isSending = false);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            e.message ?? 'Gagal mengirim tautan reset.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    emailController.dispose();
  }

  Future<void> _handleSwitchAccount({String? targetEmail}) async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);

    Navigator.pop(context);

    await _authService.logout();

    if (targetEmail != null && targetEmail.isNotEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Silakan masuk kembali sebagai $targetEmail'),
        ),
      );
    }

    rootNavigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _handleLogout() async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    Navigator.pop(context);

    final confirm = await showDialog<bool>(
      context: rootNavigator.context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar dari UNTALK?'),
        content: const Text('Yakin ingin keluar dari akun saat ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Log out',
              style: TextStyle(
                color: Color(0xFFF87572),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _authService.logout();
    rootNavigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final currentEmail = user?.email ?? 'Akun Terhubung';
    final currentName = (user?.displayName != null &&
            user!.displayName!.isNotEmpty)
        ? user.displayName!
        : (user?.email?.split('@').first ?? 'Pengguna UNTALK');

    final otherAccounts = _authService.recentAccounts
        .where((acc) => acc['email'] != user?.email)
        .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar atas
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Kartu Akun Aktif
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white,
                      child: Text(
                        currentName.isNotEmpty
                            ? currentName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFAB1FCA),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          currentEmail,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Aktif',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Daftar Akun Lain yang Pernah Login (jika ada)
            if (otherAccounts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Beralih ke Akun Sebelumnya',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 6),
              ...otherAccounts.map(
                (acc) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFAB1FCA).withValues(alpha: 0.12),
                    child: Text(
                      (acc['name'] ?? 'U')[0].toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFFAB1FCA),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    acc['name'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    acc['email'] ?? '',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.swap_horiz, color: Color(0xFFAB1FCA)),
                  onTap: () => _handleSwitchAccount(targetEmail: acc['email']),
                ),
              ),
            ],

            const SizedBox(height: 12),
            const Divider(),

            // 1. Tombol Switch Account
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(
                Icons.switch_account_outlined,
                color: Color(0xFFAB1FCA),
              ),
              title: const Text(
                'Switch Account',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Keluar sementara dan masuk dengan akun lain',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () => _handleSwitchAccount(),
            ),

            // 2. Tombol Reset Password
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(
                Icons.lock_reset_outlined,
                color: Color(0xFFAB1FCA),
              ),
              title: const Text(
                'Reset Password',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Kirim tautan atur ulang kata sandi ke email',
                style: TextStyle(fontSize: 12),
              ),
              onTap: _handleResetPassword,
            ),

            const Divider(),

            // 3. Tombol Logout
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFF87572),
              ),
              title: const Text(
                'Log out',
                style: TextStyle(
                  color: Color(0xFFF87572),
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: _handleLogout,
            ),
          ],
        ),
      ),
    );
  }
}