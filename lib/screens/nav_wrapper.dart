import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_ekran.dart';
import 'biznis_detalji_ekran.dart';
import 'chat_ekran.dart';
import 'mojprofil.dart';
import 'nastavi_ekran.dart';
import 'posloviekran.dart';
import 'registruj_biznis_ekran.dart';
import 'uredi_biznis_ekran.dart';
import 'chat_service.dart';

class NavWrapper extends StatefulWidget {
  final int initialIndex;

  const NavWrapper({super.key, required this.initialIndex});

  @override
  State<NavWrapper> createState() => _NavWrapperState();
}

class _NavWrapperState extends State<NavWrapper> {
  late PageController _pageController;
  int _currentIndex = 0;

  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _secondaryText = Colors.grey;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _onItemTapped(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        physics: const BouncingScrollPhysics(),
        children: [
          const PosloviEkran(),
          const NastaviEkran(),
          const ChatEkran(), // CHAT TAB
          MojProfil(user: FirebaseAuth.instance.currentUser),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1E1E1E),
        selectedItemColor: _goldColor,
        unselectedItemColor: _secondaryText,
        currentIndex: _currentIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.work_outline),
            label: 'Poslovi',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'Pretraži',
          ),
          BottomNavigationBarItem(
            icon: StreamBuilder<bool>(
              stream: ChatService.hasUnreadChatsStream(),
              builder: (context, snapshot) {
                final hasUnread = snapshot.data ?? false;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.chat_bubble_outline),
                    if (hasUnread)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: _goldColor, // zlatna tačkica
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            label: 'Poruke',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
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

class SviFavoritiEkran extends StatelessWidget {
  final String uid;

  const SviFavoritiEkran({super.key, required this.uid});

  static const backgroundColor = Color(0xFF121212);
  static const textColor = Colors.white;
  static const secondaryText = Colors.grey;
  static const goldColor = Color(0xFFFFC857);
  static const cardColor = Color(0xFF1E1E1E);
  static const borderGrey = Color(0xFF4A4A4A);

  @override
  Widget build(BuildContext context) {
    final favCollection = FirebaseFirestore.instance
        .collection('userFavorites')
        .doc(uid)
        .collection('biznisi');

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: const Text(
          'Svi moji favoriti',
          style: TextStyle(color: goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: goldColor),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: favCollection
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, favSnap) {
          if (favSnap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: goldColor),
            );
          }

          if (favSnap.hasError) {
            return const Center(
              child: Text(
                'Greška pri učitavanju favorita.',
                style: TextStyle(color: secondaryText),
              ),
            );
          }

          final favDocs = favSnap.data?.docs ?? [];

          if (favDocs.isEmpty) {
            return const Center(
              child: Text(
                'Još nemate favorita.',
                style: TextStyle(color: secondaryText),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: favDocs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final favDoc = favDocs[index];
              final biznisId = favDoc.id;

              final favRef = favCollection.doc(biznisId);

              return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                future: FirebaseFirestore.instance
                    .collection('biznisi')
                    .doc(biznisId)
                    .get(),
                builder: (context, bizSnap) {
                  if (!bizSnap.hasData || !bizSnap.data!.exists) {
                    return const SizedBox.shrink();
                  }

                  final data = bizSnap.data!.data()!;
                  final naziv = (data['naziv'] ?? '') as String;
                  final vlasnik = (data['vlasnikIme'] ?? '') as String;
                  final grupa = (data['grupa'] ?? '') as String;
                  final kategorija = (data['kategorija'] ?? '') as String;
                  final grad = (data['grad'] ?? '') as String;
                  final kanton = (data['kanton'] ?? '') as String;
                  final telefon = (data['telefon'] ?? '') as String;
                  final slikaUrl = (data['slikaUrl'] ?? '') as String;

                  final displayName = naziv.isNotEmpty
                      ? naziv
                      : (vlasnik.isNotEmpty ? vlasnik : '(bez naziva)');

                  final subtitleLines = <String>[
                    if (naziv.isNotEmpty && vlasnik.isNotEmpty) vlasnik,
                    '$grupa -  $kategorija',
                    '$grad, $kanton',
                    telefon,
                  ];

                  return Card(
                    color: cardColor,
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: borderGrey,
                        backgroundImage: slikaUrl.isNotEmpty
                            ? NetworkImage(slikaUrl)
                            : null,
                        child: slikaUrl.isEmpty
                            ? const Icon(Icons.store, color: goldColor)
                            : null,
                      ),
                      title: Text(
                        displayName,
                        style: const TextStyle(color: textColor),
                      ),
                      subtitle: Text(
                        subtitleLines.join('\n'),
                        style: const TextStyle(color: secondaryText),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.favorite, color: goldColor),
                        onPressed: () async {
                          try {
                            await favRef.delete();
                          } catch (_) {}
                        },
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                BiznisDetaljiEkran(biznisId: biznisId),
                          ),
                        );
                      },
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
