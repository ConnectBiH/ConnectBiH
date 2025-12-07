import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'prijavi_gresku_ekran.dart';
import 'auth_ekran.dart';
import 'nav_wrapper.dart';

class PocetniEkran extends StatelessWidget {
  const PocetniEkran({super.key});

  static const Color _backgroundColor = Color(0xFF151515); // čista tamno siva
  static const Color _goldColor = Color(0xFFFFC857);
  static const Color _textColor = Colors.white;
  static const Color _secondaryText = Colors.grey;

  void _idiNaNastavi(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const NavWrapper(initialIndex: 1), // Nastavi tab
      ),
    );
  }

  void _idiNaRegistrujBiznis(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AuthEkran()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const NavWrapper(initialIndex: 0), // Biznis tab
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: GestureDetector(
        // SADA:
        // swipe lijevo  => NASTAVI
        // swipe desno   => REGISTRUJ BIZNIS
        onHorizontalDragEnd: (details) {
          final vx = details.velocity.pixelsPerSecond.dx;
          if (vx < -200) {
            // desno -> lijevo (SWIPE LIJEVO) => NASTAVI
            _idiNaNastavi(context);
          } else if (vx > 200) {
            // lijevo -> desno (SWIPE DESNO) => REGISTRUJ BIZNIS
            _idiNaRegistrujBiznis(context);
          }
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Connect BiH',
                      style: TextStyle(
                        color: _goldColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PrijaviGreskuEkran(),
                          ),
                        );
                      },
                      child: const Text(
                        'Prijavi grešku',
                        style: TextStyle(color: _secondaryText, fontSize: 12),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Srednji opis
                const Text(
                  'Connect BiH vam pomaže da brže i lakše pronađete majstore '
                  'i usluge širom Bosne i Hercegovine.\n'
                  'Istovremeno, majstorima i pružateljima usluga omogućava da '
                  'se predstave, prošire svoje tržište i dođu do novih klijenata.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _textColor, fontSize: 15),
                ),

                const SizedBox(height: 24),

                // SREDNJI DIO: dva bloka + tanka kosa linija između
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          // GORE LIJEVO: MAJSTOR (tekst i ikona ostaju isti)
                          Align(
                            alignment: Alignment.topLeft,
                            child: SizedBox(
                              height: constraints.maxHeight * 0.4,
                              width: size.width * 0.75,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'Vi ste majstor ili\nnudite usluge?',
                                    style: TextStyle(
                                      color: _goldColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Prevucite na lijevo da\nregistrujete svoj biznis.',
                                    style: TextStyle(
                                      color: _secondaryText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Icon(
                                    Icons.keyboard_double_arrow_left_rounded,
                                    color: _goldColor,
                                    size: 28,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // DOLE DESNO: KORISNIK
                          Align(
                            alignment: Alignment.bottomRight,
                            child: SizedBox(
                              height: constraints.maxHeight * 0.4,
                              width: size.width * 0.75,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'U potrazi ste za majstorom\nili uslugom?',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      color: _goldColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Prevucite na desno da\nodmah pretražite ponudu.',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      color: _secondaryText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Icon(
                                    Icons.keyboard_double_arrow_right_rounded,
                                    color: _goldColor,
                                    size: 28,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // TANKA KOSA ZLATNA LINIJA IZMEĐU BLOKOVA
                          CustomPaint(
                            size: Size(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            ),
                            painter: _MiddleDiagonalLinePainter(
                              color: _goldColor,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // Hint + verzija
                Column(
                  children: const [
                    Text(
                      'Prevlačenjem lijevo ili desno birate svoj put kroz aplikaciju.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _secondaryText, fontSize: 12),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'v1.0.0',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _secondaryText, fontSize: 11),
                    ),
                    SizedBox(height: 8),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tanka zlatna ukosna linija između dva bloka (samo u srednjem dijelu)
class _MiddleDiagonalLinePainter extends CustomPainter {
  final Color color;
  const _MiddleDiagonalLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    // od GORNJEG DESNOG prema DONJEM LIJEVOM
    final start = Offset(size.width * 0.85, size.height * 0.25);
    final end = Offset(size.width * 0.15, size.height * 0.75);

    canvas.drawLine(start, end, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
