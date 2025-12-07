import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'nastavi_ekran.dart';
import 'registruj_biznis_ekran.dart';
import 'auth_ekran.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 1; // 1 = sredina = Nastavi

  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _secondaryText = Colors.grey;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final pages = <Widget>[
      // 0 - Kreiraj / moj biznis
      const RegistrujBiznisEkran(),

      // 1 - Nastavi / Pretraga (sredina)
      const NastaviEkran(),

      // 2 - Profil (desno)
      _ProfilTab(user: user),
    ];

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: _backgroundColor,
        selectedItemColor: _goldColor,
        unselectedItemColor: _secondaryText,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.store), label: 'Biznis'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Nastavi'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

class _ProfilTab extends StatelessWidget {
  final User? user;

  const _ProfilTab({required this.user});

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFF121212);
    const textColor = Colors.white;
    const secondaryText = Colors.grey;
    const goldColor = Color(0xFFFFC857);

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
      body: Padding(
        padding: const EdgeInsets.all(16.0),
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
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Odjavljeni ste.')),
                  );
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Odjavi se'),
            ),
          ],
        ),
      ),
    );
  }
}
