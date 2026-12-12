import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/call_model.dart';
import '../../services/call_service.dart';
import 'call_screen.dart';

class CallsTabView extends StatelessWidget {
  const CallsTabView({
    super.key,
    required this.currentUserName,
  });

  final String currentUserName;

  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month} - $hour:$minute';
  }

  Future<void> _redial(
    BuildContext context,
    CallService service,
    CallModel previous,
    String currentUid,
  ) async {
    final isOut = previous.isOutgoing(currentUid);
    final targetId = isOut ? previous.receiverId : previous.callerId;
    final targetName = isOut ? previous.receiverName : previous.callerName;

    final newCall = await service.startCall(
      callerName: currentUserName,
      receiverId: targetId,
      receiverName: targetName,
      type: previous.type,
    );

    if (context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CallScreen(call: newCall, isIncoming: false),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = CallService();
    final currentUid = service.currentUid ?? '';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: _bgDark,
        child: StreamBuilder<List<CallModel>>(
          stream: service.watchCallHistory(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }

            final calls = snapshot.data ?? const [];
            if (calls.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.call_outlined,
                        size: 56,
                        color: _gold.withOpacity(0.55),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'لا توجد مكالمات حديثة',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ستظهر هنا جميع مكالماتك الصوتية ومكالمات الفيديو.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: calls.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final call = calls[index];
                final isOut = call.isOutgoing(currentUid);
                final isMissed =
                    call.status == CallStatus.missed && !isOut;
                final peerName = isOut ? call.receiverName : call.callerName;

                return Card(
                  color: _cardDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: _gold.withOpacity(0.2)),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _gold.withOpacity(0.15),
                      child: const Icon(Icons.person, color: _gold),
                    ),
                    title: Text(
                      peerName,
                      style: GoogleFonts.cairo(
                        color: isMissed ? Colors.redAccent : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Row(
                      children: [
                        Icon(
                          isOut ? Icons.call_made : Icons.call_received,
                          size: 15,
                          color: isMissed
                              ? Colors.redAccent
                              : const Color(0xFF25D366),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${call.historyLabel(currentUid)} • ${_formatDate(call.createdAt)}',
                            style: GoogleFonts.cairo(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      tooltip: call.typeLabel(),
                      icon: Icon(
                        call.type == CallType.video
                            ? Icons.videocam
                            : Icons.call,
                        color: _gold,
                      ),
                      onPressed: () =>
                          _redial(context, service, call, currentUid),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
