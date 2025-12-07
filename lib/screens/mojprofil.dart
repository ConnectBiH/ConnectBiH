import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'biznis_detalji_ekran.dart';
import 'auth_ekran.dart';
import 'pocetni_ekran.dart';
import 'nav_wrapper.dart';
import 'registruj_biznis_ekran.dart';
import 'uredi_biznis_ekran.dart';
import 'moji_poslovi_ekran.dart';

class MojProfil extends StatelessWidget {
  final User? user;

  const MojProfil({super.key, required this.user});

  static const backgroundColor = Color(0xFF121212);
  static const textColor = Colors.white;
  static const secondaryText = Colors.grey;
  static const goldColor = Color(0xFFFFC857);
  static const cardColor = Color(0xFF1E1E1E);
  static const borderGrey = Color(0xFF4A4A4A);

  Future<void> _odjaviSe(BuildContext context) async {
    final potvrda = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: backgroundColor,
        title: const Text('Odjava', style: TextStyle(color: goldColor)),
        content: const Text(
          'Da li ste sigurni da se želite odjaviti?',
          style: TextStyle(color: textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Ne', style: TextStyle(color: secondaryText)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Da', style: TextStyle(color: goldColor)),
          ),
        ],
      ),
    );

    if (potvrda != true) return;

    await FirebaseAuth.instance.signOut();

    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PocetniEkran()),
      (route) => false,
    );
  }

  Future<void> _obrisiProfil(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final potvrda = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: backgroundColor,
          title: const Text(
            'Brisanje profila',
            style: TextStyle(color: goldColor),
          ),
          content: const Text(
            'Ovom akcijom trajno brišete svoj korisnički profil, '
            'povezani biznis i pristup aplikaciji.\n\n'
            'Da li ste sigurni?',
            style: TextStyle(color: textColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Otkaži',
                style: TextStyle(color: secondaryText),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Obriši', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (potvrda != true) return;

    try {
      final query = await FirebaseFirestore.instance
          .collection('biznisi')
          .where('ownerUid', isEqualTo: user.uid)
          .get();

      for (final doc in query.docs) {
        await doc.reference.delete();
      }

      await user.delete();

      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthEkran()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      if (e.code == 'requires-recent-login') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Za brisanje profila potrebno je da se ponovo prijavite, pa pokušajte ponovo.',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Greška pri brisanju profila: ${e.message}')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Greška pri brisanju profila: $e')),
      );
    }
  }

  Future<void> _handlePremiumTap(
    BuildContext context, {
    required bool isPremium,
  }) async {
    final msg = isPremium
        ? 'Otkazivanje Premium pretplate će biti dostupno uskoro.'
        : 'Aktivacija Premium profila će biti dostupna uskoro.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          title: const Text(
            'Profil',
            style: TextStyle(color: goldColor, fontWeight: FontWeight.w600),
          ),
          iconTheme: const IconThemeData(color: goldColor),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Niste prijavljeni.',
                  style: TextStyle(color: textColor, fontSize: 18),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Prijavite se ili registrujte profil da biste '
                  'mogli registrovati i uređivati biznis.',
                  style: TextStyle(color: secondaryText),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: goldColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AuthEkran()),
                    );
                  },
                  child: const Text('Prijava / Registracija'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final uid = user!.uid;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: const Text(
          'Moj profil',
          style: TextStyle(color: goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: goldColor),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, userSnap) {
          bool isPremium = false;
          if (userSnap.hasData && userSnap.data != null) {
            final data = userSnap.data!.data() ?? {};
            final val = data['isPremium'];
            isPremium = (val is bool) ? val : false;
          }

          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Korisnički račun',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          user!.email ?? '(bez emaila)',
                          style: const TextStyle(color: goldColor),
                        ),
                        const SizedBox(height: 24),

                        // MOJ BIZNIS
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: goldColor,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const BiznisTab(),
                                ),
                              );
                            },
                            child: const Text('Moj biznis'),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // MOJI OGLASI
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade900,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MojiPosloviEkran(),
                                ),
                              );
                            },
                            child: const Text('Moji oglasi'),
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Moji favoriti',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),

                        SizedBox(
                          height: 140,
                          child:
                              StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>
                              >(
                                stream: FirebaseFirestore.instance
                                    .collection('userFavorites')
                                    .doc(uid)
                                    .collection('biznisi')
                                    .orderBy('createdAt', descending: true)
                                    .limit(10)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Center(
                                      child: CircularProgressIndicator(
                                        color: goldColor,
                                      ),
                                    );
                                  }

                                  if (snapshot.hasError) {
                                    return const Center(
                                      child: Text(
                                        'Greška pri učitavanju favorita.',
                                        style: TextStyle(color: secondaryText),
                                      ),
                                    );
                                  }

                                  final favDocs = snapshot.data?.docs ?? [];

                                  if (favDocs.isEmpty) {
                                    return const Center(
                                      child: Text(
                                        'Još nemate favorita.',
                                        style: TextStyle(color: secondaryText),
                                      ),
                                    );
                                  }

                                  return ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: favDocs.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (context, index) {
                                      final favDoc = favDocs[index];
                                      final biznisId = favDoc.id;

                                      return FutureBuilder<
                                        DocumentSnapshot<Map<String, dynamic>>
                                      >(
                                        future: FirebaseFirestore.instance
                                            .collection('biznisi')
                                            .doc(biznisId)
                                            .get(),
                                        builder: (context, bizSnap) {
                                          if (!bizSnap.hasData ||
                                              !bizSnap.data!.exists) {
                                            return const SizedBox.shrink();
                                          }

                                          final data = bizSnap.data!.data()!;
                                          final naziv =
                                              (data['naziv'] ?? '') as String;
                                          final vlasnik =
                                              (data['vlasnikIme'] ?? '')
                                                  as String;
                                          final grad =
                                              (data['grad'] ?? '') as String;
                                          final kanton =
                                              (data['kanton'] ?? '') as String;
                                          final slikaUrl =
                                              (data['slikaUrl'] ?? '')
                                                  as String;

                                          final displayName = naziv.isNotEmpty
                                              ? naziv
                                              : (vlasnik.isNotEmpty
                                                    ? vlasnik
                                                    : '(bez naziva)');

                                          return InkWell(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      BiznisDetaljiEkran(
                                                        biznisId: biznisId,
                                                      ),
                                                ),
                                              );
                                            },
                                            child: Container(
                                              width: 220,
                                              decoration: BoxDecoration(
                                                color: cardColor,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: borderGrey,
                                                ),
                                              ),
                                              padding: const EdgeInsets.all(8),
                                              child: Row(
                                                children: [
                                                  CircleAvatar(
                                                    radius: 24,
                                                    backgroundColor: borderGrey,
                                                    backgroundImage:
                                                        slikaUrl.isNotEmpty
                                                        ? NetworkImage(slikaUrl)
                                                        : null,
                                                    child: slikaUrl.isEmpty
                                                        ? const Icon(
                                                            Icons.store,
                                                            color: goldColor,
                                                          )
                                                        : null,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          displayName,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              const TextStyle(
                                                                color:
                                                                    textColor,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Text(
                                                          '$grad, $kanton',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: const TextStyle(
                                                            color:
                                                                secondaryText,
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                        ),

                        const SizedBox(height: 8),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: goldColor),
                              foregroundColor: goldColor,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SviFavoritiEkran(uid: uid),
                                ),
                              );
                            },
                            child: const Text('Svi moji favoriti'),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // PREMIUM SEKCIJA
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPremium ? goldColor : borderGrey,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.emoji_events,
                                    color: isPremium
                                        ? goldColor
                                        : secondaryText,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isPremium
                                        ? 'Premium profil je aktivan'
                                        : 'Aktiviraj Premium profil',
                                    style: TextStyle(
                                      color: isPremium ? goldColor : textColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Aktivacijom Premium profila vaš biznis dobija:\n'
                                '• Prioritetni prikaz u rezultatima pretrage i listama\n'
                                '• Istaknutu PREMIUM oznaku i zlatnu značku na profilu\n'
                                '• Mogućnost uređivanja biografije i detaljnog opisa usluga\n'
                                '• Dodavanje galerije radova sa slikama vaših projekata\n'
                                '• Prikaz radnog vremena i dodatnih informacija o dostupnosti',
                                style: TextStyle(
                                  color: secondaryText,
                                  fontSize: 13,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isPremium
                                        ? Colors.grey
                                        : goldColor,
                                    foregroundColor: isPremium
                                        ? Colors.white
                                        : Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () => _handlePremiumTap(
                                    context,
                                    isPremium: isPremium,
                                  ),
                                  child: Text(
                                    isPremium
                                        ? 'Otkaži Premium'
                                        : 'Aktiviraj Premium',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // DONJA DUGMAD
                        SizedBox(
                          width: double.infinity,
                          child: Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => _obrisiProfil(context),
                                  child: const Text('Obriši profil'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => _odjaviSe(context),
                                  icon: const Icon(Icons.logout),
                                  label: const Text('Odjavi se'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class BiznisTab extends StatelessWidget {
  const BiznisTab({super.key});

  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: _backgroundColor,
        appBar: AppBar(
          backgroundColor: _backgroundColor,
          elevation: 0,
          title: const Text(
            'Moj biznis',
            style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
          ),
          iconTheme: const IconThemeData(color: _goldColor),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Niste prijavljeni.',
                  style: TextStyle(color: _textColor, fontSize: 18),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Prijavite se ili registrujte profil da biste mogli '
                  'registrovati i uređivati svoj biznis.',
                  style: TextStyle(color: _secondaryText),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _goldColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AuthEkran()),
                    );
                  },
                  child: const Text('Prijava / Registracija'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('biznisi')
          .where('ownerUid', isEqualTo: user.uid)
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _backgroundColor,
            body: Center(child: CircularProgressIndicator(color: _goldColor)),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            backgroundColor: _backgroundColor,
            body: Center(
              child: Text(
                'Greška pri učitavanju vašeg biznisa.',
                style: TextStyle(color: _secondaryText),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const RegistrujBiznisEkran();
        }

        final biznisDoc = docs.first;
        final biznisId = biznisDoc.id;

        return UrediBiznisEkran(biznisId: biznisId);
      },
    );
  }
}
