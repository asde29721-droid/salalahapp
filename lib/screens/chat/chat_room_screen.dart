import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatRoomScreen extends StatefulWidget {
  final String receiverEmail;
  final String receiverId;

  const ChatRoomScreen({
    super.key,
    required this.receiverEmail,
    required this.receiverId,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  static const Color _primaryTeal = Color(0xFF075E54);
  static const Color _chatBackground = Color(0xFFECE5DD);
  static const Color _myBubbleGreen = Color(0xFFDCF8C6);
  static const Color _sendButtonGreen = Color(0xFF25D366);

  final TextEditingController _msgController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(User currentUser) async {
    final msg = _msgController.text.trim();
    if (msg.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _msgController.clear();

    try {
      await FirebaseFirestore.instance.collection('messages').add({
        'senderId': currentUser.uid,
        'senderEmail': currentUser.email ?? '',
        'receiverId': widget.receiverId,
        'message': msg,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الرسالة، حاول مجدداً')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showComingSoonNotice(String featureName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$featureName سيُضاف في خطوة مستقلة بعد تثبيت الرسائل النصية'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(child: Text('يرجى تسجيل الدخول')),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _chatBackground,
        appBar: AppBar(
          backgroundColor: _primaryTeal,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.receiverEmail,
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
              const Text(
                'متصل الآن',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.call, color: Colors.white),
              tooltip: 'اتصال صوتي',
              onPressed: () => _showComingSoonNotice('الاتصال الصوتي'),
            ),
            IconButton(
              icon: const Icon(Icons.videocam, color: Colors.white),
              tooltip: 'اتصال فيديو',
              onPressed: () => _showComingSoonNotice('اتصال الفيديو'),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('messages')
                    .where('senderId',
                        whereIn: [currentUser.uid, widget.receiverId])
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'تعذر تحميل الرسائل حالياً',
                        style: TextStyle(color: Colors.black54),
                      ),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? const [];
                  final messages = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>?;
                    final senderId = data?['senderId'];
                    final receiverId = data?['receiverId'];
                    return (senderId == currentUser.uid &&
                            receiverId == widget.receiverId) ||
                        (senderId == widget.receiverId &&
                            receiverId == currentUser.uid);
                  }).toList();

                  if (messages.isEmpty) {
                    return const Center(
                      child: Text(
                        'ابدأ المحادثة بإرسال أول رسالة',
                        style: TextStyle(color: Colors.black54),
                      ),
                    );
                  }

                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(10),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final data =
                          messages[index].data() as Map<String, dynamic>?;
                      final isMe = data?['senderId'] == currentUser.uid;
                      final messageText = (data?['message'] as String?) ?? '';

                      return Align(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isMe ? _myBubbleGreen : Colors.white,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Text(
                            messageText,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              color: Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: _msgController,
                        decoration: const InputDecoration(
                          hintText: 'اكتب رسالة...',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(currentUser),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: _sendButtonGreen,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: () => _sendMessage(currentUser),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
