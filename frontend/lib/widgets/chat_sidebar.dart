import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../pages/login_page.dart';
import '../pages/account_page.dart';
import '../models/conv_summary.dart';

class ChatSidebar extends StatefulWidget {
  final List<ConvSummary> conversations;
  final int? selectedConvId;
  final Function(ConvSummary) onSelect;
  final Function(ConvSummary) onDelete;
  final Function(ConvSummary, String) onRename;
  final VoidCallback onNewChat;
  final VoidCallback onClose;
  final VoidCallback onRefresh;
  final String username;
  final bool hasMore;
  final VoidCallback onLoadMore;

  const ChatSidebar({
    super.key,
    required this.conversations,
    required this.selectedConvId,
    required this.onSelect,
    required this.onDelete,
    required this.onRename,
    required this.onNewChat,
    required this.onClose,
    required this.onRefresh,
    required this.username,
    required this.hasMore,
    required this.onLoadMore,
  });

  @override
  State<ChatSidebar> createState() => _ChatSidebarState();
}

class _ChatSidebarState extends State<ChatSidebar> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100) {
      if (widget.hasMore) widget.onLoadMore();
    }
  }

  String get _initiale =>
      widget.username.isNotEmpty ? widget.username[0].toUpperCase() : '?';

  Color _avatarColor() {
    const colors = [
      Color(0xFF1a6fff),
      Color(0xFF0d47d9),
      Color(0xFF7c3aed),
      Color(0xFF059669),
      Color(0xFFea580c),
    ];
    if (widget.username.isEmpty) return const Color(0xFF6b7280);
    return colors[widget.username.codeUnitAt(0) % colors.length];
  }

  List<ConvSummary> get _filteredConversations {
    if (_searchQuery.isEmpty) return widget.conversations;
    final q = _searchQuery.toLowerCase();
    return widget.conversations
        .where((c) => c.title.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _showRenameDialog(ConvSummary conv) async {
    final controller = TextEditingController(text: conv.title);
    final confirm = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Renommer",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: "Nouveau titre",
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: Color(0xFF1a6fff), width: 1.8),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Annuler")),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, controller.text.trim()),
            child: const Text("Renommer",
                style: TextStyle(color: Color(0xFF1a6fff),
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm != null && confirm.isNotEmpty) widget.onRename(conv, confirm);
  }

  Future<void> _confirmDelete(ConvSummary conv) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Supprimer",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(
            "Supprimer « ${conv.title} » ?\nCette action est irréversible."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Annuler")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Supprimer",
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) widget.onDelete(conv);
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Déconnexion",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: const Text("Es-tu sûr de vouloir te déconnecter ?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Annuler")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Se déconnecter",
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await AuthService.logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredConversations;

    return Material(
      elevation: 0,
      child: SafeArea(
        child: Container(
          width: 272,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              right: BorderSide(color: Color(0xFFE8EFFF), width: 1.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 24,
                offset: Offset(4, 0),
              ),
            ],
          ),
          child: Column(
            children: [
              // ── Header ──
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFEEF2FF), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.school_rounded,
                          size: 16, color: Color(0xFF1a6fff)),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      "StudEase",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Color(0xFF0d1b4b),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: Color(0xFF6b7280), size: 20),
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
              ),

              // ── New chat button ──
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: GestureDetector(
                  onTap: widget.onNewChat,
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1a6fff), Color(0xFF0d47d9)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1a6fff).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded,
                            color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text(
                          "Nouvelle conversation",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Search ──
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.trim()),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Rechercher…",
                    hintStyle: TextStyle(
                        fontSize: 13, color: Colors.grey.shade400),
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 18, color: Colors.grey.shade400),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close_rounded,
                                size: 15, color: Colors.grey.shade400),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: const Color(0xFFF5F8FF),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: Color(0xFFDDE6FF), width: 1.2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: Color(0xFF1a6fff), width: 1.5),
                    ),
                  ),
                ),
              ),

              // ── Section label ──
              if (filtered.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "RÉCENTES",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade400,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),

              // ── Conversations list ──
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.chat_bubble_outline_rounded,
                                size: 36,
                                color: Colors.grey.shade300),
                            const SizedBox(height: 10),
                            Text(
                              _searchQuery.isEmpty
                                  ? "Aucune conversation"
                                  : "Aucun résultat",
                              style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        itemCount: filtered.length +
                            (widget.hasMore && _searchQuery.isEmpty
                                ? 1
                                : 0),
                        itemBuilder: (context, index) {
                          if (index == filtered.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12),
                              child: Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ),
                            );
                          }

                          final conv = filtered[index];
                          final isSelected =
                              conv.id == widget.selectedConvId;
                          final title = conv.title;
                          final qLower = _searchQuery.toLowerCase();
                          final matchIndex = _searchQuery.isEmpty
                              ? -1
                              : title.toLowerCase().indexOf(qLower);

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 1),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFEDF2FF)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 0),
                              leading: Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 15,
                                color: isSelected
                                    ? const Color(0xFF1a6fff)
                                    : Colors.grey.shade400,
                              ),
                              title: matchIndex >= 0
                                  ? RichText(
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isSelected
                                              ? const Color(0xFF0d1b4b)
                                              : const Color(0xFF374151),
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                        children: [
                                          TextSpan(
                                              text: title.substring(
                                                  0, matchIndex)),
                                          TextSpan(
                                            text: title.substring(
                                              matchIndex,
                                              matchIndex +
                                                  _searchQuery.length,
                                            ),
                                            style: const TextStyle(
                                              backgroundColor:
                                                  Color(0xFFDDE8FF),
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1a6fff),
                                            ),
                                          ),
                                          TextSpan(
                                              text: title.substring(
                                                  matchIndex +
                                                      _searchQuery.length)),
                                        ],
                                      ),
                                    )
                                  : Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isSelected
                                            ? const Color(0xFF0d1b4b)
                                            : const Color(0xFF374151),
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                              onTap: () => widget.onSelect(conv),
                              onLongPress: () =>
                                  _showRenameDialog(conv),
                              trailing: IconButton(
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: Colors.grey.shade400,
                                ),
                                onPressed: () => _confirmDelete(conv),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // ── Footer ──
              Container(
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0xFFEEF2FF), width: 1),
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 0),
                      leading: CircleAvatar(
                        radius: 17,
                        backgroundColor: _avatarColor(),
                        child: Text(
                          _initiale,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        widget.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0d1b4b),
                        ),
                      ),
                      subtitle: const Text(
                        "Mon compte",
                        style: TextStyle(
                            fontSize: 11, color: Color(0xFF6b7280)),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: Color(0xFF6b7280), size: 18),
                      onTap: () async {
                        widget.onClose();
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AccountPage()),
                        );
                        if (result == 'refresh') {
                          widget.onNewChat();
                          widget.onRefresh();
                        }
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: GestureDetector(
                        onTap: _logout,
                        child: Container(
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFFFFCDD2), width: 1.2),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout_rounded,
                                  color: Colors.red, size: 16),
                              SizedBox(width: 8),
                              Text(
                                "Se déconnecter",
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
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
    );
  }
}