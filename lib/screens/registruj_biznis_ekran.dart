import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'nav_wrapper.dart';
import 'kategorije.dart';
import 'mojprofil.dart';

class RegistrujBiznisEkran extends StatefulWidget {
  const RegistrujBiznisEkran({super.key});

  @override
  State<RegistrujBiznisEkran> createState() => _RegistrujBiznisEkranState();
}

class _RegistrujBiznisEkranState extends State<RegistrujBiznisEkran> {
  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nazivController = TextEditingController();
  final TextEditingController _vlasnikImeController = TextEditingController();
  final TextEditingController _telefonController = TextEditingController();

  // PREMIUM polja (sada stvarno rade za premium usera)
  final TextEditingController _radnoVrijemeController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  // početne vrijednosti
  String _grupa = 'Beauty (Ljepota)';
  String _kategorija = 'Frizeri';
  String _kanton = 'Kanton Sarajevo';
  String _grad = 'Novo Sarajevo';

  final Map<String, List<String>> _grupeIKategorije = grupeIKategorije;
  final Map<String, List<String>> _kantoniIGradovi = kantoniIGradovi;

  List<String> get _kategorijeZaGrupu => _grupeIKategorije[_grupa] ?? const [];
  List<String> get _gradoviZaKanton => _kantoniIGradovi[_kanton] ?? const [];

  // slika
  final ImagePicker _picker = ImagePicker();
  File? _lokalnaSlika;
  bool _uploadingImage = false;
  bool _saving = false;

  bool _isPremiumUser = false;
  bool _loadingUserPremium = true;

  @override
  void initState() {
    super.initState();
    _ucitajUserPremium();
  }

