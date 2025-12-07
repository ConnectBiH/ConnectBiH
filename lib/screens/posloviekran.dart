import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'kategorije.dart';

import 'chat_service.dart';
import 'chat_thread_ekran.dart';

class PosloviEkran extends StatefulWidget {
  const PosloviEkran({super.key});

  @override
  State<PosloviEkran> createState() => _PosloviEkranState();
}

class _PosloviEkranState extends State<PosloviEkran> {
  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _cardColor = Color(0xFF1E1E1E);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _borderGrey = Color(0xFF4A4A4A);

  bool _filterPanelVidljiv = false;
  String _odabranaGrupa = 'Sve grupe';
  String _odabranaKategorija = 'Sve kategorije';
  String _odabraniKanton = 'Svi kantoni';
  String _odabraniGrad = 'Svi gradovi';

  bool _showForm = false;
  final _formKey = GlobalKey<FormState>();
  final _nazivController = TextEditingController();
  final _opisController = TextEditingController();
  final _imePrezimeController = TextEditingController();
  final _telefonController = TextEditingController();

  String? _formGrupa;
  String? _formKategorija;
  String? _formKanton;
  String? _formGrad;

  final Map<String, List<String>> _grupeIKategorije = grupeIKategorije;
  final Map<String, List<String>> _kantoniIGradovi = kantoniIGradovi;

  List<String> _getUniqueList(List<String> original, String prefix) {
    final list = <String>[prefix];
    for (String item in original) {
      if (!list.contains(item)) list.add(item);
    }
    return list;
  }

  List<String> get _listaGrupa =>
      _getUniqueList(_grupeIKategorije.keys.toList(), 'Sve grupe');
  List<String> get _listaKantona =>
      _getUniqueList(_kantoniIGradovi.keys.toList(), 'Svi kantoni');
  List<String> get _kategorijeZaFormGrupu =>
      _formGrupa == null || _formGrupa == 'Sve grupe'
      ? []
      : _grupeIKategorije[_formGrupa] ?? [];
  List<String> get _gradoviZaFormKanton =>
      _formKanton == null || _formKanton == 'Svi kantoni'
      ? []
      : _kantoniIGradovi[_formKanton] ?? [];

  @override
  void dispose() {
    _nazivController.dispose();
    _opisController.dispose();
    _imePrezimeController.dispose();
    _telefonController.dispose();
    super.dispose();
  }

  bool _posaoMatchesFilter(Map<String, dynamic> posaoData) {
    final grupa = posaoData['grupa'] ?? '';
    final kategorija = posaoData['kategorija'] ?? '';
    final kanton = posaoData['kanton'] ?? '';
    final grad = posaoData['grad'] ?? '';

    final matchesGrupa =
        _odabranaGrupa == 'Sve grupe' || grupa == _odabranaGrupa;
    final matchesKategorija =
        _odabranaKategorija == 'Sve kategorije' ||
        kategorija == _odabranaKategorija;
    final matchesKanton =
        _odabraniKanton == 'Svi kantoni' || kanton == _odabraniKanton;
    final matchesGrad = _odabraniGrad == 'Svi gradovi' || grad == _odabraniGrad;

    return matchesGrupa && matchesKategorija && matchesKanton && matchesGrad;
  }

