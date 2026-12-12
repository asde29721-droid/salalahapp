import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/broadcast_item.dart';

class BroadcastAdminCard extends StatelessWidget {
  final BroadcastItem item;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const BroadcastAdminCard({
    super.key,
    required this.item,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  static const Color _cardDark = Color(0xFF131A29);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _emerald = Color(0xFF10B981);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isActive
              ? item.category.badgeColor.withAlpha(110)
              : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: item.category.badgeColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.category.labelAr,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Switch(
                activeColor: _emerald,
                value: item.isActive,
                onChanged: onToggleActive,
              ),
              IconButton(
                icon: const Icon(Icons.edit, color: _gold, size: 20),
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.title,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (item.body.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              item.body,
              style: GoogleFonts.cairo(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
