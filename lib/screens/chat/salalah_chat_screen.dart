Widget _buildUsersList(String activeUserId) {
    return StreamBuilder<QuerySnapshot>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل قائمة المستخدمين حالياً',
              style: TextStyle(color: Colors.black54),
            ),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'لا يوجد مستخدمون آخرون حالياً',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        final users = docs.where((doc) => doc.id != activeUserId).toList();
        if (users.isEmpty) {
          return const Center(
            child: Text(
              'أنت المستخدم الوحيد المسجل حالياً',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final userDoc = users[index];
            final data = userDoc.data();
            final email = (data['email'] as String?)?.trim() ?? '';
            final displayTitle =
                email.isNotEmpty ? email : 'مستخدم غير معروف';
            final initial =
                displayTitle.isNotEmpty ? displayTitle[0].toUpperCase() : '?';

            return ListTile(
              leading: CircleAvatar(
                backgroundColor: _primaryTeal,
                child: Text(
                  initial,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(
                displayTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              subtitle: const Text(
                'اضغط لبدء المحادثة',
                style: TextStyle(color: Colors.grey),
              ),
              onTap: () => _openChatWithUser(
                receiverId: userDoc.id,
                receiverEmail: displayTitle,
              ),
            );
          },
        );
      },
    );
  }
