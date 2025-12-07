import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:moj_termin/screens/nav_wrapper.dart';
import 'package:moj_termin/notification_service.dart';

class AuthEkran extends StatefulWidget {
  const AuthEkran({super.key});
  @override
  State<AuthEkran> createState() => _AuthEkranState();
}

class _AuthEkranState extends State<AuthEkran> {
  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _borderGrey = Color(0xFF4A4A4A);

  bool _jeLogin = true;
  bool _loading = false;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _lozinkaController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _lozinkaController.dispose();
    super.dispose();
  }

  Future<void> _ensureUserDoc(User user) async {
    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snap = await docRef.get();

    if (!snap.exists) {
      await docRef.set({
        'email': user.email,
        'isPremium': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      final data = snap.data() ?? {};
      if (data['isPremium'] is! bool) {
        await docRef.set({'isPremium': false}, SetOptions(merge: true));
      }
      if (data['email'] == null && user.email != null) {
        await docRef.set({'email': user.email}, SetOptions(merge: true));
      }
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _loading = true);
    try {
      final googleSignIn = GoogleSignIn();

      final current = await googleSignIn.signInSilently();
      if (current != null) {
        try {
          await googleSignIn.disconnect();
        } catch (_) {}
      }

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google: odustao korisnik')),
        );
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.idToken == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google: idToken je null')),
        );
        return;
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final cred = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = cred.user;
      if (user != null) {
        await _ensureUserDoc(user);
      }

      await NotificationService.initAndSaveToken();

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const NavWrapper(initialIndex: 1)),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google greška: $e')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    try {
      UserCredential cred;
      if (_jeLogin) {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _lozinkaController.text.trim(),
        );
      } else {
        cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _lozinkaController.text.trim(),
        );
        if (cred.user != null && !cred.user!.emailVerified) {
          await cred.user!.sendEmailVerification();
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              backgroundColor: _backgroundColor,
              title: const Text('Email', style: TextStyle(color: _goldColor)),
              content: const Text('Provjeri email (spam folder)'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }

      final user = cred.user;
      if (user != null) {
        await _ensureUserDoc(user);
      }

      await NotificationService.initAndSaveToken();

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const NavWrapper(initialIndex: 1)),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String msg = e.code == 'email-already-in-use'
          ? 'Email postoji'
          : e.code == 'weak-password'
          ? 'Slaba lozinka'
          : e.code == 'invalid-email'
          ? 'Loš email'
          : e.code == 'user-not-found' || e.code == 'wrong-password'
          ? 'Pogrešni podaci'
          : 'Greška';
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: Text(
          _jeLogin ? 'Prijava' : 'Registracija',
          style: const TextStyle(
            color: _goldColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borderGrey),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _jeLogin
                          ? 'Prijavite se za biznis.'
                          : 'Registrujte profil.',
                      style: const TextStyle(color: _textColor),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailController,
                      style: const TextStyle(color: _textColor),
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        labelStyle: TextStyle(color: _secondaryText),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _borderGrey),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _goldColor),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Unesite email';
                        }
                        if (!value.contains('@')) return 'Ispravan email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _lozinkaController,
                      style: const TextStyle(color: _textColor),
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Lozinka',
                        labelStyle: TextStyle(color: _secondaryText),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _borderGrey),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _goldColor),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Unesite lozinku';
                        }
                        if (value.length < 6) return 'Min 6 znakova';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _goldColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black,
                                ),
                              )
                            : Text(
                                _jeLogin ? 'Prijavi se' : 'Registruj se',
                                style: const TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4285F4),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.g_mobiledata, size: 20),
                        label: const Text(
                          'Google prijava',
                          style: TextStyle(fontSize: 16),
                        ),
                        onPressed: _loading ? null : _googleSignIn,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => setState(() => _jeLogin = !_jeLogin),
                      child: Text(
                        _jeLogin
                            ? 'Nemate profil? Registrujte se'
                            : 'Imate profil? Prijavite se',
                        style: const TextStyle(color: _goldColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
