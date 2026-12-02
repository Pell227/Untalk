import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../forgot_password.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../services/auth_service.dart';
import 'gradient_button.dart';

class AccountActionsWidget extends StatefulWidget {
  const AccountActionsWidget({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
  final Set<String> _removedEmails = {};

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

    Navigator.pop(context);

    await showDialog(
      context: rootNavigator.context,
      builder: (dialogCtx) {
        bool isSending = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final cs = Theme.of(ctx).colorScheme;
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final mutedText = cs.onSurface.withValues(alpha: 0.7);

            return AlertDialog(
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
                    style: TextStyle(fontSize: 13, color: mutedText),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'Masukkan email akun',
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF2A2A2A)
                          : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: isDark
                              ? Colors.grey.shade700
                              : Colors.grey.shade300,
                        ),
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
                  child: Text('Batal', style: TextStyle(color: mutedText)),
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
            );
          },
        );
      },
    );

    emailController.dispose();
  }

  Future<void> _handleSwitchAccount({String? targetEmail}) async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);

    Navigator.pop(context);

    if (targetEmail != null && targetEmail.isNotEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text('Silakan masuk sebagai $targetEmail')),
      );
    }

    rootNavigator.push(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          playIntro: false,
          isSwitchAccount: true,
          initialEmail: targetEmail,
        ),
      ),
    );
  }

  Future<void> _handleAddAccount() async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    Navigator.pop(context);

    await showModalBottomSheet(
      context: rootNavigator.context,
      backgroundColor: Theme.of(rootNavigator.context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final onSurface = Theme.of(sheetCtx).colorScheme.onSurface;
        final mutedText = onSurface.withValues(alpha: 0.7);
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color:
                          isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'Tambah Akun',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masuk ke akun yang sudah ada atau buat akun baru',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: mutedText),
                ),
                const SizedBox(height: 18),
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      rootNavigator.push(
                        MaterialPageRoute(
                          builder: (_) => const LoginScreen(
                            playIntro: false,
                            isSwitchAccount: true,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: const Icon(Icons.login_rounded, color: Colors.white),
                    label: const Text(
                      'Masuk ke Akun yang Sudah Ada',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    rootNavigator.push(
                      MaterialPageRoute(
                        builder: (_) => const RegisterScreen(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: Color(0xFFAB1FCA)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  icon: const Icon(
                    Icons.person_add_alt_1_outlined,
                    color: Color(0xFFAB1FCA),
                  ),
                  label: const Text(
                    'Buat Akun Baru',
                    style: TextStyle(
                      color: Color(0xFFAB1FCA),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmRemoveSavedAccount(String email, String name) async {
    final displayName = name.isNotEmpty ? name : email;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final mutedText =
            Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Hapus Akun Tersimpan?'),
          content: Text(
            'Hapus $displayName ($email) dari daftar akun di perangkat ini? Kamu tetap bisa login kembali kapan saja.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Batal', style: TextStyle(color: mutedText)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'Remove',
                style: TextStyle(
                  color: Color(0xFFF87572),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _removedEmails.add(email);
      try {
        _authService.recentAccounts
            .removeWhere((item) => item['email']?.toString() == email);
      } catch (_) {}
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$email dihapus dari daftar akun.')),
    );
  }

  Future<void> _handleLogout() async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    Navigator.pop(context);

    final confirm = await showDialog<bool>(
      context: rootNavigator.context,
      builder: (ctx) {
        final mutedText = Theme.of(ctx).colorScheme.onSurface
            .withValues(alpha: 0.7);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Keluar dari UNTALK?'),
          content: const Text('Yakin ingin keluar dari akun saat ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Batal', style: TextStyle(color: mutedText)),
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
        );
      },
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
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final onSurface = cs.onSurface;
    final mutedText = onSurface.withValues(alpha: 0.7);

    final user = FirebaseAuth.instance.currentUser;
    final currentEmail = user?.email ?? 'Akun Terhubung';
    final currentName =
        (user?.displayName != null && user!.displayName!.isNotEmpty)
        ? user.displayName!
        : (user?.email?.split('@').first ?? 'Pengguna UNTALK');

    final otherAccounts = _authService.recentAccounts.where((acc) {
      final email = acc['email']?.toString() ?? '';
      return email.isNotEmpty &&
          email != user?.email &&
          !_removedEmails.contains(email);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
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
                    color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:
                      isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                  ),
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
                        backgroundColor: cs.surface,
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
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: onSurface,
                            ),
                          ),
                          Text(
                            currentEmail,
                            style: TextStyle(color: mutedText, fontSize: 12),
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

              const SizedBox(height: 8),

              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFAB1FCA).withValues(alpha: 0.12),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Color(0xFFAB1FCA),
                  ),
                ),
                title: Text(
                  'Add Account',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                subtitle: Text(
                  'Masuk ke akun lain atau daftar akun baru',
                  style: TextStyle(fontSize: 12, color: mutedText),
                ),
                onTap: _handleAddAccount,
              ),

              if (otherAccounts.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Akun Tersimpan di Perangkat',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                ...otherAccounts.map((acc) {
                  final email = acc['email']?.toString() ?? '';
                  final name = acc['name']?.toString() ?? '';
                  final initial = (name.isNotEmpty ? name : email)[0]
                      .toUpperCase();

                  return ListTile(
                    contentPadding: const EdgeInsets.only(left: 4, right: 0),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFAB1FCA)
                          .withValues(alpha: 0.12),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Color(0xFFAB1FCA),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      name.isNotEmpty ? name : email,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: onSurface,
                      ),
                    ),
                    subtitle: Text(
                      email,
                      style: TextStyle(fontSize: 12, color: mutedText),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Beralih ke akun ini',
                          icon: const Icon(
                            Icons.swap_horiz_rounded,
                            color: Color(0xFFAB1FCA),
                          ),
                          onPressed: () =>
                              _handleSwitchAccount(targetEmail: email),
                        ),
                        IconButton(
                          tooltip: 'Hapus dari daftar',
                          icon: Icon(
                            Icons.close_rounded,
                            color: mutedText,
                            size: 20,
                          ),
                          onPressed: () =>
                              _confirmRemoveSavedAccount(email, name),
                        ),
                      ],
                    ),
                    onTap: () => _handleSwitchAccount(targetEmail: email),
                  );
                }),
              ],

              const Divider(),

              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(
                  Icons.switch_account_outlined,
                  color: Color(0xFFAB1FCA),
                ),
                title: Text(
                  'Switch Account',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                subtitle: Text(
                  'Beralih ke akun lain tanpa keluar dari akun aktif',
                  style: TextStyle(fontSize: 12, color: mutedText),
                ),
                onTap: () => _handleSwitchAccount(),
              ),

              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(
                  Icons.lock_reset_outlined,
                  color: Color(0xFFAB1FCA),
                ),
                title: Text(
                  'Reset Password',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                subtitle: Text(
                  'Kirim tautan atur ulang kata sandi ke email',
                  style: TextStyle(fontSize: 12, color: mutedText),
                ),
                onTap: _handleResetPassword,
              ),

              const Divider(),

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
      ),
    );
  }
}