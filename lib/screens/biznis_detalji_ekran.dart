import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'chat_thread_ekran.dart';
import 'chat_service.dart';

class BiznisDetaljiEkran extends StatelessWidget {
  final String biznisId;

  const BiznisDetaljiEkran({super.key, required this.biznisId});

  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);

  Future<void> _pozovi(String telefon) async {
    final cleaned = telefon.replaceAll(' ', '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    await launchUrl(uri);
  }

  Future<void> _otvoriChat({
    required BuildContext context,
    required String otherUserId,
    required String otherUserName,
    required String businessId,
    required String businessName,
    required String businessImageUrl,
  }) async {
    final chatId = await ChatService.getOrCreateChat(
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      businessId: businessId,
      businessName: businessName,
      businessImageUrl: businessImageUrl,
    );

    if (chatId == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatThreadEkran(
          chatId: chatId,
          otherUserId: otherUserId,
          otherUserName: businessName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String? uid = user?.uid;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Detalji biznisa',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('biznisi')
            .doc(biznisId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _goldColor),
            );
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Greška pri učitavanju biznisa.',
                style: TextStyle(color: _secondaryText),
              ),
            );
          }

          final data = snapshot.data!.data() ?? <String, dynamic>{};

          String _safeString(dynamic v) {
            if (v is String) return v;
            if (v == null) return '';
            return v.toString();
          }

          final naziv = _safeString(data['naziv']);
          final vlasnikIme = _safeString(data['vlasnikIme']);
          final telefon = _safeString(data['telefon']);
          final grupa = _safeString(data['grupa']);
          final kategorija = _safeString(data['kategorija']);
          final kanton = _safeString(data['kanton']);
          final grad = _safeString(data['grad']);
          final slikaUrl = _safeString(data['slikaUrl']);
          final ownerUid = _safeString(data['ownerUid']);

          final String radnoVrijeme = _safeString(data['radnoVrijeme']);
          final String biografija = _safeString(data['biografija']);
          final List<dynamic> gList = data['galerijaSlika'] ?? [];
          final List<String> galerijaSlika = gList.whereType<String>().toList();

          final String displayName = naziv.isNotEmpty
              ? naziv
              : (vlasnikIme.isNotEmpty ? vlasnikIme : '(bez naziva)');
          final bool prikaziImeMajstora =
              naziv.isNotEmpty && vlasnikIme.isNotEmpty;

          DocumentReference<Map<String, dynamic>>? favRef;
          if (uid != null) {
            favRef = FirebaseFirestore.instance
                .collection('userFavorites')
                .doc(uid)
                .collection('biznisi')
                .doc(biznisId);
          }

          // Drugi fetch: user dokument za vlasnika (da dobijemo isPremium)
          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: ownerUid.isEmpty
                ? null
                : FirebaseFirestore.instance
                      .collection('users')
                      .doc(ownerUid)
                      .get(),
            builder: (context, userSnap) {
              bool isPremiumUser = false;
              if (userSnap.hasData && userSnap.data != null) {
                final uData = userSnap.data!.data() ?? {};
                final val = uData['isPremium'];
                isPremiumUser = (val is bool) ? val : false;
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profilna slika
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: Colors.grey[800],
                      backgroundImage: slikaUrl.isNotEmpty
                          ? NetworkImage(slikaUrl)
                          : null,
                      child: slikaUrl.isEmpty
                          ? const Icon(Icons.store, color: _goldColor, size: 40)
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // Naziv + kruna
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _textColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isPremiumUser) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.emoji_events,
                            color: _goldColor,
                            size: 20,
                          ),
                        ],
                      ],
                    ),
                    if (isPremiumUser) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _goldColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _goldColor, width: 0.7),
                        ),
                        child: const Text(
                          'PREMIUM PROFIL',
                          style: TextStyle(
                            color: _goldColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (prikaziImeMajstora) ...[
                      const SizedBox(height: 4),
                      Text(
                        vlasnikIme,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _secondaryText,
                          fontSize: 14,
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Poziv
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _goldColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: telefon.isEmpty
                            ? null
                            : () => _pozovi(telefon),
                        icon: const Icon(Icons.phone),
                        label: const Text(
                          'Pozovi',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Chat
                    if (uid != null && ownerUid.isNotEmpty && uid != ownerUid)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: _goldColor,
                            side: const BorderSide(color: _goldColor),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            await _otvoriChat(
                              context: context,
                              otherUserId: ownerUid,
                              otherUserName: vlasnikIme.isNotEmpty
                                  ? vlasnikIme
                                  : displayName,
                              businessId: biznisId,
                              businessName: displayName,
                              businessImageUrl: slikaUrl,
                            );
                          },
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: const Text(
                            'Pošalji poruku',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),
                    const Divider(color: _secondaryText),
                    const SizedBox(height: 16),

                    // Osnovne informacije
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Usluga:',
                            style: TextStyle(
                              color: _textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$grupa • $kategorija',
                            style: const TextStyle(
                              color: _secondaryText,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Lokacija:',
                            style: TextStyle(
                              color: _textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$grad, $kanton',
                            style: const TextStyle(
                              color: _secondaryText,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // PREMIUM: radno vrijeme + bio
                    if (isPremiumUser &&
                        (radnoVrijeme.isNotEmpty || biografija.isNotEmpty))
                      const SizedBox(height: 24),
                    if (isPremiumUser && radnoVrijeme.isNotEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Radno vrijeme:',
                              style: TextStyle(
                                color: _textColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              radnoVrijeme,
                              style: const TextStyle(
                                color: _secondaryText,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (isPremiumUser && biografija.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'O nama:',
                              style: TextStyle(
                                color: _textColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              biografija,
                              style: const TextStyle(
                                color: _secondaryText,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // PREMIUM: galerija slika
                    if (isPremiumUser && galerijaSlika.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Galerija radova:',
                              style: TextStyle(
                                color: _textColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: galerijaSlika.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                  ),
                              itemBuilder: (ctx, i) {
                                final url = galerijaSlika[i];
                                final tag = 'galerija_${biznisId}_$i';
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => FullScreenImageScreen(
                                          imageUrl: url,
                                          heroTag: tag,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Hero(
                                    tag: tag,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        url,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Favoriti
                    if (uid != null && favRef != null)
                      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: favRef.snapshots(),
                        builder: (context, favSnap) {
                          final bool isFav = favSnap.data?.exists ?? false;
                          final String buttonText = isFav
                              ? 'Ukloni iz mojih favorita'
                              : 'Dodaj u moje favorite';

                          return SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _goldColor,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () async {
                                try {
                                  if (isFav) {
                                    await favRef!.delete();
                                  } else {
                                    await favRef!.set({
                                      'createdAt': FieldValue.serverTimestamp(),
                                    });
                                  }
                                } catch (_) {}
                              },
                              child: Text(
                                buttonText,
                                style: const TextStyle(fontSize: 16),
                              ),
                            ),
                          );
                        },
                      )
                    else
                      const SizedBox.shrink(),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class FullScreenImageScreen extends StatelessWidget {
  final String imageUrl;
  final String heroTag;

  const FullScreenImageScreen({
    super.key,
    required this.imageUrl,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Hero(
          tag: heroTag,
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: Image.network(imageUrl),
          ),
        ),
      ),
    );
  }
}