  Future<void> _ucitajUserPremium() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      setState(() {
        _isPremiumUser = false;
        _loadingUserPremium = false;
      });
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      final data = doc.data() ?? {};
      final val = data['isPremium'];
      setState(() {
        _isPremiumUser = (val is bool) ? val : false;
        _loadingUserPremium = false;
      });
    } catch (_) {
      setState(() {
        _isPremiumUser = false;
        _loadingUserPremium = false;
      });
    }
  }

  @override
  void dispose() {
    _nazivController.dispose();
    _vlasnikImeController.dispose();
    _telefonController.dispose();
    _radnoVrijemeController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _odaberiSliku() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;

      setState(() {
        _lokalnaSlika = File(picked.path);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri odabiru slike: $e')));
    }
  }

  Future<String?> _uploadSlikeAkoTreba(String biznisId) async {
    if (_lokalnaSlika == null) return null;

    try {
      setState(() {
        _uploadingImage = true;
      });

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('biznisi')
          .child('$biznisId.jpg');

      final uploadTask = await storageRef.putFile(_lokalnaSlika!);
      final url = await uploadTask.ref.getDownloadURL();
      return url;
    } catch (e) {
      if (!mounted) return null;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri uploadu slike: $e')));
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _uploadingImage = false;
        });
      }
    }
  }

  Future<void> _spasiBiznis() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final naziv = _nazivController.text.trim();
    final vlasnikIme = _vlasnikImeController.text.trim();

    if (naziv.isEmpty && vlasnikIme.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite ime biznisa ili ime majstora.')),
      );
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Morate biti prijavljeni da registrujete biznis.'),
        ),
      );
      return;
    }

    await currentUser.reload();
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || !(user.emailVerified)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Potvrdite email adresu (klik na link u emailu) prije registracije biznisa.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final data = <String, dynamic>{
        'naziv': naziv,
        'vlasnikIme': vlasnikIme,
        'grupa': _grupa,
        'kategorija': _kategorija,
        'kanton': _kanton,
        'grad': _grad,
        'telefon': _telefonController.text.trim(),
        'ownerUid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'slikaUrl': '',
        // PREMIUM polja ovise o user premium statusu
        'radnoVrijeme': _isPremiumUser
            ? _radnoVrijemeController.text.trim()
            : null,
        'biografija': _isPremiumUser ? _bioController.text.trim() : null,
        'galerijaSlika': <String>[],
      };

      final docRef = await FirebaseFirestore.instance
          .collection('biznisi')
          .add(data);

      String slikaUrl = '';

      final noviUrl = await _uploadSlikeAkoTreba(docRef.id);
      if (noviUrl != null) {
        slikaUrl = noviUrl;
        await docRef.update({'slikaUrl': slikaUrl});
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: _backgroundColor,
            title: const Text('Uspjeh', style: TextStyle(color: _goldColor)),
            content: Text(
              _isPremiumUser
                  ? 'Uspješno ste registrovali vaš biznis.\nPremium informacije su aktivne.'
                  : 'Uspješno ste registrovali vaš biznis.\nPremium informacije možete aktivirati kasnije.',
              style: const TextStyle(color: _textColor),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const NavWrapper(initialIndex: 1),
                    ),
                    (route) => false,
                  );
                },
                child: const Text('OK', style: TextStyle(color: _goldColor)),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri spremanju: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _showPremiumDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _backgroundColor,
        title: const Text(
          'Premium funkcija',
          style: TextStyle(color: _goldColor),
        ),
        content: const Text(
          'Za radno vrijeme, biografiju i galeriju radova potreban je Premium račun.',
          style: TextStyle(color: _textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'U redu',
              style: TextStyle(color: _secondaryText),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      MojProfil(user: FirebaseAuth.instance.currentUser),
                ),
              );
            },
            child: const Text(
              'Aktiviraj Premium',
              style: TextStyle(color: _goldColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final katList = _kategorijeZaGrupu;
    if (!katList.contains(_kategorija) && katList.isNotEmpty) {
      _kategorija = katList.first;
    }
    final gradList = _gradoviZaKanton;
    if (!gradList.contains(_grad) && gradList.isNotEmpty) {
      _grad = gradList.first;
    }

    ImageProvider? avatarImage;
    if (_lokalnaSlika != null) {
      avatarImage = FileImage(_lokalnaSlika!);
    }

    if (_loadingUserPremium) {
      return const Scaffold(
        backgroundColor: _backgroundColor,
        body: Center(child: CircularProgressIndicator(color: _goldColor)),
      );
    }

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Registruj biznis',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                // Profilna slika (opcionalno)
                Center(
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.grey[800],
                        backgroundImage: avatarImage,
                        child: avatarImage == null
                            ? const Icon(
                                Icons.store,
                                color: _goldColor,
                                size: 32,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: InkWell(
                          onTap: _uploadingImage ? null : _odaberiSliku,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: _goldColor,
                            child: _uploadingImage
                                ? const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black,
                                    ),
                                  )
                                : const Icon(
                                    Icons.edit,
                                    size: 16,
                                    color: Colors.black,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Naziv biznisa
                TextFormField(
                  controller: _nazivController,
                  style: const TextStyle(color: _textColor),
                  decoration: const InputDecoration(
                    labelText: 'Naziv biznisa (opcionalno)',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  validator: (value) => null,
                ),
                const SizedBox(height: 16),

                // Ime i prezime majstora
                TextFormField(
                  controller: _vlasnikImeController,
                  style: const TextStyle(color: _textColor),
                  decoration: const InputDecoration(
                    labelText: 'Ime i prezime majstora (opcionalno)',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  validator: (value) => null,
                ),
                const SizedBox(height: 16),

                // Telefon
                TextFormField(
                  controller: _telefonController,
                  style: const TextStyle(color: _textColor),
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Telefon',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Unesite broj telefona';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Grupa
                DropdownButtonFormField<String>(
                  initialValue: _grupa,
                  dropdownColor: _backgroundColor,
                  style: const TextStyle(color: _textColor),
                  decoration: const InputDecoration(
                    labelText: 'Grupa usluga',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  items: _grupeIKategorije.keys.map((g) {
                    return DropdownMenuItem<String>(value: g, child: Text(g));
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _grupa = value;
                      final katovi = _kategorijeZaGrupu;
                      if (katovi.isNotEmpty) {
                        _kategorija = katovi.first;
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Kategorija
                DropdownButtonFormField<String>(
                  initialValue: _kategorija,
                  dropdownColor: _backgroundColor,
                  style: const TextStyle(color: _textColor),
                  decoration: const InputDecoration(
                    labelText: 'Kategorija',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  items: _kategorijeZaGrupu.map((k) {
                    return DropdownMenuItem<String>(value: k, child: Text(k));
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _kategorija = value;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Kanton
                DropdownButtonFormField<String>(
                  initialValue: _kanton,
                  dropdownColor: _backgroundColor,
                  style: const TextStyle(color: _textColor),
                  decoration: const InputDecoration(
                    labelText: 'Kanton',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  items: _kantoniIGradovi.keys.map((k) {
                    return DropdownMenuItem<String>(value: k, child: Text(k));
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _kanton = value;
                      final gradovi = _gradoviZaKanton;
                      if (gradovi.isNotEmpty) {
                        _grad = gradovi.first;
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Grad
                DropdownButtonFormField<String>(
                  initialValue: _grad,
                  dropdownColor: _backgroundColor,
                  style: const TextStyle(color: _textColor),
                  decoration: const InputDecoration(
                    labelText: 'Grad',
                    labelStyle: TextStyle(color: _secondaryText),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secondaryText),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _goldColor, width: 1.5),
                    ),
                  ),
                  items: _gradoviZaKanton.map((g) {
                    return DropdownMenuItem<String>(value: g, child: Text(g));
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _grad = value;
                    });
                  },
                ),
                const SizedBox(height: 24),

                // PREMIUM SEKCIJA
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Premium informacije',
                    style: const TextStyle(
                      color: _goldColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Radno vrijeme
                _isPremiumUser
                    ? TextFormField(
                        controller: _radnoVrijemeController,
                        style: const TextStyle(color: _textColor),
                        decoration: const InputDecoration(
                          labelText: 'Radno vrijeme (Premium)',
                          hintText: 'npr. Pon–Pet 08:00–16:00, Sub 09:00–13:00',
                          labelStyle: TextStyle(color: _secondaryText),
                          hintStyle: TextStyle(color: _secondaryText),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: _secondaryText),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      )
                    : GestureDetector(
                        onTap: _showPremiumDialog,
                        child: AbsorbPointer(
                          child: TextFormField(
                            controller: _radnoVrijemeController,
                            style: const TextStyle(color: _textColor),
                            decoration: const InputDecoration(
                              labelText: 'Radno vrijeme (Premium)',
                              hintText:
                                  'npr. Pon–Pet 08:00–16:00, Sub 09:00–13:00',
                              labelStyle: TextStyle(color: _secondaryText),
                              hintStyle: TextStyle(color: _secondaryText),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: _secondaryText),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: _goldColor,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: 12),

                // Biografija
                _isPremiumUser
                    ? TextFormField(
                        controller: _bioController,
                        maxLines: 3,
                        style: const TextStyle(color: _textColor),
                        decoration: const InputDecoration(
                          labelText: 'O nama / Biografija (Premium)',
                          hintText: 'Kratko opišite svoj biznis i iskustvo...',
                          labelStyle: TextStyle(color: _secondaryText),
                          hintStyle: TextStyle(color: _secondaryText),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: _secondaryText),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      )
                    : GestureDetector(
                        onTap: _showPremiumDialog,
                        child: AbsorbPointer(
                          child: TextFormField(
                            controller: _bioController,
                            maxLines: 3,
                            style: const TextStyle(color: _textColor),
                            decoration: const InputDecoration(
                              labelText: 'O nama / Biografija (Premium)',
                              hintText:
                                  'Kratko opišite svoj biznis i iskustvo...',
                              labelStyle: TextStyle(color: _secondaryText),
                              hintStyle: TextStyle(color: _secondaryText),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: _secondaryText),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: _goldColor,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: 12),

                // Galerija (za sada samo lock/teaser — pravi upload možeš kasnije dodati)
                GestureDetector(
                  onTap: _isPremiumUser ? null : _showPremiumDialog,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isPremiumUser ? _secondaryText : _secondaryText,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          color: _secondaryText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isPremiumUser
                                ? 'Galerija radova (Premium) – funkcija će uskoro biti aktivna.'
                                : 'Galerija radova (Premium) – dodajte slike svojih radova',
                            style: const TextStyle(
                              color: _secondaryText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                    onPressed: _saving ? null : _spasiBiznis,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Text(
                            'Registruj biznis',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
