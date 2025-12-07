import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'kategorije.dart';
import 'mojprofil.dart';

class UrediBiznisEkran extends StatefulWidget {
  final String biznisId;

  const UrediBiznisEkran({super.key, required this.biznisId});

  @override
  State<UrediBiznisEkran> createState() => _UrediBiznisEkranState();
}

class _UrediBiznisEkranState extends State<UrediBiznisEkran> {
  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nazivController = TextEditingController();
  final TextEditingController _vlasnikImeController = TextEditingController();
  final TextEditingController _telefonController = TextEditingController();

  // PREMIUM polja
  final TextEditingController _radnoVrijemeController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  List<String> _galerijaSlika = [];

  String _grupa = 'Beauty (Ljepota)';
  String _kategorija = 'Frizeri';
  String _kanton = 'Kanton Sarajevo';
  String _grad = 'Novo Sarajevo';

  bool _loading = true;
  bool _saving = false;

  // premium state prema korisniku
  bool _isPremiumUser = false;

  // vlasnik biznisa
  String _ownerUid = '';

  // slika
  String _slikaUrl = '';
  File? _lokalnaSlika;
  bool _uploadingImage = false;

  final ImagePicker _picker = ImagePicker();

  final Map<String, List<String>> _grupeIKategorije = grupeIKategorije;
  final Map<String, List<String>> _kantoniIGradovi = kantoniIGradovi;

  List<String> get _kategorijeZaGrupu => _grupeIKategorije[_grupa] ?? const [];
  List<String> get _gradoviZaKanton => _kantoniIGradovi[_kanton] ?? const [];

  @override
  void initState() {
    super.initState();
    _ucitajBiznisPoId();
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

  Future<void> _ucitajBiznisPoId() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('biznisi')
          .doc(widget.biznisId)
          .get();

      if (!doc.exists) {
        if (mounted) {
          _loading = false;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biznis više ne postoji.')),
          );
          Navigator.of(context).pop();
        }
        return;
      }

      final data = doc.data() ?? {};

      _nazivController.text = (data['naziv'] ?? '') as String;
      _vlasnikImeController.text = (data['vlasnikIme'] ?? '') as String;
      _telefonController.text = (data['telefon'] ?? '') as String;
      _grupa = (data['grupa'] ?? _grupa) as String;
      _kategorija = (data['kategorija'] ?? _kategorija) as String;
      _kanton = (data['kanton'] ?? _kanton) as String;
      _grad = (data['grad'] ?? _grad) as String;
      _slikaUrl = (data['slikaUrl'] ?? '') as String;
      _ownerUid = (data['ownerUid'] ?? '') as String;

      // PREMIUM podaci sa biznisa (samo sadržaj, ne status)
      _radnoVrijemeController.text = (data['radnoVrijeme'] ?? '') is String
          ? data['radnoVrijeme'] as String
          : '';
      _bioController.text = (data['biografija'] ?? '') is String
          ? data['biografija'] as String
          : '';
      final gal = data['galerijaSlika'];
      if (gal is List) {
        _galerijaSlika = gal.whereType<String>().toList();
      } else {
        _galerijaSlika = [];
      }

      // Učitaj premium status iz users/{ownerUid} – direktno sa servera
      bool premiumUser = false;
      if (_ownerUid.isNotEmpty) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(_ownerUid)
            .get(const GetOptions(source: Source.server)); // ključna promjena

