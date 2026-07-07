import 'package:flutter/material.dart';

class QuestionSuggestions extends StatelessWidget {
  final void Function(String question) onSuggestionTap;

  const QuestionSuggestions({super.key, required this.onSuggestionTap});

  static const List<Map<String, dynamic>> _suggestions = [
    {
      'icon': Icons.payments_outlined,
      'label': 'Quels sont les frais universitaires ?',
    },
    {
      'icon': Icons.how_to_reg_outlined,
      'label': 'Comment faire une préinscription ?',
    },
    {
      'icon': Icons.calendar_month_outlined,
      'label': 'Quel est le calendrier académique ?',
    },
    {
      'icon': Icons.folder_outlined,
      'label': 'Quelles pièces constituer pour le dossier ?',
    },
    {
      'icon': Icons.location_on_outlined,
      'label': 'Où se trouve la faculté sur le campus ?',
    },
    {
      'icon': Icons.meeting_room_outlined,
      'label': 'Quelles sont les salles et amphis disponibles ?',
    },
    {
      'icon': Icons.schedule_outlined,
      'label': 'Quand commencent les cours ce semestre ?',
    },
    {
      'icon': Icons.info_outline,
      'label': 'Comment contacter le secrétariat ?',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 10),
          child: Text(
            "Questions fréquentes",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade400,
              letterSpacing: 0.6,
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _suggestions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final s = _suggestions[index];
              return _SuggestionChip(
                icon: s['icon'] as IconData,
                label: s['label'] as String,
                onTap: () => onSuggestionTap(s['label'] as String),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SuggestionChip extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SuggestionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<_SuggestionChip> createState() => _SuggestionChipState();
}

class _SuggestionChipState extends State<_SuggestionChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 0),
        decoration: BoxDecoration(
          color: _pressed ? const Color(0xFFDDE8FF) : const Color(0xFFEDF2FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _pressed
                ? const Color(0xFF1a6fff)
                : const Color(0xFFC7D8FF),
            width: 1.3,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.icon,
              size: 14,
              color: _pressed
                  ? const Color(0xFF0d47d9)
                  : const Color(0xFF1a6fff),
            ),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 12.5,
                color: _pressed
                    ? const Color(0xFF0d47d9)
                    : const Color(0xFF1a6fff),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}