import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  /// Vrati chatId za razgovor između trenutnog usera i otherUserId.
  /// Ako chat ne postoji, kreira novi i vrati njegov ID.
  static Future<String?> getOrCreateChat({
    required String otherUserId,
    required String otherUserName,
    required String businessId, // ID dokumenta u "biznisi"
    required String businessName, // naziv biznisa
    required String businessImageUrl, // slikaUrl iz "biznisi"
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return null;

    final myUid = currentUser.uid;

    // 1. Pronađi postojeći chat gdje su oba usera u "users" array.
    final existing = await _firestore
        .collection('chats')
        .where('users', arrayContains: myUid)
        .get();

    for (final doc in existing.docs) {
      final data = doc.data();
      final users = (data['users'] ?? []) as List<dynamic>;
      if (users.contains(otherUserId)) {
        // već postoji chat između ova dva usera
        return doc.id;
      }
    }

    // 2. Ako ne postoji, kreiraj novi chat.
    final currentUserName =
        currentUser.displayName ?? currentUser.email ?? 'Korisnik';

    final chatRef = await _firestore.collection('chats').add({
      'users': [myUid, otherUserId],
      'userNames': {myUid: currentUserName, otherUserId: otherUserName},
      'lastMessage': '',
      'updatedAt': FieldValue.serverTimestamp(),
      // direktni podaci o biznisu za inbox
      'businessId': businessId,
      'businessName': businessName,
      'businessImageUrl': businessImageUrl,
      // unread mapa: kod novog chata niko još nema nepročitanih
      'unread': {myUid: false, otherUserId: false},
    });

    return chatRef.id;
  }

  /// Pošalji poruku u dati chat i označi da drugi user ima nepročitano.
  static Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final myUid = currentUser.uid;

    // 1) Učitaj chat da nađeš drugog usera
    final chatSnap = await _firestore.collection('chats').doc(chatId).get();
    if (!chatSnap.exists) return;

    final data = chatSnap.data() as Map<String, dynamic>;
    final users = (data['users'] ?? []) as List<dynamic>;
    if (users.length != 2) return;

    final String otherUid = users.first == myUid
        ? users[1] as String
        : users[0] as String;

    // 2) Dodaj poruku u subkolekciju "messages"
    final messagesRef = _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages');

    await messagesRef.add({
      'text': text,
      'senderId': myUid,
      'createdAt': FieldValue.serverTimestamp(),
      // možeš ovdje kasnije dodati "read": false ako želiš po poruci
    });

    // 3) Ažuriraj chat summary: lastMessage, updatedAt, unread za primaoca
    await _firestore.collection('chats').doc(chatId).update({
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
      'unread.$otherUid': true,
    });
  }

  /// Označi da je trenutni user pročitao sve u ovom chatu.
  static Future<void> markChatReadForCurrentUser(String chatId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    await _firestore.collection('chats').doc(chatId).update({
      'unread.${currentUser.uid}': false,
    });
  }

  /// Stream: da li trenutni user ima barem jedan chat sa nepročitanim porukama.
  static Stream<bool> hasUnreadChatsStream() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      // ako nema usera, nema ni badge-a
      return Stream<bool>.value(false);
    }

    final uid = currentUser.uid;

    return _firestore
        .collection('chats')
        .where('users', arrayContains: uid)
        .where('unread.$uid', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.isNotEmpty);
  }
}