        final uData = userDoc.data() ?? {};
        final val = uData['isPremium'];
        premiumUser = (val is bool) ? val : false;
      }

      if (mounted) {
        setState(() {
          _isPremiumUser = premiumUser;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri učitavanju: $e')));
    }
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

  Future<String?> _uploadSlikeAkoTreba() async {
    if (_lokalnaSlika == null) return _slikaUrl;

    try {
      setState(() {
        _uploadingImage = true;
      });

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('biznisi')
          .child('${widget.biznisId}.jpg');

      final uploadTask = await storageRef.putFile(_lokalnaSlika!);
      final url = await uploadTask.ref.getDownloadURL();

      return url;
    } catch (e) {
      if (!mounted) return _slikaUrl;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri uploadu slike: $e')));
      return _slikaUrl;
    } finally {
      if (mounted) {
        setState(() {
          _uploadingImage = false;
        });
      }
    }
  }

  Future<void> _spasiIzmjene() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final naziv = _nazivController.text.trim();
    final vlasnik = _vlasnikImeController.text.trim();

    if (naziv.isEmpty && vlasnik.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite ime biznisa ili ime majstora.')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final noviUrl = await _uploadSlikeAkoTreba();
      if (noviUrl != null) {
        _slikaUrl = noviUrl;
      }

      final updateData = <String, dynamic>{
        'naziv': naziv,
        'vlasnikIme': vlasnik,
        'telefon': _telefonController.text.trim(),
        'grupa': _grupa,
        'kategorija': _kategorija,
        'kanton': _kanton,
        'grad': _grad,
        'slikaUrl': _slikaUrl,
      };

      // Ako je vlasnik premium user, dozvoli uređivanje premium polja
      if (_isPremiumUser) {
        updateData['radnoVrijeme'] = _radnoVrijemeController.text.trim();
        updateData['biografija'] = _bioController.text.trim();
        updateData['galerijaSlika'] = _galerijaSlika;
      }

      await FirebaseFirestore.instance
          .collection('biznisi')
          .doc(widget.biznisId)
          .update(updateData);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Izmjene su sačuvane.')));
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

  Future<void> _obrisiBiznis() async {
    final potvrda = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _backgroundColor,
        title: const Text('Obriši biznis', style: TextStyle(color: _goldColor)),
        content: const Text(
          'Ovom akcijom trajno brišete ovaj biznis iz aplikacije.\n\n'
          'Da li ste sigurni?',
          style: TextStyle(color: _textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Otkaži',
              style: TextStyle(color: _secondaryText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Obriši',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (potvrda != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('biznisi')
          .doc(widget.biznisId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Biznis je obrisan.')));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Greška pri brisanju biznisa: $e')),
      );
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

  Future<void> _dodajSlikuUGaleriju() async {
    if (!_isPremiumUser) {
      await _showPremiumDialog();
      return;
    }

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;

      final file = File(picked.path);
      final fileName =
          '${widget.biznisId}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('biznisi_galerija')
          .child(widget.biznisId)
          .child(fileName);

      final uploadTask = await storageRef.putFile(file);
      final url = await uploadTask.ref.getDownloadURL();

      setState(() {
        _galerijaSlika.add(url);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri dodavanju slike: $e')));
    }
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
    } else if (_slikaUrl.isNotEmpty) {
      avatarImage = NetworkImage(_slikaUrl);
    }

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Uredi biznis',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _goldColor))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Profilna slika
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        items: _grupeIKategorije.keys.map((g) {
                          return DropdownMenuItem<String>(
                            value: g,
                            child: Text(g),
                          );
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        items: _kategorijeZaGrupu.map((k) {
                          return DropdownMenuItem<String>(
                            value: k,
                            child: Text(k),
                          );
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        items: _kantoniIGradovi.keys.map((k) {
                          return DropdownMenuItem<String>(
                            value: k,
                            child: Text(k),
                          );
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
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        items: _gradoviZaKanton.map((g) {
                          return DropdownMenuItem<String>(
                            value: g,
                            child: Text(g),
                          );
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
                                    labelStyle: TextStyle(
                                      color: _secondaryText,
                                    ),
                                    hintStyle: TextStyle(color: _secondaryText),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: _secondaryText,
                                      ),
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
                                    labelStyle: TextStyle(
                                      color: _secondaryText,
                                    ),
                                    hintStyle: TextStyle(color: _secondaryText),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: _secondaryText,
                                      ),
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

                      // Galerija radova
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: _dodajSlikuUGaleriju,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _secondaryText),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.photo_library_outlined,
                                    color: _isPremiumUser
                                        ? _goldColor
                                        : _secondaryText,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _isPremiumUser
                                          ? 'Dodaj sliku u galeriju radova'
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
                          if (_galerijaSlika.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 90,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _galerijaSlika.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (ctx, i) {
                                  final url = _galerijaSlika[i];
                                  return Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          url,
                                          height: 90,
                                          width: 90,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        top: 2,
                                        right: 2,
                                        child: GestureDetector(
                                          onTap: () {
                                            if (!_isPremiumUser) {
                                              _showPremiumDialog();
                                              return;
                                            }
                                            setState(() {
                                              _galerijaSlika.removeAt(i);
                                            });
                                          },
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.black54,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            padding: const EdgeInsets.all(2),
                                            child: const Icon(
                                              Icons.close,
                                              size: 16,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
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
                          onPressed: _saving ? null : _spasiIzmjene,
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
                                  'Spasi izmjene',
                                  style: TextStyle(fontSize: 16),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _obrisiBiznis,
                          child: const Text(
                            'Obriši biznis',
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
