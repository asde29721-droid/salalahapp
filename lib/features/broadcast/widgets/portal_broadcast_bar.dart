import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/broadcast_item.dart';
import '../screens/broadcast_admin_screen.dart';
import '../services/broadcast_service.dart';

class PortalBroadcastBar extends StatefulWidget {
  const PortalBroadcastBar({super.key});

  @override
  State<PortalBroadcastBar> createState() => _PortalBroadcastBarState();
}

class _PortalBroadcastBarState extends State<PortalBroadcastBar> {
  static const Color _cardDark = Color(0xFF131A29);
  static const Color _gold = Color(0xFFD4AF37);

  final BroadcastService _service = BroadcastService.instance;
  Timer? _rotationTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _rotationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() => _currentIndex++);
      }
    });
  }

  @override
  void dispose() {
    _rotationTimer?.cancel();
    super.dispose();
  }

  void _openAdmin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => const BroadcastAdminScreen(),
      ),
    );
  }

  void _showDetails(BuildContext context, BroadcastItem item) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _cardDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: item.category.badgeColor.withAlpha(140)),
            ),
            title: Row(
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
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    style: GoogleFonts.cairo(
                      color: _gold,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              item.body.isNotEmpty ? item.body : item.title,
              style: GoogleFonts.cairo(
                color: Colors.white70,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  'إغلاق',
                  style: GoogleFonts.cairo(color: _gold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _service.watchIsAuthorizedPublisher(),
      initialData: _service.isAuthorizedPublisher(),
      builder: (BuildContext context, AsyncSnapshot<bool> authSnap) {
        final bool isAdmin = authSnap.data ?? false;

        return StreamBuilder<BroadcastList>(
          stream: _service.watchActiveBroadcasts(),
          builder: (BuildContext context, AsyncSnapshot<BroadcastList> snap) {
            final BroadcastList items = snap.data ?? const <BroadcastItem>[];

            if (items.isEmpty && !isAdmin) {
              return const SizedBox.shrink();
            }

            final BroadcastItem? currentItem =
                items.isNotEmpty ? items[_currentIndex % items.length] : null;

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _cardDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: currentItem != null
                        ? currentItem.category.badgeColor.withAlpha(120)
                        : _gold.withAlpha(80),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    if (currentItem != null) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: currentItem.category.badgeColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          currentItem.category.labelAr,
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () => _showDetails(context, currentItem),
                          child: Text(
                            currentItem.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ] else
                      Expanded(
                        child: Text(
                          'لا توجد إعلانات نشطة حالياً',
                          style: GoogleFonts.cairo(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (isAdmin)
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        tooltip: 'إدارة الإعلانات',
                        icon: const Icon(
                          Icons.campaign_rounded,
                          color: _gold,
                          size: 20,
                        ),
                        onPressed: () => _openAdmin(context),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