  Future<void> _spremiPosao() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Morate biti prijavljeni')),
        );
      }
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('poslovi').add({
        'naziv': _nazivController.text.trim(),
        'opis': _opisController.text.trim(),
        'grupa': _formGrupa ?? '',
        'kategorija': _formKategorija ?? '',
        'kanton': _formKanton ?? '',
        'grad': _formGrad ?? '',
        'imePrezime': _imePrezimeController.text.trim(),
        'telefon': _telefonController.text.trim(),
        'userUid': user.uid,
        'status': 'aktivno',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        setState(() {
          _showForm = false;
          _formGrupa = null;
          _formKategorija = null;
          _formKanton = null;
          _formGrad = null;
          _odabranaGrupa = 'Sve grupe';
          _odabranaKategorija = 'Sve kategorije';
          _odabraniKanton = 'Svi kantoni';
          _odabraniGrad = 'Svi gradovi';
        });

        _formKey.currentState!.reset();
        _nazivController.clear();
        _opisController.clear();
        _imePrezimeController.clear();
        _telefonController.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Posao uspješno objavljen!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Greška: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kategorije = _grupeIKategorije[_odabranaGrupa] ?? [];
    final gradovi = _kantoniIGradovi[_odabraniKanton] ?? [];

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Dostupni poslovi',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        automaticallyImplyLeading: false,
      ),
      body: _showForm
          ? SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Naziv oglasa',
                        style: TextStyle(
                          color: _secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _nazivController,
                        style: const TextStyle(color: _textColor),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _cardColor,
                          hintText: 'Npr. Ne radi bojler',
                          hintStyle: const TextStyle(color: _secondaryText),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide(color: _borderGrey),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Obavezno polje'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Kratki opis problema',
                        style: TextStyle(
                          color: _secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _opisController,
                        maxLines: 3,
                        style: const TextStyle(color: _textColor),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _cardColor,
                          hintText: 'Opisite detaljno vaš problem...',
                          hintStyle: const TextStyle(color: _secondaryText),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide(color: _borderGrey),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: _goldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Obavezno polje'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Lokacija i kategorija (opcionalno)',
                        style: TextStyle(color: _secondaryText, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildFormDropdown(
                              'Grupa',
                              _formGrupa,
                              _listaGrupa,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildFormDropdown(
                              'Kanton',
                              _formKanton,
                              _listaKantona,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildFormDropdown(
                              'Kategorija',
                              _formKategorija,
                              _getUniqueList(
                                _kategorijeZaFormGrupu,
                                'Sve kategorije',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildFormDropdown(
                              'Grad',
                              _formGrad,
                              _getUniqueList(
                                _gradoviZaFormKanton,
                                'Svi gradovi',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Vaši kontakt podaci',
                        style: TextStyle(
                          color: _secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _imePrezimeController,
                        style: const TextStyle(color: _textColor),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _cardColor,
                          hintText: 'Ime i prezime',
                          hintStyle: const TextStyle(color: _secondaryText),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide(color: _borderGrey),
                          ),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Ime je obavezno'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _telefonController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(color: _textColor),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _cardColor,
                          hintText: 'Broj telefona',
                          hintStyle: const TextStyle(color: _secondaryText),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide(color: _borderGrey),
                          ),
                        ),
                        validator: (value) {
                          final v = (value ?? '').trim();
                          if (v.isEmpty) {
                            return 'Broj telefona je obavezan';
                          }
                          if (v.length < 6) {
                            return 'Unesite ispravan broj telefona';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey.shade700,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () =>
                                  setState(() => _showForm = false),
                              child: const Text('Odustani'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _goldColor,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _spremiPosao,
                              child: const Text('Objavi posao'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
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
                          onPressed: () => setState(() => _showForm = true),
                          child: const Text('Trebam majstora / Postavi oglas'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: _borderGrey),
                              foregroundColor: _goldColor,
                            ),
                            onPressed: () => setState(
                              () => _filterPanelVidljiv = !_filterPanelVidljiv,
                            ),
                            icon: Icon(
                              _filterPanelVidljiv
                                  ? Icons.filter_alt_off
                                  : Icons.filter_alt,
                              color: _goldColor,
                              size: 20,
                            ),
                            label: const Text(
                              'Filtriraj',
                              style: TextStyle(color: _goldColor, fontSize: 14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 200),
                  crossFadeState: _filterPanelVidljiv
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  firstChild: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: _buildFilterPanel(kategorije, gradovi),
                  ),
                  secondChild: const SizedBox.shrink(),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('poslovi')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: _goldColor),
                        );
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'Još nema objavljenih poslova',
                            style: TextStyle(color: _secondaryText),
                          ),
                        );
                      }

                      final svePoslovi = snapshot.data!.docs
                          .where(
                            (doc) =>
                                (doc.data()
                                    as Map<String, dynamic>)['status'] ==
                                'aktivno',
                          )
                          .toList();

                      final filteredPoslovi =
                          _odabranaGrupa == 'Sve grupe' &&
                              _odabranaKategorija == 'Sve kategorije' &&
                              _odabraniKanton == 'Svi kantoni' &&
                              _odabraniGrad == 'Svi gradovi'
                          ? svePoslovi
                          : svePoslovi
                                .where(
                                  (doc) => _posaoMatchesFilter(
                                    doc.data() as Map<String, dynamic>,
                                  ),
                                )
                                .toList();

                      if (filteredPoslovi.isEmpty) {
                        return const Center(
                          child: Text(
                            'Nema poslova za odabrane filtere',
                            style: TextStyle(color: _secondaryText),
                          ),
                        );
                      }

                      final currentUserUid =
                          FirebaseAuth.instance.currentUser?.uid;

                      return ListView.separated(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: filteredPoslovi.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final doc = filteredPoslovi[index];
                          final posaoData = doc.data() as Map<String, dynamic>;
                          final docId = doc.id;

                          return _buildPosaoCard(
                            docId,
                            posaoData,
                            currentUserUid,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildFormDropdown(String label, String? value, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: value,
          dropdownColor: _cardColor,
          style: const TextStyle(color: _textColor),
          decoration: InputDecoration(
            filled: true,
            fillColor: _cardColor,
            border: const OutlineInputBorder(
              borderSide: BorderSide(color: _borderGrey),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _goldColor, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
          ),
          isExpanded: true,
          iconEnabledColor: _goldColor,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              )
              .toList(),
          onChanged: (val) => setState(() {
            if (label == 'Grupa') _formGrupa = val;
            if (label == 'Kategorija') _formKategorija = val;
            if (label == 'Kanton') {
              _formKanton = val;
              _formGrad = null;
            }
            if (label == 'Grad') _formGrad = val;
          }),
        ),
      ],
    );
  }

  Widget _buildFilterPanel(List<String> kategorije, List<String> gradovi) {
    return Column(
      children: [
        _buildFilterDropdown('Grupa usluga', _odabranaGrupa, _listaGrupa),
        const SizedBox(height: 12),
        _buildFilterDropdown(
          'Kategorija',
          _odabranaKategorija,
          _getUniqueList(kategorije, 'Sve kategorije'),
        ),
        const SizedBox(height: 12),
        _buildFilterDropdown('Kanton', _odabraniKanton, _listaKantona),
        const SizedBox(height: 12),
        _buildFilterDropdown(
          'Grad',
          _odabraniGrad,
          _getUniqueList(gradovi, 'Svi gradovi'),
        ),
      ],
    );
  }

  Widget _buildFilterDropdown(String label, String value, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: value,
          dropdownColor: _cardColor,
          style: const TextStyle(color: _textColor),
          decoration: InputDecoration(
            border: const OutlineInputBorder(
              borderSide: BorderSide(color: _borderGrey),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _borderGrey),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _goldColor, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
          ),
          isExpanded: true,
          iconEnabledColor: _goldColor,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val == null) return;
            setState(() {
              if (label == 'Grupa usluga') {
                _odabranaGrupa = val;
                _odabranaKategorija = 'Sve kategorije';
              } else if (label == 'Kategorija') {
                _odabranaKategorija = val;
              } else if (label == 'Kanton') {
                _odabraniKanton = val;
                _odabraniGrad = 'Svi gradovi';
              } else if (label == 'Grad') {
                _odabraniGrad = val;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildPosaoCard(
    String docId,
    Map<String, dynamic> data,
    String? currentUserUid,
  ) {
    final ownerUid = data['userUid'] as String?;
    final bool isOwner =
        currentUserUid != null &&
        ownerUid != null &&
        currentUserUid == ownerUid;

    final naziv = (data['naziv'] ?? '') as String;
    final telefon = (data['telefon'] ?? '') as String;
    final opis = (data['opis'] ?? '') as String;
    final kategorija = (data['kategorija'] ?? '') as String;
    final grad = (data['grad'] ?? '') as String;
    final kanton = (data['kanton'] ?? '') as String;
    final imePrezime = (data['imePrezime'] ?? '') as String;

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
          // Header: naziv + telefon + meni ako je vlasnik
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
              if (isOwner)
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
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Oglas označen kao završen'),
                            ),
                          );
                        }
                      } else if (value == 'obrisi') {
                        await ref.delete();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Oglas obrisan')),
                          );
                        }
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('Greška: $e')));
                      }
                    }
                  },
                  itemBuilder: (ctx) => const [
                    PopupMenuItem<String>(
                      value: 'zavrseno',
                      child: Text(
                        'Označi kao završeno',
                        style: TextStyle(
                          color: _goldColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    PopupMenuItem<String>(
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
            style: const TextStyle(color: _secondaryText, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$kategorija • $grad, $kanton',
                  style: const TextStyle(color: _goldColor, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Kontakt: $imePrezime',
            style: const TextStyle(color: _secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _goldColor,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed:
                  ownerUid == null ||
                      currentUserUid == null ||
                      ownerUid.isEmpty ||
                      ownerUid == currentUserUid
                  ? null
                  : () async {
                      try {
                        final chatId = await ChatService.getOrCreateChat(
                          otherUserId: ownerUid,
                          otherUserName: displayName,
                          businessId: docId,
                          businessName: displayName,
                          businessImageUrl: '',
                        );
                        if (chatId != null && context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatThreadEkran(
                                chatId: chatId,
                                otherUserId: ownerUid,
                                otherUserName: displayName,
                              ),
                            ),
                          );
                        }
                      } catch (_) {}
                    },
              child: const Text(
                'Pošalji poruku',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
