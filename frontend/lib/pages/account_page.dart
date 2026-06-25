import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_messages.dart';
import '../services/account_service.dart';
import '../services/auth_service.dart';
import '../main.dart';
import 'login_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String _name = '';
  String _email = '';
  String _createdAt = '';
  int _conversationCount = 0;
  bool _isLoading = true;
  bool _isDark = false;

  static const List<Color> _avatarColors = [
    Color(0xFF1a6fff),
    Color(0xFF0d9488),
    Color(0xFFea580c),
    Color(0xFF7c3aed),
    Color(0xFFdb2777),
    Color(0xFF16a34a),
    Color(0xFFca8a04),
    Color(0xFF0891b2),
  ];

  Color get _headerColor {
    if (_name.isEmpty) return const Color(0xFF6b7280);
    return _avatarColors[_name.codeUnitAt(0) % _avatarColors.length];
  }

  Color get _headerColorDark {
    final base = _headerColor;
    return Color.fromARGB(
      255,
      (base.red * 0.75).round(),
      (base.green * 0.75).round(),
      (base.blue * 0.75).round(),
    );
  }

  String get _initiale => _name.isNotEmpty ? _name[0].toUpperCase() : '?';

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    final data = await AccountService.getAccount();
    if (data != null && mounted) {
      final raw = data['created_at'] as String;
      final date = DateTime.tryParse(raw);
      final formatted = date != null
          ? '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
          : raw;
      setState(() {
        _name = data['name'] ?? '';
        _email = data['email'] ?? '';
        _createdAt = formatted;
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() => _isLoading = false);
      _showSnackBar(AppMessages.accountLoadError);
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Modifier le nom",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: "Nouveau nom",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF1a6fff),
                width: 1.8,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty) return;
              Navigator.pop(context);
              final ok = await AccountService.updateUsername(newName);
              if (!mounted) return;
              if (ok) {
                await AuthService.saveSession(
                  token: (await AuthService.getToken())!,
                  name: newName,
                  email: _email,
                );
                setState(() => _name = newName);
                _showSnackBar(AppMessages.accountNameUpdated, isError: false);
              } else {
                _showSnackBar(AppMessages.accountNameError);
              }
            },
            child: const Text(
              "Enregistrer",
              style: TextStyle(
                color: Color(0xFF1a6fff),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Changer le mot de passe",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _pwField(
                ctrl: currentCtrl,
                label: "Mot de passe actuel",
                obscure: obscureCurrent,
                toggle: () => setLocal(() => obscureCurrent = !obscureCurrent),
              ),
              const SizedBox(height: 12),
              _pwField(
                ctrl: newCtrl,
                label: "Nouveau mot de passe",
                obscure: obscureNew,
                toggle: () => setLocal(() => obscureNew = !obscureNew),
              ),
              const SizedBox(height: 12),
              _pwField(
                ctrl: confirmCtrl,
                label: "Confirmer le mot de passe",
                obscure: obscureConfirm,
                toggle: () => setLocal(() => obscureConfirm = !obscureConfirm),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Annuler"),
            ),
            TextButton(
              onPressed: () async {
                if (newCtrl.text != confirmCtrl.text) {
                  _showSnackBar(AppMessages.registerPasswordMismatch);
                  return;
                }
                Navigator.pop(ctx);
                final error = await AccountService.updatePassword(
                  currentPassword: currentCtrl.text,
                  newPassword: newCtrl.text,
                );
                if (!mounted) return;
                if (error == null) {
                  _showSnackBar(
                    AppMessages.accountPasswordUpdated,
                    isError: false,
                  );
                } else {
                  _showSnackBar(_friendlyPasswordError(error));
                }
              },
              child: const Text(
                "Enregistrer",
                style: TextStyle(
                  color: Color(0xFF1a6fff),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pwField({
    required TextEditingController ctrl,
    required String label,
    required bool obscure,
    required VoidCallback toggle,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF1a6fff), width: 1.8),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
          onPressed: toggle,
        ),
      ),
    );
  }

  String _friendlyPasswordError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('actuel') || lower.contains('incorrect'))
      return AppMessages.accountPasswordWrong;
    if (lower.contains('différent') || lower.contains('different'))
      return AppMessages.accountPasswordSame;
    if (lower.contains('6') || lower.contains('caractère'))
      return AppMessages.accountPasswordTooShort;
    return raw;
  }

  void _showDeleteAllConversationsDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Effacer toutes les discussions",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          "Cette action supprimera définitivement toutes tes conversations. Elle est irréversible.",
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final error = await AccountService.deleteAllConversations();
              if (!mounted) return;
              if (error == null) {
                _showSnackBar(
                  AppMessages.conversationsDeleteAllSuccess,
                  isError: false,
                );
                Navigator.pop(context, 'refresh');
              } else {
                _showSnackBar(AppMessages.conversationsDeleteAllError);
              }
            },
            child: const Text(
              "Tout supprimer",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    final controller = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Supprimer le compte",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFCDD2)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.red,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Action irréversible. Toutes tes conversations seront supprimées.",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _pwField(
                ctrl: controller,
                label: "Confirme ton mot de passe",
                obscure: obscure,
                toggle: () => setLocal(() => obscure = !obscure),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Annuler"),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final error = await AccountService.deleteAccount(
                  controller.text,
                );
                if (!mounted) return;
                if (error == null) {
                  await AuthService.logout();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (_) => false,
                  );
                } else {
                  final friendly = error.toLowerCase().contains('incorrect')
                      ? AppMessages.accountDeleteWrongPassword
                      : AppMessages.accountDeleteError;
                  _showSnackBar(friendly);
                }
              },
              child: const Text(
                "Supprimer",
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> tiles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade500,
              letterSpacing: 1,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(
              top: BorderSide(color: Colors.grey.shade200),
              bottom: BorderSide(color: Colors.grey.shade200),
            ),
          ),
          child: Column(children: tiles),
        ),
      ],
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String label,
    String? trailing,
    Color? iconColor,
    Color? labelColor,
    Widget? trailingWidget,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: iconColor ?? const Color(0xFF374151),
        size: 22,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: labelColor ?? const Color(0xFF1a1a2e),
          fontSize: 15,
        ),
      ),
      trailing:
          trailingWidget ??
          (trailing != null
              ? Text(
                  trailing,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                )
              : const Icon(Icons.chevron_right, color: Color(0xFF9ca3af))),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF1a6fff),
                strokeWidth: 2.5,
              ),
            )
          : Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _buildSection("Profil", [
                        _buildTile(
                          icon: Icons.edit_outlined,
                          label: "Modifier le nom",
                          onTap: _showEditNameDialog,
                        ),
                        _buildTile(
                          icon: Icons.lock_outline,
                          label: "Changer le mot de passe",
                          onTap: _showChangePasswordDialog,
                        ),
                      ]),
                      _buildSection("Préférences", [
                        _buildTile(
                          icon: Icons.dark_mode_outlined,
                          label: "Thème sombre",
                          trailingWidget: Switch(
                            value: _isDark,
                            activeColor: const Color(0xFF1a6fff),
                            onChanged: (val) {
                              setState(() => _isDark = val);
                              StudEaseApp.of(context)?.setThemeMode(
                                val ? ThemeMode.dark : ThemeMode.light,
                              );
                            },
                          ),
                        ),
                      ]),
                      _buildSection("Gestion des données", [
                        _buildTile(
                          icon: Icons.delete_sweep_outlined,
                          label: "Effacer toutes les discussions",
                          iconColor: Colors.orange.shade700,
                          labelColor: Colors.orange.shade700,
                          trailingWidget: Icon(
                            Icons.chevron_right,
                            color: Colors.orange.shade700,
                          ),
                          onTap: _showDeleteAllConversationsDialog,
                        ),
                      ]),
                      _buildSection("À propos", [
                        _buildTile(
                          icon: Icons.info_outline,
                          label: "Version",
                          trailing: "1.0.0 (test)",
                        ),
                        _buildTile(
                          icon: Icons.language,
                          label: "Site de la faculté",
                          onTap: () async {
                            final url = Uri.parse(
                              'https://www.univ-ebolowa.cm',
                            );
                            if (await canLaunchUrl(url)) launchUrl(url);
                          },
                        ),
                      ]),
                      _buildSection("Supprimer mon compte", [
                        _buildTile(
                          icon: Icons.delete_forever_outlined,
                          label: "Supprimer mon compte",
                          iconColor: Colors.red,
                          labelColor: Colors.red,
                          trailingWidget: const Icon(
                            Icons.chevron_right,
                            color: Colors.red,
                          ),
                          onTap: _showDeleteAccountDialog,
                        ),
                      ]),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_headerColor, _headerColorDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // AppBar row
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      "Mon compte",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Avatar
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.25),
                border: Border.all(
                  color: Colors.white.withOpacity(0.6),
                  width: 2.5,
                ),
              ),
              child: Center(
                child: Text(
                  _initiale,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Nom
            Text(
              _name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 3),

            // Email
            Text(
              _email,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.75),
              ),
            ),

            const SizedBox(height: 20),

            // Stats row
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.25),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStat(
                      icon: Icons.calendar_today_outlined,
                      value: _createdAt.isEmpty ? '—' : _createdAt,
                      label: "Membre depuis",
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: Colors.white.withOpacity(0.3),
                  ),
                  Expanded(
                    child: _buildStat(
                      icon: Icons.chat_bubble_outline_rounded,
                      value: '$_conversationCount',
                      label: "Conversations",
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.85), size: 16),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.65)),
        ),
      ],
    );
  }
}
