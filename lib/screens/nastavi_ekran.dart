import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'biznis_detalji_ekran.dart';
import 'kategorije.dart';
import 'chat_service.dart';
import 'chat_thread_ekran.dart';

class Biznis {
  final String id;
  final String naziv;
  final String grupa;
  final String kategorija;
  final String kanton;
  final String grad;
  final String telefon;
  final String vlasnikIme;
  final String slikaUrl;
  final int favoritesCount;
  final String ownerUid;

  const Biznis({
    required this.id,
    required this.naziv,
    required this.grupa,
    required this.kategorija,
    required this.kanton,
    required this.grad,
    required this.telefon,
    required this.vlasnikIme,
    required this.slikaUrl,
    required this.favoritesCount,
    required this.ownerUid,
  });

  factory Biznis.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Biznis(
      id: doc.id,
      naziv: (data['naziv'] ?? '') as String,
      grupa: (data['grupa'] ?? '') as String,
      kategorija: (data['kategorija'] ?? '') as String,
      kanton: (data['kanton'] ?? '') as String,
      grad: (data['grad'] ?? '') as String,
      telefon: (data['telefon'] ?? '') as String,
      vlasnikIme: (data['vlasnikIme'] ?? '') as String,
      slikaUrl: (data['slikaUrl'] ?? '') as String,
      favoritesCount: (data['favoritesCount'] ?? 0) as int,
      ownerUid: (data['ownerUid'] ?? '') as String,
    );
  }
}

class NastaviEkran extends StatefulWidget {
  const NastaviEkran({super.key});

  @override
  State<NastaviEkran> createState() => _NastaviEkranState();
}

class _NastaviEkranState extends State<NastaviEkran> {
  final TextEditingController _searchController = TextEditingController();

  static const Color _backgroundColor = Color(0xFF121212);
  static const Color _cardColor = Color(0xFF1E1E1E);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _borderGrey = Color(0xFF4A4A4A);

  bool _filterPanelVidljiv = false;

  final Map<String, List<String>> _grupeIKategorije = grupeIKategorije;
  final Map<String, List<String>> _kantoniIGradovi = kantoniIGradovi;

  String _odabranaGrupa = 'Sve grupe';
  String _odabranaKategorija = 'Sve kategorije';

  List<String> get _listaGrupa => _grupeIKategorije.keys.toList();

  List<String> get _kategorijeZaOdabranuGrupu =>
      _grupeIKategorije[_odabranaGrupa] ?? const ['Sve kategorije'];

  String _odabraniKanton = 'Svi kantoni';
  String _odabraniGrad = 'Svi gradovi';

  List<String> get _listaKantona => _kantoniIGradovi.keys.toList();

  List<String> get _gradoviZaOdabraniKanton =>
      _kantoniIGradovi[_odabraniKanton] ?? const ['Svi gradovi'];

