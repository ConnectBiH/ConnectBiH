import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MojiPosloviEkran extends StatelessWidget {
  const MojiPosloviEkran({super.key});

  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _cardColor = Color(0xFF1E1E1E);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _borderGrey = Color(0xFF4A4A4A);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        backgroundColor: _backgroundColor,
        body: Center(
          child: Text(
            'Morate biti prijavljeni da biste vidjeli svoje oglase.',
            style: TextStyle(color: _secondaryText),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final uid = user.uid;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Moji oglasi',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('poslovi')
            .where('userUid', isEqualTo: uid)
            // PROBLEM: orderBy + where traži index i sve createdAt != null.
            // Za sada ga skidamo da oglasi ne nestaju.
            // .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Greška pri učitavanju oglasa.\n${snapshot.error}',
                  style: const TextStyle(color: _secondaryText),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _goldColor),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Niste još objavili nijedan oglas.',
                style: TextStyle(color: _secondaryText),
                textAlign: TextAlign.center,
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final docId = doc.id;

              final naziv = (data['naziv'] ?? '') as String;
              final telefon = (data['telefon'] ?? '') as String;
              final opis = (data['opis'] ?? '') as String;
              final kategorija = (data['kategorija'] ?? '') as String;
              final grad = (data['grad'] ?? '') as String;
              final kanton = (data['kanton'] ?? '') as String;
              final imePrezime = (data['imePrezime'] ?? '') as String;
              final status = (data['status'] ?? 'aktivno') as String;

              final displayName = naziv.isNotEmpty ? naziv : 'Oglas';

              return Container(
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderGrey),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: naziv + telefon + meni
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '$displayName - $telefon',
                            style: const TextStyle(
                              color: _textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: _secondaryText,
                            size: 20,
                          ),
                          color: _cardColor,
                          onSelected: (value) async {
                            final ref = FirebaseFirestore.instance
                                .collection('poslovi')
                                .doc(docId);

                            try {
                              if (value == 'zavrseno') {
                                await ref.update({'status': 'završeno'});
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Oglas označen kao završen',
                                      ),
                                    ),
                                  );
                                }
                              } else if (value == 'aktivno') {
                                await ref.update({'status': 'aktivno'});
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Oglas ponovo aktiviran'),
                                    ),
                                  );
                                }
                              } else if (value == 'obrisi') {
                                await ref.delete();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Oglas obrisan'),
                                    ),
                                  );
                                }
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Greška: $e')),
                                );
                              }
                            }
                          },
                          itemBuilder: (ctx) => [
                            if (status != 'završeno')
                              const PopupMenuItem<String>(
                                value: 'zavrseno',
                                child: Text(
                                  'Označi kao završeno',
                                  style: TextStyle(
                                    color: _goldColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            if (status == 'završeno')
                              const PopupMenuItem<String>(
                                value: 'aktivno',
                                child: Text(
                                  'Ponovo aktiviraj',
                                  style: TextStyle(
                                    color: _goldColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            const PopupMenuItem<String>(
                              value: 'obrisi',
                              child: Text(
                                'Obriši oglas',
                                style: TextStyle(
                                  color: _goldColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      opis,
                      style: const TextStyle(
                        color: _secondaryText,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$kategorija • $grad, $kanton',
                            style: const TextStyle(
                              color: _goldColor,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kontakt: $imePrezime',
                      style: const TextStyle(
                        color: _secondaryText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Status: $status',
                      style: TextStyle(
                        color: status == 'aktivno'
                            ? Colors.greenAccent
                            : _secondaryText,
                        fontSize: 12,
                      ),
                    ),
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
