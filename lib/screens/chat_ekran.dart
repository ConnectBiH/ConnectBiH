import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_thread_ekran.dart';

class ChatEkran extends StatelessWidget {
  const ChatEkran({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF121212),
        body: Center(
          child: Text(
            'Morate biti prijavljeni da biste koristili poruke.',
            style: TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final uid = user.uid;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        title: const Text(
          'Poruke',
          style: TextStyle(
            color: Color(0xFFFFC857),
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFFFC857)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('users', arrayContains: uid)
            .orderBy('updatedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFC857)),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Greška pri učitavanju poruka.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'Još nemate poruka.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: Color(0xFF1E1E1E)),
            itemBuilder: (context, index) {
              final chatDoc = docs[index];
              final data = chatDoc.data();

              // users
              final List<dynamic> users = data['users'] ?? [];

              // userNames mapa – cast u Map<String, dynamic>
              final dynamic userNamesRaw = data['userNames'];
              Map<String, dynamic> userNames = {};
              if (userNamesRaw is Map) {
                userNames = userNamesRaw.map(
                  (key, value) => MapEntry(key.toString(), value),
                );
              }

              // drugi korisnik u chatu (onaj koji nije trenutni)
              final otherUserId =
                  users.firstWhere((u) => u != uid, orElse: () => uid)
                      as String;

              final otherUserName =
                  userNames[otherUserId] as String? ?? 'Korisnik';

              final lastMessage = (data['lastMessage'] ?? '') as String;

              // biznis podaci – koristi se samo za avatar (ako želiš),
              // ali ne utiče na ime drugog korisnika u naslovu
              final businessImageUrl =
                  (data['businessImageUrl'] ?? '') as String;

              // unread mapa – cast u Map<String, dynamic>
              final dynamic unreadRaw = data['unread'];
              Map<String, dynamic> unreadMap = {};
              if (unreadRaw is Map) {
                unreadMap = unreadRaw.map(
                  (key, value) => MapEntry(key.toString(), value),
                );
              }
              final bool hasUnread = unreadMap[uid] == true;

              return ListTile(
                leading: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF4A4A4A),
                      backgroundImage: businessImageUrl.isNotEmpty
                          ? NetworkImage(businessImageUrl)
                          : null,
                      child: businessImageUrl.isEmpty
                          ? const Icon(Icons.person, color: Color(0xFFFFC857))
                          : null,
                    ),
                    if (hasUnread)
                      const Positioned(
                        right: -2,
                        top: -2,
                        child: CircleAvatar(
                          radius: 5,
                          backgroundColor: Color(0xFFFFC857),
                        ),
                      ),
                  ],
                ),
                // Naslov je uvijek ime drugog usera iz userNames mape
                title: Text(
                  otherUserName,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  lastMessage.isEmpty ? 'Nova poruka' : lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: hasUnread ? const Color(0xFFFFC857) : Colors.grey,
                    fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatThreadEkran(
                        chatId: chatDoc.id,
                        otherUserId: otherUserId,
                        // u thread ekran šaljemo ime drugog usera
                        otherUserName: otherUserName,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