  List<Biznis> _primijeniFiltereISortNa(
    List<Biznis> svi,
    Map<String, bool> premiumMapa,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    final filtrirani = svi.where((biznis) {
      // SEARCH po svim vidljivim poljima (naziv, vlasnik, grupa, kategorija, grad, kanton, telefon)
      final searchable = [
        biznis.naziv,
        biznis.vlasnikIme,
        biznis.grupa,
        biznis.kategorija,
        biznis.grad,
        biznis.kanton,
        biznis.telefon,
      ].where((e) => e.isNotEmpty).join(' ').toLowerCase();

      final matchesSearch = query.isEmpty ? true : searchable.contains(query);

      // Dropdown filteri
      final matchesGrupa = _odabranaGrupa == 'Sve grupe'
          ? true
          : biznis.grupa == _odabranaGrupa;

      final matchesKategorija = _odabranaKategorija == 'Sve kategorije'
          ? true
          : biznis.kategorija == _odabranaKategorija;

      final matchesKanton = _odabraniKanton == 'Svi kantoni'
          ? true
          : biznis.kanton == _odabraniKanton;

      final matchesGrad = _odabraniGrad == 'Svi gradovi'
          ? true
          : biznis.grad == _odabraniGrad;

      return matchesSearch &&
          matchesGrupa &&
          matchesKategorija &&
          matchesKanton &&
          matchesGrad;
    }).toList();

    // Sort: premium vlasnici prvi, pa favoritesCount, pa naziv
    filtrirani.sort((a, b) {
      final aPremium = premiumMapa[a.ownerUid] ?? false;
      final bPremium = premiumMapa[b.ownerUid] ?? false;

      if (aPremium == bPremium) {
        if (a.favoritesCount == b.favoritesCount) {
          return a.naziv.toLowerCase().compareTo(b.naziv.toLowerCase());
        }
        return b.favoritesCount.compareTo(a.favoritesCount);
      }
      return aPremium ? -1 : 1;
    });

    return filtrirani;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final gradovi = _gradoviZaOdabraniKanton;
    final kategorije = _kategorijeZaOdabranuGrupu;

    final user = FirebaseAuth.instance.currentUser;
    final String? uid = user?.uid;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: const Text(
          'Pronađi biznis',
          style: TextStyle(color: _goldColor, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: _goldColor),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Search + Filtriraj
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(color: _textColor),
                    decoration: const InputDecoration(
                      hintText: 'Pretraži biznis...',
                      hintStyle: TextStyle(color: _secondaryText),
                      prefixIcon: Icon(Icons.search, color: _secondaryText),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: _borderGrey),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: _goldColor, width: 1.5),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                    ),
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
                      onPressed: () {
                        setState(() {
                          _filterPanelVidljiv = !_filterPanelVidljiv;
                        });
                      },
                      icon: Icon(
                        _filterPanelVidljiv
                            ? Icons.filter_alt_off
                            : Icons.filter_alt,
                        color: _goldColor,
                        size: 20,
                      ),
                      label: Text(
                        _filterPanelVidljiv ? 'Sakrij' : 'Filtriraj',
                        style: const TextStyle(color: _goldColor, fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Panel sa filterima
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: _filterPanelVidljiv
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: Column(
                children: [
                  // Grupa
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Grupa usluga',
                              style: TextStyle(
                                color: _secondaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: _odabranaGrupa,
                              dropdownColor: _cardColor,
                              style: const TextStyle(color: _textColor),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: _goldColor,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              iconEnabledColor: _goldColor,
                              items: _listaGrupa.map((grupa) {
                                return DropdownMenuItem<String>(
                                  value: grupa,
                                  child: Text(grupa),
                                );
                              }).toList(),
                              onChanged: (novaGrupa) {
                                if (novaGrupa == null) return;
                                setState(() {
                                  _odabranaGrupa = novaGrupa;
                                  _odabranaKategorija = 'Sve kategorije';
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Kategorija
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kategorija',
                              style: TextStyle(
                                color: _secondaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue:
                                  kategorije.contains(_odabranaKategorija)
                                  ? _odabranaKategorija
                                  : 'Sve kategorije',
                              dropdownColor: _cardColor,
                              style: const TextStyle(color: _textColor),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: _goldColor,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              iconEnabledColor: _goldColor,
                              items: kategorije.map((kat) {
                                return DropdownMenuItem<String>(
                                  value: kat,
                                  child: Text(kat),
                                );
                              }).toList(),
                              onChanged: (novaKategorija) {
                                if (novaKategorija == null) return;
                                setState(() {
                                  _odabranaKategorija = novaKategorija;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Kanton
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kanton',
                              style: TextStyle(
                                color: _secondaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: _odabraniKanton,
                              dropdownColor: _cardColor,
                              style: const TextStyle(color: _textColor),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: _goldColor,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              iconEnabledColor: _goldColor,
                              items: _listaKantona.map((kanton) {
                                return DropdownMenuItem<String>(
                                  value: kanton,
                                  child: Text(kanton),
                                );
                              }).toList(),
                              onChanged: (noviKanton) {
                                if (noviKanton == null) return;
                                setState(() {
                                  _odabraniKanton = noviKanton;
                                  _odabraniGrad = 'Svi gradovi';
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Grad
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Grad',
                              style: TextStyle(
                                color: _secondaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: gradovi.contains(_odabraniGrad)
                                  ? _odabraniGrad
                                  : 'Svi gradovi',
                              dropdownColor: _cardColor,
                              style: const TextStyle(color: _textColor),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: _borderGrey),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: _goldColor,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              iconEnabledColor: _goldColor,
                              items: gradovi.map((grad) {
                                return DropdownMenuItem<String>(
                                  value: grad,
                                  child: Text(grad),
                                );
                              }).toList(),
                              onChanged: (noviGrad) {
                                if (noviGrad == null) return;
                                setState(() {
                                  _odabraniGrad = noviGrad;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
              secondChild: const SizedBox.shrink(),
            ),

            const SizedBox(height: 8),

            // Lista biznisa
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('biznisi')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Greška pri učitavanju podataka.',
                        style: TextStyle(color: _secondaryText),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: _goldColor),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nema nijednog biznisa u bazi.',
                        style: TextStyle(color: _secondaryText),
                      ),
                    );
                  }

                  final sviBiznisi = docs
                      .map((d) => Biznis.fromDoc(d))
                      .toList();

                  final ownerUids = sviBiznisi
                      .map((b) => b.ownerUid)
                      .where((id) => id.isNotEmpty)
                      .toSet()
                      .toList();

                  if (ownerUids.isEmpty) {
                    final filtrirani = _primijeniFiltereISortNa(sviBiznisi, {});
                    if (filtrirani.isEmpty) {
                      return const Center(
                        child: Text(
                          'Nema rezultata pretrage.\nPokušajte promijeniti kriterije.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _secondaryText),
                        ),
                      );
                    }
                    return _buildListView(
                      filtrirani: filtrirani,
                      uid: uid,
                      premiumMapa: const {},
                    );
                  }

                  return FutureBuilder<
                    List<DocumentSnapshot<Map<String, dynamic>>>
                  >(
                    future: Future.wait(
                      ownerUids.map((ownerId) {
                        return FirebaseFirestore.instance
                            .collection('users')
                            .doc(ownerId)
                            .get();
                      }),
                    ),
                    builder: (context, userSnap) {
                      if (userSnap.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: _goldColor),
                        );
                      }

                      final userDocs = userSnap.data ?? [];

                      final Map<String, bool> premiumMapa = {};
                      for (int i = 0; i < ownerUids.length; i++) {
                        final ownerId = ownerUids[i];
                        final doc = (i < userDocs.length) ? userDocs[i] : null;
                        if (doc == null || !doc.exists) {
                          premiumMapa[ownerId] = false;
                        } else {
                          final data = doc.data() ?? {};
                          final val = data['isPremium'];
                          premiumMapa[ownerId] = (val is bool) ? val : false;
                        }
                      }

                      final filtrirani = _primijeniFiltereISortNa(
                        sviBiznisi,
                        premiumMapa,
                      );

                      if (filtrirani.isEmpty) {
                        return const Center(
                          child: Text(
                            'Nema rezultata pretrage.\nPokušajte promijeniti kriterije.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _secondaryText),
                          ),
                        );
                      }

                      return _buildListView(
                        filtrirani: filtrirani,
                        uid: uid,
                        premiumMapa: premiumMapa,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView({
    required List<Biznis> filtrirani,
    required String? uid,
    required Map<String, bool> premiumMapa,
  }) {
    return ListView.separated(
      itemCount: filtrirani.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final biznis = filtrirani[index];

        final String displayName = biznis.naziv.isNotEmpty
            ? biznis.naziv
            : (biznis.vlasnikIme.isNotEmpty
                  ? biznis.vlasnikIme
                  : '(bez naziva)');

        final bool prikaziImeMajstora =
            biznis.naziv.isNotEmpty && biznis.vlasnikIme.isNotEmpty;

        final subtitleLines = <String>[
          if (prikaziImeMajstora) biznis.vlasnikIme,
          '${biznis.grupa} • ${biznis.kategorija}',
          '${biznis.grad}, ${biznis.kanton}',
          biznis.telefon,
          if (biznis.favoritesCount > 0)
            '${biznis.favoritesCount} korisnika je dodalo u favorite',
        ];

        final bool isPremiumOwner = premiumMapa[biznis.ownerUid] ?? false;

        DocumentReference<Map<String, dynamic>>? favRef;
        if (uid != null) {
          favRef = FirebaseFirestore.instance
              .collection('userFavorites')
              .doc(uid)
              .collection('biznisi')
              .doc(biznis.id);
        }

        final biznisRef = FirebaseFirestore.instance
            .collection('biznisi')
            .doc(biznis.id);

        final ownerUid = biznis.ownerUid;

        return Card(
          color: _cardColor,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BiznisDetaljiEkran(biznisId: biznis.id),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: _borderGrey,
                        backgroundImage: biznis.slikaUrl.isNotEmpty
                            ? NetworkImage(biznis.slikaUrl)
                            : null,
                        child: biznis.slikaUrl.isEmpty
                            ? const Icon(Icons.store, color: _goldColor)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _textColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (isPremiumOwner) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.emoji_events,
                                    color: _goldColor,
                                    size: 18,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitleLines.join('\n'),
                              style: const TextStyle(color: _secondaryText),
                            ),
                          ],
                        ),
                      ),
                      if (uid != null && favRef != null)
                        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: favRef.snapshots(),
                          builder: (context, favSnap) {
                            final isFav = favSnap.data?.exists ?? false;
                            return IconButton(
                              icon: Icon(
                                isFav
                                    ? Icons.favorite
                                    : Icons.favorite_border_outlined,
                                color: isFav ? _goldColor : _secondaryText,
                              ),
                              onPressed: () async {
                                try {
                                  if (isFav) {
                                    await favRef!.delete();
                                    await biznisRef.update({
                                      'favoritesCount': FieldValue.increment(
                                        -1,
                                      ),
                                    });
                                  } else {
                                    await favRef!.set({
                                      'createdAt': FieldValue.serverTimestamp(),
                                    });
                                    await biznisRef.update({
                                      'favoritesCount': FieldValue.increment(1),
                                    });
                                  }
                                } catch (_) {}
                              },
                            );
                          },
                        )
                      else
                        const SizedBox.shrink(),
                    ],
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
                          uid == null || ownerUid.isEmpty || ownerUid == uid
                          ? null
                          : () async {
                              try {
                                final chatId =
                                    await ChatService.getOrCreateChat(
                                      otherUserId: ownerUid,
                                      otherUserName: displayName,
                                      businessId: biznis.id,
                                      businessName: displayName,
                                      businessImageUrl: biznis.slikaUrl,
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
            ),
          ),
        );
      },
    );
  }
}
