import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'chat_service.dart';

class ChatThreadEkran extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUserName;

  const ChatThreadEkran({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
  });

  @override
  State<ChatThreadEkran> createState() => _ChatThreadEkranState();
}

class _ChatThreadEkranState extends State<ChatThreadEkran> {
  final TextEditingController _controller = TextEditingController();

  User? get _currentUser => FirebaseAuth.instance.currentUser;
  String get _currentUid => _currentUser!.uid;

  final ImagePicker _picker = ImagePicker();
  bool _isSendingImage = false;

  @override
  void initState() {
    super.initState();
    _markMessagesAsSeen();
    // unread mapa na chats: trenutno logovani user je pročitao sve u ovom chatu
    ChatService.markChatReadForCurrentUser(widget.chatId);
  }

  // označava poruke koje su TEBI poslane kao viđene
  Future<void> _markMessagesAsSeen() async {
    if (_currentUser == null) return;

    final chatRef = FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId);

    final query = await chatRef
        .collection('messages')
        .where('senderId', isEqualTo: widget.otherUserId)
        .get();

    if (query.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();

    for (final doc in query.docs) {
      final data = doc.data();
      final List<dynamic> seenBy = (data['seenBy'] ?? []) as List<dynamic>;

      if (seenBy.contains(_currentUid)) continue;

      batch.update(doc.reference, {
        'seenBy': FieldValue.arrayUnion([_currentUid]),
      });
    }

    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        title: Text(
          widget.otherUserName,
          style: const TextStyle(
            color: Color(0xFFFFC857),
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFFFC857)),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('createdAt', descending: true)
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

                final msgs = snapshot.data?.docs ?? [];

                if (msgs.isEmpty) {
                  return const Center(
                    child: Text(
                      'Nema poruka. Počnite razgovor.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: msgs.length,
                  itemBuilder: (context, index) {
                    final data = msgs[index].data();
                    final bool isMe = data['senderId'] == _currentUid;
                    final String text = data['text'] ?? '';
                    final String type = (data['type'] ?? 'text') as String;
                    final String imageUrl = data['imageUrl'] ?? '';

                    final Timestamp? createdAtTs = data['createdAt'];
                    final DateTime? createdAt = createdAtTs?.toDate();

                    final List<dynamic> seenBy =
                        (data['seenBy'] ?? []) as List<dynamic>;

                    // vrijeme poruke
                    String timeLabel = '';
                    if (createdAt != null) {
                      final h = createdAt.hour.toString().padLeft(2, '0');
                      final m = createdAt.minute.toString().padLeft(2, '0');
                      timeLabel = '$h:$m';
                    }

                    // "Viđeno" se prikazuje SAMO NA TVOJIM PORUKAMA
                    // ako je druga strana (otherUserId) u seenBy.
                    String readLabel = '';
                    if (isMe) {
                      if (seenBy.contains(widget.otherUserId)) {
                        readLabel = 'Viđeno';
                      } else {
                        readLabel = 'Poslano';
                      }
                    }

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.only(
                          left: isMe ? 60 : 12,
                          right: isMe ? 12 : 60,
                          top: 4,
                          bottom: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? const Color(0xFFFFC857)
                              : const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: isMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (type == 'image' && imageUrl.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  imageUrl,
                                  width: 220,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Text(
                                text,
                                style: TextStyle(
                                  color: isMe ? Colors.black : Colors.white,
                                  fontSize: 15,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (timeLabel.isNotEmpty)
                                  Text(
                                    timeLabel,
                                    style: TextStyle(
                                      color: isMe
                                          ? Colors.black.withOpacity(0.7)
                                          : Colors.grey,
                                      fontSize: 11,
                                    ),
                                  ),
                                if (readLabel.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    readLabel,
                                    style: TextStyle(
                                      color: isMe
                                          ? Colors.black.withOpacity(0.7)
                                          : Colors.greenAccent.shade200,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              color: const Color(0xFF1E1E1E),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Napiši poruku...',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                      onTap: _markMessagesAsSeen,
                    ),
                  ),
                  IconButton(
                    icon: _isSendingImage
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFFFC857),
                            ),
                          )
                        : const Icon(Icons.image, color: Color(0xFFFFC857)),
                    onPressed: _isSendingImage ? null : _sendImageMessage,
                  ),
                  IconButton(
                    icon: const Icon(Icons.send, color: Color(0xFFFFC857)),
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final currentUser = _currentUser;
    if (currentUser == null) return;

    // odmah očisti input radi boljeg UX
    _controller.clear();

    // koristi ChatService da upiše poruku + lastMessage + unread za drugog usera
    await ChatService.sendMessage(chatId: widget.chatId, text: text);
  }

  Future<void> _sendImageMessage() async {
    try {
      final currentUser = _currentUser;
      if (currentUser == null) return;

      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile == null) return;

      setState(() {
        _isSendingImage = true;
      });

      final File file = File(pickedFile.path);
      final uid = currentUser.uid;

      final chatRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId);

      // prvo kreiramo novi doc ID za poruku
      final msgDocRef = chatRef.collection('messages').doc();
      final msgId = msgDocRef.id;

      // upload u Storage: chats/{chatId}/{messageId}.jpg
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('chats')
          .child(widget.chatId)
          .child('$msgId.jpg');

      await storageRef.putFile(file);
      final imageUrl = await storageRef.getDownloadURL();

      // sada kreiramo image poruku
      await msgDocRef.set({
        'text': '',
        'senderId': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'seenBy': <String>[],
        'type': 'image',
        'imageUrl': imageUrl,
      });

      // ažuriraj lastMessage + unread za drugog usera
      await ChatService.sendMessage(chatId: widget.chatId, text: '[slika]');
    } catch (e) {
      debugPrint('Greška pri slanju slike: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Greška pri slanju slike')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingImage = false;
        });
      }
    }
  }
}
