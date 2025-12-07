import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PrijaviGreskuEkran extends StatefulWidget {
  const PrijaviGreskuEkran({super.key});

  @override
  State<PrijaviGreskuEkran> createState() => _PrijaviGreskuEkranState();
}

class _PrijaviGreskuEkranState extends State<PrijaviGreskuEkran> {
  final TextEditingController _imeController = TextEditingController();
  final TextEditingController _prezimeController = TextEditingController();
  final TextEditingController _greskaController = TextEditingController();

  // Dark tema boje
  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _cardColor = Color(0xFF1E1E1E);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _borderGrey = Color(0xFF4A4A4A);

  @override
  void dispose() {
    _imeController.dispose();
    _prezimeController.dispose();
    _greskaController.dispose();
    super.dispose();
  }

  Future<void> _posaljiGresku() async {
    final ime = _imeController.text.trim();
    final prezime = _prezimeController.text.trim();
    final opis = _greskaController.text.trim();

    if (ime.isEmpty || prezime.isEmpty || opis.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Molimo popunite sva polja.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('prijave_gresaka').add({
        'ime': ime,
        'prezime': prezime,
        'opis': opis,
        'vrijeme': Timestamp.now(),
      });

      _imeController.clear();
      _prezimeController.clear();
      _greskaController.clear();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: _cardColor,
            title: const Text('Hvala!', style: TextStyle(color: _goldColor)),
            content: const Text(
              'Greška je zabilježena.\n'
              'Hvala što učestvujete u napredovanju razvoja aplikacije.\n'
              'NeylimDigital',
              style: TextStyle(color: _textColor),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text(
                  'U redu',
                  style: TextStyle(color: _goldColor),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Greška pri slanju: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Prijavi grešku',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Molimo vas da unesete svoje podatke i kratko opišete grešku.',
                textAlign: TextAlign.left,
                style: TextStyle(color: _textColor, fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _imeController,
                style: const TextStyle(color: _textColor),
                decoration: const InputDecoration(
                  labelText: 'Ime',
                  labelStyle: TextStyle(color: _secondaryText),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: _borderGrey),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _borderGrey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _goldColor, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _prezimeController,
                style: const TextStyle(color: _textColor),
                decoration: const InputDecoration(
                  labelText: 'Prezime',
                  labelStyle: TextStyle(color: _secondaryText),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: _borderGrey),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _borderGrey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _goldColor, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _greskaController,
                style: const TextStyle(color: _textColor),
                decoration: const InputDecoration(
                  labelText: 'Opis greške',
                  labelStyle: TextStyle(color: _secondaryText),
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: _borderGrey),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _borderGrey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _goldColor, width: 1.5),
                  ),
                ),
                maxLines: 5,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _goldColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _posaljiGresku,
                child: const Text('Pošalji'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
