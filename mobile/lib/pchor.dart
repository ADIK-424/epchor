// Panel podchorążego: 5 zakładek z dolnym paskiem.
// Wygląd wg projektu w Figmie "ePchor – projekt widoku podchorążego".
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'logowanie.dart';
import 'main.dart';
import 'powiadomienia.dart';

const dniTygodnia = [
  'Poniedziałek',
  'Wtorek',
  'Środa',
  'Czwartek',
  'Piątek',
  'Sobota',
  'Niedziela',
];
const _dniKrotkie = ['PN', 'WT', 'ŚR', 'CZ', 'PT', 'SB', 'ND'];
const _wDzien = [
  'w poniedziałek',
  'we wtorek',
  'w środę',
  'w czwartek',
  'w piątek',
  'w sobotę',
  'w niedzielę',
];
const miesiaceNazwy = [
  'Styczeń',
  'Luty',
  'Marzec',
  'Kwiecień',
  'Maj',
  'Czerwiec',
  'Lipiec',
  'Sierpień',
  'Wrzesień',
  'Październik',
  'Listopad',
  'Grudzień',
];
const _miesiaceDopelniacz = [
  'stycznia',
  'lutego',
  'marca',
  'kwietnia',
  'maja',
  'czerwca',
  'lipca',
  'sierpnia',
  'września',
  'października',
  'listopada',
  'grudnia',
];

// "Poniedziałek, 7 grudnia 2026"
String dataSlownie(DateTime d, {bool rok = true}) =>
    '${dniTygodnia[d.weekday - 1]}, ${d.day} ${_miesiaceDopelniacz[d.month - 1]}${rok ? ' ${d.year}' : ''}';

// polska odmiana: 1 plik, 2 pliki, 5 plików
String odmiana(int n, String jeden, String kilka, String wiele) {
  if (n == 1) return '$n $jeden';
  final r10 = n % 10, r100 = n % 100;
  if (r10 >= 2 && r10 <= 4 && (r100 < 12 || r100 > 14)) return '$n $kilka';
  return '$n $wiele';
}

String ileZajec(int n) => odmiana(n, 'zajęcia', 'zajęcia', 'zajęć');

bool _tenSamDzien(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dzienBezGodziny(DateTime d) => DateTime(d.year, d.month, d.day);

// Początek zajęć jako DateTime (z daty i godziny "09:50").
DateTime poczatekZajec(Map<String, dynamic> z) {
  final d = DateTime.parse(z['date']);
  final g = (z['time_start'] as String).split(':');
  return DateTime(d.year, d.month, d.day, int.parse(g[0]), int.parse(g[1]));
}

class PanelPchora extends StatefulWidget {
  const PanelPchora({super.key});

  @override
  State<PanelPchora> createState() => _PanelPchoraState();
}

class _PanelPchoraState extends State<PanelPchora> {
  int _zakladka = 2; //zakladka startowa

  @override
  void initState() {
    super.initState();
    // przypomnienia o zajęciach - jak się nie uda (np. brak internetu), aplikacja działa dalej
    zaplanujPrzypomnienia().catchError((_) => 0);
  }

  void _przejdz(int i) => setState(() => _zakladka = i);

  @override
  Widget build(BuildContext context) {
    final ekrany = [
      const ZakladkaSluzby(),
      const ZakladkaWnioski(),
      ZakladkaStart(przejdz: _przejdz),
      const ZakladkaPlan(),
      const ZakladkaProfil(),
    ];

    return Scaffold(
      body: SafeArea(child: ekrany[_zakladka]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: kolorLinia)),
        ),
        child: NavigationBar(
          height: 68,
          selectedIndex: _zakladka,
          onDestinationSelected: _przejdz,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.shield_outlined),
              label: 'Służby',
            ),
            NavigationDestination(
              icon: Icon(Icons.description_outlined),
              label: 'Wnioski',
            ),
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'Start',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              label: 'Plan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- wspólne kawałki (używane też w dowodcy.dart)

// FutureBuilder z kółkiem ładowania i komunikatem błędu, żeby nie pisać tego w każdej zakładce.
class Wczytywanie<T> extends StatelessWidget {
  const Wczytywanie({
    super.key,
    required this.dane,
    required this.zbuduj,
    this.ponow,
  });

  final Future<T> dane;
  final Widget Function(T) zbuduj;
  final VoidCallback? ponow; // przycisk "Spróbuj ponownie"

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: dane,
      builder: (context, stan) {
        if (stan.hasError) {
          final blad = stan.error!;
          final sesja = blad is BladApi && blad.kod == 401;
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kolorCzerwonyJasny,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      blad is BladApi ? Icons.error_outline : Icons.wifi_off,
                      color: kolorCzerwony,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        opisBledu(blad),
                        style: const TextStyle(
                          color: kolorCzerwony,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                // token wygasł albo konto usunięte - wracamy do logowania
                if (sesja)
                  TextButton(
                    onPressed: () => wyloguj(context),
                    child: const Text('Zaloguj ponownie'),
                  )
                else if (ponow != null)
                  TextButton.icon(
                    onPressed: ponow,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Spróbuj ponownie'),
                  ),
              ],
            ),
          );
        }
        if (stan.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return zbuduj(stan.data as T);
      },
    );
  }
}

// Nagłówek sekcji: czerwony znacznik + wersaliki, opcjonalny link po prawej.
class Naglowek extends StatelessWidget {
  const Naglowek(this.tekst, {super.key, this.akcja, this.link, this.naLink});

  final String tekst;
  final Widget? akcja;
  final String? link;
  final VoidCallback? naLink;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 18, 0, 6),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: kolorCzerwony,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tekst.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
                color: kolorTekst,
              ),
            ),
          ),
          if (link != null)
            InkWell(
              onTap: naLink,
              child: Text(
                link!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: kolorGranat,
                ),
              ),
            ),
          ?akcja,
        ],
      ),
    );
  }
}

// Biała karta z obramowaniem; dzieci oddzielone liniami.
class Karta extends StatelessWidget {
  const Karta({super.key, required this.dzieci, this.odstep = true});

  final List<Widget> dzieci;
  final bool odstep; // false = bez linii między wierszami

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kolorLinia),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < dzieci.length; i++) ...[
            if (i > 0 && odstep) const Divider(height: 1, color: kolorLinia),
            dzieci[i],
          ],
        ],
      ),
    );
  }
}

// Biała górna część ekranu z tytułem (zamiast granatowego AppBara).
class GoraEkranu extends StatelessWidget {
  const GoraEkranu({
    super.key,
    required this.tytul,
    this.podtytul,
    this.prawa,
    this.dol,
  });

  final String tytul;
  final String? podtytul;
  final Widget? prawa;
  final Widget? dol;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tytul,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: kolorTekst,
                  ),
                ),
              ),
              ?prawa,
            ],
          ),
          if (podtytul != null) ...[
            const SizedBox(height: 2),
            Text(
              podtytul!,
              style: const TextStyle(fontSize: 13, color: kolorTekst2),
            ),
          ],
          if (dol != null) ...[const SizedBox(height: 12), dol!],
        ],
      ),
    );
  }
}

Color kolorStatusu(String status) => switch (status) {
  'ZAAKCEPTOWANY' => kolorSukces,
  'ODRZUCONY' => kolorCzerwony,
  'ROZPATRYWANY' => kolorOstrzezenie,
  _ => kolorNeutralny,
};

Color _tloStatusu(String status) => switch (status) {
  'ZAAKCEPTOWANY' => kolorSukcesJasny,
  'ODRZUCONY' => kolorCzerwonyJasny,
  'ROZPATRYWANY' => kolorOstrzezenieJasny,
  _ => kolorNeutralnyJasny,
};

class ChipStatusu extends StatelessWidget {
  const ChipStatusu(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _tloStatusu(status),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 3, backgroundColor: kolorStatusu(status)),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
              color: kolorStatusu(status),
            ),
          ),
        ],
      ),
    );
  }
}

// Mała etykieta: "NOWE", "LABORATORIUM", "ZA 25 MIN"...
Widget etykieta(String tekst, Color kolor, Color tlo) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
  decoration: BoxDecoration(color: tlo, borderRadius: BorderRadius.circular(5)),
  child: Text(
    tekst,
    style: TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.4,
      color: kolor,
    ),
  ),
);

// Kwadracik z typem pliku (PDF / XLS / DOC).
Widget odznakaPliku(String nazwa) {
  final n = nazwa.toLowerCase();
  final (tekst, kolor, tlo) = n.endsWith('.pdf')
      ? ('PDF', kolorCzerwony, kolorCzerwonyJasny)
      : (n.endsWith('.xlsx') || n.endsWith('.xls'))
      ? ('XLS', kolorSukces, kolorSukcesJasny)
      : ('DOC', kolorGranat, kolorGranatJasny);
  return Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: tlo,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      tekst,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.4,
        color: kolor,
      ),
    ),
  );
}

// Kwadracik z ikoną (np. przy ogłoszeniach, w profilu).
Widget ikonaWKwadracie(
  IconData ikona, {
  Color kolor = kolorGranat,
  Color tlo = kolorGranatJasny,
  double rozmiar = 36,
}) => Container(
  width: rozmiar,
  height: rozmiar,
  decoration: BoxDecoration(
    color: tlo,
    borderRadius: BorderRadius.circular(10),
  ),
  child: Icon(ikona, color: kolor, size: rozmiar * 0.55),
);

void pokazKomunikat(BuildContext context, String tekst) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tekst)));
}

// Otwiera plik z backendu i pokazuje błąd, jeśli się nie da.
Future<void> otworz(BuildContext context, String sciezka, String nazwa) async {
  try {
    await otworzPlik(sciezka, nazwa);
  } catch (e) {
    if (context.mounted) pokazKomunikat(context, opisBledu(e));
  }
}

// Pasek "< Grudzień 2026 >" do przełączania tygodni / miesięcy.
class Przelacznik extends StatelessWidget {
  const Przelacznik({
    super.key,
    required this.tekst,
    required this.wstecz,
    required this.dalej,
    this.naKlik,
    this.tlo = kolorTlo,
  });

  final String tekst;
  final VoidCallback wstecz;
  final VoidCallback dalej;
  final VoidCallback? naKlik;
  final Color tlo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: tlo,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: wstecz,
            icon: const Icon(Icons.chevron_left, color: kolorGranat),
          ),
          Expanded(
            child: InkWell(
              onTap: naKlik,
              child: Text(
                tekst,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: kolorTekst,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: dalej,
            icon: const Icon(Icons.chevron_right, color: kolorGranat),
          ),
        ],
      ),
    );
  }
}

// Okno dolne (bottom sheet) z uchwytem i tytułem - nowy wniosek, zmiana danych, hasło.
Future<T?> pokazArkusz<T>(BuildContext context, String tytul, Widget tresc) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: kolorLinia,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tytul,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: kolorTekst2),
                ),
              ],
            ),
            tresc,
          ],
        ),
      ),
    ),
  );
}

Widget podpowiedz(String tekst) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: kolorTlo,
    borderRadius: BorderRadius.circular(10),
  ),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.info_outline, size: 16, color: kolorTekst2),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          tekst,
          style: const TextStyle(fontSize: 12, color: kolorTekst2),
        ),
      ),
    ],
  ),
);

const _sz = TextStyle(fontSize: 12, color: kolorTekst2); // tekst drugorzędny

// ---------------------------------------------------------------- 1. służby

class ZakladkaSluzby extends StatefulWidget {
  const ZakladkaSluzby({super.key});

  @override
  State<ZakladkaSluzby> createState() => _ZakladkaSluzbyState();
}

class _ZakladkaSluzbyState extends State<ZakladkaSluzby> {
  DateTime _miesiac = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<List<Map<String, dynamic>>> _biezacy;
  late Future<List<Map<String, dynamic>>> _poprzednie;

  @override
  void initState() {
    super.initState();
    _wczytaj();
  }

  // grafiki tylko mojej kompanii (backend zwraca wszystkie z flagą "own")
  Future<List<Map<String, dynamic>>> _moje(DateTime m) async =>
      (await pobierzGrafiki(
        m.month,
        m.year,
      )).where((g) => g['own'] == true).toList();

  void _wczytaj() {
    _biezacy = _moje(_miesiac);
    // dwa poprzednie miesiące jako archiwum
    _poprzednie = Future.wait([
      _moje(DateTime(_miesiac.year, _miesiac.month - 1)),
      _moje(DateTime(_miesiac.year, _miesiac.month - 2)),
    ]).then((l) => [...l[0], ...l[1]]);
  }

  void _zmienMiesiac(int o) {
    setState(() {
      _miesiac = DateTime(_miesiac.year, _miesiac.month + o);
      _wczytaj();
    });
  }

  @override
  Widget build(BuildContext context) {
    final nazwa = '${miesiaceNazwy[_miesiac.month - 1]} ${_miesiac.year}';

    return Column(
      children: [
        GoraEkranu(
          tytul: 'Służby',
          dol: Przelacznik(
            tekst: nazwa,
            wstecz: () => _zmienMiesiac(-1),
            dalej: () => _zmienMiesiac(1),
          ),
        ),
        const Divider(height: 1, color: kolorLinia),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(_wczytaj),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Wczytywanie(
                  dane: _biezacy,
                  ponow: () => setState(_wczytaj),
                  zbuduj: (grafiki) => grafiki.isEmpty
                      ? Karta(
                          dzieci: [
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  ikonaWKwadracie(
                                    Icons.event_busy,
                                    rozmiar: 52,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Brak grafiku na ${nazwa.toLowerCase()}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Dowódca kompanii nie wgrał jeszcze grafiku na ten miesiąc.',
                                    textAlign: TextAlign.center,
                                    style: _sz,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            for (final g in grafiki) _kartaGrafiku(g, nazwa),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Icon(Icons.info_outline, size: 16, color: kolorTekst2),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Grafik wgrywa dowódca kompanii. Nowe wgranie na ten sam miesiąc zastępuje poprzednią wersję.',
                          style: _sz,
                        ),
                      ),
                    ],
                  ),
                ),
                const Naglowek('Poprzednie miesiące'),
                Wczytywanie(
                  dane: _poprzednie,
                  zbuduj: (lista) => lista.isEmpty
                      ? const Karta(
                          dzieci: [
                            ListTile(
                              title: Text(
                                'Brak grafików z dwóch poprzednich miesięcy.',
                                style: _sz,
                              ),
                            ),
                          ],
                        )
                      : Karta(
                          dzieci: [
                            for (final g in lista)
                              ListTile(
                                leading: odznakaPliku(g['file_name']),
                                title: Text(
                                  'Grafik · ${data(g['created_at'], zGodzina: false)}',
                                ),
                                subtitle: Text(g['file_name'], style: _sz),
                                trailing: const Icon(
                                  Icons.download,
                                  color: kolorGranat,
                                ),
                                onTap: () => otworz(
                                  context,
                                  '/duties/${g['id']}/file',
                                  g['file_name'],
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kartaGrafiku(Map<String, dynamic> g, String miesiac) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kolorLinia),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ikonaWKwadracie(
                Icons.shield_outlined,
                kolor: Colors.white,
                tlo: kolorGranat,
                rozmiar: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${g['company_number']} kompania · ${g['battalion']} batalion',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Grafik służb na ${miesiac.toLowerCase()}',
                      style: const TextStyle(fontSize: 13, color: kolorTekst2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kolorLinia),
            ),
            child: Row(
              children: [
                odznakaPliku(g['file_name']),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g['file_name'],
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text('dodano ${data(g['created_at'])}', style: _sz),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (g['comment'] != null && g['comment'] != '') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kolorTlo,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline,
                    size: 18,
                    color: kolorGranat,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Komentarz dowódcy kompanii',
                          style: TextStyle(fontSize: 11, color: kolorTekst2),
                        ),
                        Text(g['comment']),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () =>
                otworz(context, '/duties/${g['id']}/file', g['file_name']),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Otwórz grafik'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 2. wnioski

class ZakladkaWnioski extends StatefulWidget {
  const ZakladkaWnioski({super.key});

  @override
  State<ZakladkaWnioski> createState() => _ZakladkaWnioskiState();
}

class _ZakladkaWnioskiState extends State<ZakladkaWnioski> {
  late Future<Map<String, dynamic>> _ja;
  late Future<List<Map<String, dynamic>>> _wzory;
  late Future<List<Map<String, dynamic>>> _wnioski;
  String _filtr = 'wszystkie';

  @override
  void initState() {
    super.initState();
    _ja = pobierzMnie();
    _wczytaj();
  }

  void _wczytaj() {
    _wzory = pobierzWzory();
    _wnioski = mojeWnioski();
  }

  Future<void> _zlozWniosek() async {
    final ja = await _ja.catchError((_) => <String, dynamic>{});
    if (!mounted) return;
    final wyslano = await pokazArkusz<bool>(
      context,
      'Nowy wniosek',
      _NowyWniosek(kompania: ja['company_number']),
    );
    if (wyslano == true && mounted) {
      pokazKomunikat(context, 'Wniosek wysłany do dowódcy kompanii.');
      setState(_wczytaj);
    }
  }

  bool _pasuje(Map<String, dynamic> w) => switch (_filtr) {
    'w toku' => w['status'] == 'ZŁOŻONY' || w['status'] == 'ROZPATRYWANY',
    'zakończone' =>
      w['status'] == 'ZAAKCEPTOWANY' || w['status'] == 'ODRZUCONY',
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FutureBuilder(
          future: _ja,
          builder: (context, stan) => GoraEkranu(
            tytul: 'Wnioski',
            podtytul: stan.hasData
                ? 'Wnioski trafiają do dowódcy ${stan.data!['company_number']} kompanii'
                : 'Wnioski trafiają do dowódcy Twojej kompanii',
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(_wczytaj),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                // duży przycisk "Złóż nowy wniosek"
                Material(
                  color: kolorGranat,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _zlozWniosek,
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: kolorCzerwony,
                            child: Icon(Icons.add, color: Colors.white),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Złóż nowy wniosek',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Wypełnij wzór, zapisz jako PDF i wyślij',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.send_outlined, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ),
                Wczytywanie(
                  dane: _wzory,
                  ponow: () => setState(_wczytaj),
                  zbuduj: (wzory) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Naglowek(
                        'Aktualne wzory',
                        link: wzory.isEmpty
                            ? null
                            : odmiana(wzory.length, 'plik', 'pliki', 'plików'),
                      ),
                      Karta(
                        dzieci: [
                          if (wzory.isEmpty)
                            const ListTile(
                              title: Text(
                                'Dowódca nie dodał jeszcze wzorów.',
                                style: _sz,
                              ),
                            ),
                          for (final w in wzory)
                            ListTile(
                              leading: odznakaPliku(w['file_name']),
                              title: Text(w['name']),
                              subtitle: Text(
                                'zaktualizowano ${data(w['updated_at'], zGodzina: false)}',
                                style: _sz,
                              ),
                              trailing: const Icon(
                                Icons.download,
                                color: kolorGranat,
                              ),
                              onTap: () => otworz(
                                context,
                                '/templates/${w['id']}/file',
                                w['file_name'],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Naglowek('Status moich wniosków'),
                Wczytywanie(
                  dane: _wnioski,
                  zbuduj: (wnioski) {
                    final wToku = wnioski
                        .where(
                          (w) =>
                              w['status'] == 'ZŁOŻONY' ||
                              w['status'] == 'ROZPATRYWANY',
                        )
                        .length;
                    final lista = wnioski.where(_pasuje).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final (klucz, tekst) in [
                              ('wszystkie', 'Wszystkie · ${wnioski.length}'),
                              ('w toku', 'W toku · $wToku'),
                              (
                                'zakończone',
                                'Zakończone · ${wnioski.length - wToku}',
                              ),
                            ])
                              ChoiceChip(
                                label: Text(tekst),
                                selected: _filtr == klucz,
                                showCheckmark: false,
                                selectedColor: kolorGranat,
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  color: _filtr == klucz
                                      ? Colors.white
                                      : kolorTekst,
                                ),
                                onSelected: (_) =>
                                    setState(() => _filtr = klucz),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Karta(
                          dzieci: [
                            if (lista.isEmpty)
                              const ListTile(
                                title: Text('Brak wniosków.', style: _sz),
                              ),
                            for (final w in lista) _wierszWniosku(w),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Dotknij wniosku, aby otworzyć wysłany PDF',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: kolorTekst2),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _wierszWniosku(Map<String, dynamic> w) {
    final komentarz = w['comment'];
    return InkWell(
      onTap: () => otworz(context, '/requests/${w['id']}/file', w['file_name']),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    w['title'],
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ChipStatusu(w['status']),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 14,
                  color: kolorTekst2,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${w['file_name']} · ${data(w['created_at'])}',
                    style: _sz,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (komentarz != null && komentarz != '') ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kolorTlo,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline,
                      size: 16,
                      color: kolorTekst2,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Komentarz dowódcy',
                            style: TextStyle(fontSize: 11, color: kolorTekst2),
                          ),
                          Text(komentarz),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NowyWniosek extends StatefulWidget {
  const _NowyWniosek({this.kompania});

  final int? kompania;

  @override
  State<_NowyWniosek> createState() => _NowyWniosekState();
}

class _NowyWniosekState extends State<_NowyWniosek> {
  final _tytul = TextEditingController();
  PlatformFile? _plik;
  bool _wysylanie = false;

  @override
  void dispose() {
    _tytul.dispose();
    super.dispose();
  }

  Future<void> _wybierzPlik() async {
    final plik = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (plik != null) setState(() => _plik = plik);
  }

  Future<void> _wyslij() async {
    if (_tytul.text.trim().isEmpty || _plik == null) {
      pokazKomunikat(context, 'Wpisz, czego dotyczy wniosek, i wybierz PDF.');
      return;
    }
    setState(() => _wysylanie = true);
    try {
      await zlozWniosek(_tytul.text.trim(), _plik!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        pokazKomunikat(context, opisBledu(e));
        setState(() => _wysylanie = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: kolorGranatJasny,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.person_outline, color: kolorGranat, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Odbiorca',
                      style: TextStyle(fontSize: 11, color: kolorTekst2),
                    ),
                    Text(
                      widget.kompania == null
                          ? 'Dowódca Twojej kompanii'
                          : 'Dowódca ${widget.kompania} kompanii',
                      style: const TextStyle(
                        color: kolorGranat,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _tytul,
          decoration: const InputDecoration(
            labelText: 'Czego dotyczy wniosek *',
            helperText: 'np. przepustka, urlop, zwolnienie z WF',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Plik wniosku (PDF) *',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        if (_plik == null)
          OutlinedButton.icon(
            onPressed: _wybierzPlik,
            icon: const Icon(Icons.upload_file),
            label: const Text('Wybierz plik PDF'),
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kolorLinia),
            ),
            child: Row(
              children: [
                odznakaPliku(_plik!.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _plik!.name,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _plik = null),
                  icon: const Icon(Icons.close, color: kolorTekst2, size: 18),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: _wybierzPlik,
            icon: const Icon(Icons.upload, size: 16),
            label: const Text('Wybierz inny plik'),
          ),
        ],
        const SizedBox(height: 10),
        podpowiedz(
          'Nie masz wzoru? Pobierz go w „Aktualne wzory”, wypełnij i zapisz jako PDF. Maks. 10 MB.',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Anuluj'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _wysylanie ? null : _wyslij,
                child: Text(_wysylanie ? 'Wysyłanie…' : 'Wyślij wniosek'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 3. start

class ZakladkaStart extends StatefulWidget {
  const ZakladkaStart({super.key, required this.przejdz});

  final void Function(int zakladka) przejdz;

  @override
  State<ZakladkaStart> createState() => _ZakladkaStartState();
}

class _ZakladkaStartState extends State<ZakladkaStart> {
  late Future<Map<String, dynamic>> _ja;
  late Future<List<Map<String, dynamic>>> _ogloszenia;
  late Future<List<Map<String, dynamic>>> _tydzien;
  late Future<List<Map<String, dynamic>>> _wnioski;

  @override
  void initState() {
    super.initState();
    _wczytaj();
  }

  void _wczytaj() {
    _ja = pobierzMnie();
    _ogloszenia = pobierzOgloszenia();
    _tydzien = pobierzPlan(
      DateTime.now(),
      dni: 7,
    ); // dziś + 6 dni (baner "następne zajęcia")
    _wnioski = mojeWnioski();
  }

  Future<void> _otworzOgloszenie(Map<String, dynamic> o) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => EkranOgloszenia(ogloszenie: o)));
    if (mounted) setState(() {}); // odświeża oznaczenie "NOWE"
  }

  Future<void> _wszystkieOgloszenia(List<Map<String, dynamic>> lista) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => EkranOgloszen(ogloszenia: lista)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final dzis = DateTime.now();

    return Column(
      children: [
        // biały nagłówek z logo i dzwonkiem
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              const LogoEpchor(rozmiar: 32),
              const SizedBox(width: 10),
              const Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'e',
                      style: TextStyle(color: kolorCzerwony),
                    ),
                    TextSpan(
                      text: 'Pchor',
                      style: TextStyle(color: kolorGranat),
                    ),
                  ],
                ),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              FutureBuilder(
                future: _ogloszenia,
                builder: (context, stan) {
                  final lista = stan.data ?? [];
                  final nowe = lista.where((o) => o['read'] != true).length;
                  return IconButton(
                    tooltip: 'Ogłoszenia',
                    onPressed: () => _wszystkieOgloszenia(lista),
                    icon: Badge(
                      isLabelVisible: nowe > 0,
                      label: Text('$nowe'),
                      backgroundColor: kolorCzerwony,
                      child: const Icon(
                        Icons.notifications_none,
                        color: kolorGranat,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(_wczytaj),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Wczytywanie(
                  dane: _ja,
                  ponow: () => setState(_wczytaj),
                  zbuduj: (ja) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Czołgiem,',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${ja['rank'] ?? 'pchor.'} ${ja['last_name']}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(width: 18, height: 2, color: kolorCzerwony),
                          const SizedBox(width: 8),
                          Text(
                            dataSlownie(dzis),
                            style: const TextStyle(
                              fontSize: 13,
                              color: kolorTekst2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
                Wczytywanie(dane: _tydzien, zbuduj: _banerNastepnych),
                Wczytywanie(
                  dane: _ogloszenia,
                  zbuduj: (lista) {
                    // najpierw nowe, potem przeczytane (backend sortuje od najnowszych)
                    final posort = [
                      ...lista.where((o) => o['read'] != true),
                      ...lista.where((o) => o['read'] == true),
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Naglowek(
                          'Ogłoszenia',
                          link: lista.length > 3
                              ? 'Wszystkie (${lista.length})'
                              : null,
                          naLink: () => _wszystkieOgloszenia(lista),
                        ),
                        Karta(
                          dzieci: [
                            if (lista.isEmpty)
                              const ListTile(
                                title: Text('Brak ogłoszeń.', style: _sz),
                              ),
                            for (final o in posort.take(3))
                              WierszOgloszenia(
                                o,
                                naKlik: () => _otworzOgloszenie(o),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                Wczytywanie(
                  dane: _tydzien,
                  zbuduj: (tydzien) {
                    final dzisiaj = tydzien
                        .where(
                          (z) => _tenSamDzien(DateTime.parse(z['date']), dzis),
                        )
                        .toList();
                    final nastepne = _nastepne(tydzien);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Naglowek(
                          'Dziś · ${ileZajec(dzisiaj.length)}',
                          link: 'Plan',
                          naLink: () => widget.przejdz(3),
                        ),
                        Karta(
                          odstep: false,
                          dzieci: [
                            if (dzisiaj.isEmpty)
                              const ListTile(
                                title: Text('Dziś nie masz zajęć.', style: _sz),
                              ),
                            for (final z in dzisiaj)
                              _wierszDzis(z, z == nastepne),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                Wczytywanie(
                  dane: _wnioski,
                  zbuduj: (wnioski) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Naglowek(
                        'Moje wnioski',
                        link: 'Wszystkie',
                        naLink: () => widget.przejdz(1),
                      ),
                      Karta(
                        dzieci: [
                          if (wnioski.isEmpty)
                            const ListTile(
                              title: Text(
                                'Brak złożonych wniosków.',
                                style: _sz,
                              ),
                            ),
                          for (final w in wnioski.take(3))
                            ListTile(
                              leading: const Icon(
                                Icons.description_outlined,
                                color: kolorGranat,
                              ),
                              title: Text(
                                w['title'],
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                'złożony ${data(w['created_at'], zGodzina: false)}',
                                style: _sz,
                              ),
                              trailing: ChipStatusu(w['status']),
                              onTap: () => widget.przejdz(1),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // pierwsze zajęcia, które jeszcze się nie zaczęły
  Map<String, dynamic>? _nastepne(List<Map<String, dynamic>> zajecia) {
    final teraz = DateTime.now();
    for (final z in zajecia) {
      if (poczatekZajec(z).isAfter(teraz)) return z;
    }
    return null;
  }

  Widget _banerNastepnych(List<Map<String, dynamic>> tydzien) {
    final z = _nastepne(tydzien);
    if (z == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kolorGranatJasny,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Brak zajęć w najbliższym tygodniu',
          style: TextStyle(color: kolorGranat, fontWeight: FontWeight.w500),
        ),
      );
    }
    final start = poczatekZajec(z);
    final teraz = DateTime.now();
    final minuty = start.difference(teraz).inMinutes;
    final kiedy = _tenSamDzien(start, teraz)
        ? (minuty < 60 ? 'ZA $minuty MIN' : 'DZIŚ')
        : _tenSamDzien(start, teraz.add(const Duration(days: 1)))
        ? 'JUTRO'
        : _dniKrotkie[start.weekday - 1];

    return InkWell(
      onTap: () => widget.przejdz(3),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: kolorGranat,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.schedule, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'NASTĘPNE ZAJĘCIA · $kiedy',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: kolorCzerwony,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    z['time_start'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              z['title'],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.place_outlined,
                  color: Colors.white70,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    [
                      z['type'],
                      if (z['room'] != '') 'sala ${z['room']}',
                      '${z['time_start']}–${z['time_end']}',
                    ].join(' · '),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _wierszDzis(Map<String, dynamic> z, bool nastepne) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  z['time_start'],
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w500,
                    color: nastepne ? kolorCzerwony : kolorTekst,
                  ),
                ),
                Text(
                  z['time_end'],
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: kolorTekst2,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 3,
            height: 32,
            margin: const EdgeInsets.only(right: 12),
            color: nastepne ? kolorCzerwony : kolorGranatJasny,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  z['title'],
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  [z['type'], if (z['room'] != '') z['room']].join(' · '),
                  style: _sz,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WierszOgloszenia extends StatelessWidget {
  const WierszOgloszenia(this.o, {super.key, required this.naKlik});

  final Map<String, dynamic> o;
  final VoidCallback naKlik;

  @override
  Widget build(BuildContext context) {
    final nowe = o['read'] != true;
    final dla = o['company_number'] == null
        ? 'cała jednostka'
        : '${o['company_number']} kompania';
    return InkWell(
      onTap: naKlik,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ikonaWKwadracie(
              Icons.campaign_outlined,
              kolor: nowe ? kolorCzerwony : kolorNeutralny,
              tlo: nowe ? kolorCzerwonyJasny : kolorNeutralnyJasny,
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
                          o['title'],
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: nowe
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (nowe) etykieta('NOWE', Colors.white, kolorCzerwony),
                    ],
                  ),
                  Text(
                    o['body'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: kolorTekst2),
                  ),
                  Text(
                    '${o['author']} · $dla · ${data(o['created_at'])}',
                    style: const TextStyle(fontSize: 11, color: kolorTekst2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Pełna lista ogłoszeń (dzwonek / "Wszystkie").
class EkranOgloszen extends StatefulWidget {
  const EkranOgloszen({super.key, required this.ogloszenia});

  final List<Map<String, dynamic>> ogloszenia;

  @override
  State<EkranOgloszen> createState() => _EkranOgloszenState();
}

class _EkranOgloszenState extends State<EkranOgloszen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ogłoszenia')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Karta(
            dzieci: [
              if (widget.ogloszenia.isEmpty)
                const ListTile(title: Text('Brak ogłoszeń.', style: _sz)),
              for (final o in widget.ogloszenia)
                WierszOgloszenia(
                  o,
                  naKlik: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EkranOgloszenia(ogloszenie: o),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// Szczegóły ogłoszenia - otwarcie oznacza je jako przeczytane.
class EkranOgloszenia extends StatefulWidget {
  const EkranOgloszenia({super.key, required this.ogloszenie});

  final Map<String, dynamic> ogloszenie;

  @override
  State<EkranOgloszenia> createState() => _EkranOgloszeniaState();
}

class _EkranOgloszeniaState extends State<EkranOgloszenia> {
  @override
  void initState() {
    super.initState();
    final o = widget.ogloszenie;
    if (o['read'] != true) {
      oznaczPrzeczytane(o['id']).catchError((_) {});
      o['read'] = true; // ta sama mapa jest na liście, więc "NOWE" zniknie
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.ogloszenie;
    final autor = (o['author'] as String).split(' ');
    final inicjaly = autor.last.isNotEmpty ? autor.last[0] : '?';
    return Scaffold(
      appBar: AppBar(title: const Text('Ogłoszenie')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kolorLinia),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                etykieta(
                  o['company_number'] == null
                      ? 'DLA: CAŁA JEDNOSTKA'
                      : 'DLA: ${o['company_number']} KOMPANIA',
                  kolorGranat,
                  kolorGranatJasny,
                ),
                const SizedBox(height: 12),
                Text(
                  o['title'],
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: kolorGranat,
                      child: Text(
                        inicjaly,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o['author'],
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(data(o['created_at']), style: _sz),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28, color: kolorLinia),
                Text(
                  o['body'],
                  style: const TextStyle(fontSize: 15, height: 1.45),
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(Icons.check, color: kolorSukces, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Oznaczono jako przeczytane',
                      style: TextStyle(
                        color: kolorSukces,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 4. plan zajęć

Color _kolorTypu(String typ) => switch (typ) {
  'Wykład' => kolorGranat,
  'Ćwiczenia' => kolorSukces,
  'Laboratorium' => kolorOstrzezenie,
  _ => kolorNeutralny,
};

Color _tloTypu(String typ) => switch (typ) {
  'Wykład' => kolorGranatJasny,
  'Ćwiczenia' => kolorSukcesJasny,
  'Laboratorium' => kolorOstrzezenieJasny,
  _ => kolorNeutralnyJasny,
};

class ZakladkaPlan extends StatefulWidget {
  const ZakladkaPlan({super.key});

  @override
  State<ZakladkaPlan> createState() => _ZakladkaPlanState();
}

class _ZakladkaPlanState extends State<ZakladkaPlan> {
  DateTime _dzien = _dzienBezGodziny(DateTime.now());
  late DateTime _poniedzialek;
  late Future<List<Map<String, dynamic>>> _tydzien;
  final Future<Map<String, dynamic>> _ja = pobierzMnie();
  bool _przypomnienia = true;

  @override
  void initState() {
    super.initState();
    _ustawTydzien();
    przypomnieniaWlaczone()
        .then((w) {
          if (mounted) setState(() => _przypomnienia = w);
        })
        .catchError((_) {});
  }

  // cały tydzień (pon–nd) jednym zapytaniem - kropki w pasku dni i lista dnia
  void _ustawTydzien() {
    _poniedzialek = _dzien.subtract(Duration(days: _dzien.weekday - 1));
    _tydzien = pobierzPlan(_poniedzialek, dni: 7);
  }

  void _wybierz(DateTime d) {
    setState(() {
      final innyTydzien =
          d.isBefore(_poniedzialek) ||
          !d.isBefore(_poniedzialek.add(const Duration(days: 7)));
      _dzien = _dzienBezGodziny(d);
      if (innyTydzien) _ustawTydzien();
    });
  }

  Future<void> _wybierzDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _dzien,
      firstDate: DateTime(2025),
      lastDate: DateTime(2028),
    );
    if (d != null) _wybierz(d);
  }

  Future<void> _przelaczPrzypomnienia(bool w) async {
    setState(() => _przypomnienia = w);
    try {
      await ustawPrzypomnienia(w);
    } catch (e) {
      if (mounted) pokazKomunikat(context, opisBledu(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final dzis = _dzienBezGodziny(DateTime.now());

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Plan zajęć',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  FutureBuilder(
                    future: _ja,
                    builder: (context, stan) =>
                        stan.data?['study_group'] == null
                        ? const SizedBox()
                        : etykieta(
                            stan.data!['study_group'],
                            kolorGranat,
                            kolorGranatJasny,
                          ),
                  ),
                  IconButton(
                    tooltip: 'Wybierz datę',
                    onPressed: _wybierzDate,
                    icon: const Icon(
                      Icons.calendar_month_outlined,
                      color: kolorGranat,
                    ),
                  ),
                ],
              ),
              Przelacznik(
                tekst: '${miesiaceNazwy[_dzien.month - 1]} ${_dzien.year}', // bez numeru tygodnia
                tlo: Colors.white,
                wstecz: () =>
                    _wybierz(_dzien.subtract(const Duration(days: 7))),
                dalej: () => _wybierz(_dzien.add(const Duration(days: 7))),
                naKlik: _wybierzDate,
              ),
              FutureBuilder(
                future: _tydzien,
                builder: (context, stan) {
                  final daty = {
                    for (final z in stan.data ?? <Map<String, dynamic>>[])
                      z['date'],
                  };
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < 7; i++)
                        _komorkaDnia(
                          _poniedzialek.add(Duration(days: i)),
                          dzis,
                          daty,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: kolorLinia),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(_ustawTydzien),
            child: Wczytywanie(
              dane: _tydzien,
              ponow: () => setState(_ustawTydzien),
              zbuduj: (tydzien) => _listaDnia(tydzien, dzis),
            ),
          ),
        ),
      ],
    );
  }

  Widget _komorkaDnia(DateTime d, DateTime dzis, Set daty) {
    final wybrany = _tenSamDzien(d, _dzien);
    final klucz = d.toIso8601String().substring(0, 10);
    final kropka = _tenSamDzien(d, dzis)
        ? kolorCzerwony
        : daty.contains(klucz)
        ? (wybrany ? Colors.white : kolorGranat.withValues(alpha: 0.35))
        : Colors.transparent;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _wybierz(d),
      child: Container(
        width: 42,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: wybrany ? kolorGranat : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              _dniKrotkie[d.weekday - 1],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: wybrany ? Colors.white : kolorTekst2,
              ),
            ),
            Text(
              '${d.day}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: wybrany ? Colors.white : kolorTekst,
              ),
            ),
            const SizedBox(height: 3),
            CircleAvatar(radius: 2.5, backgroundColor: kropka),
          ],
        ),
      ),
    );
  }

  Widget _listaDnia(List<Map<String, dynamic>> tydzien, DateTime dzis) {
    final klucz = _dzien.toIso8601String().substring(0, 10);
    final zajecia = tydzien.where((z) => z['date'] == klucz).toList();
    final teraz = DateTime.now();
    Map<String, dynamic>? nastepne;
    for (final z in zajecia) {
      if (poczatekZajec(z).isAfter(teraz)) {
        nastepne = z;
        break;
      }
    }

    if (zajecia.isEmpty) return _brakZajec(tydzien);

    final dzien =
        dataSlownie(_dzien, rok: false) +
        (_tenSamDzien(_dzien, dzis) ? ' · dziś' : '');
    final elementy = <Widget>[
      Text(
        dzien,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
      Text(
        '${ileZajec(zajecia.length)} · ${zajecia.first['time_start']}–${zajecia.last['time_end']}',
        style: const TextStyle(fontSize: 13, color: kolorTekst2),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 14,
        children: [
          for (final t in ['Wykład', 'Ćwiczenia', 'Laboratorium'])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 4, backgroundColor: _kolorTypu(t)),
                const SizedBox(width: 5),
                Text(t, style: _sz),
              ],
            ),
        ],
      ),
      const SizedBox(height: 10),
    ];
    for (var i = 0; i < zajecia.length; i++) {
      if (i > 0) elementy.add(_przerwa(zajecia[i - 1], zajecia[i]));
      elementy.add(_kartaZajec(zajecia[i], zajecia[i] == nastepne));
    }
    elementy.addAll([const SizedBox(height: 12), _kartaPrzypomnien()]);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: elementy,
    );
  }

  Widget _przerwa(Map<String, dynamic> a, Map<String, dynamic> b) {
    String naMinuty(String g) {
      final p = g.split(':');
      return '${int.parse(p[0]) * 60 + int.parse(p[1])}';
    }

    final min =
        int.parse(naMinuty(b['time_start'])) -
        int.parse(naMinuty(a['time_end']));
    return Padding(
      padding: const EdgeInsets.only(left: 64, top: 6, bottom: 6),
      child: Row(
        children: [
          const Icon(Icons.coffee_outlined, size: 14, color: kolorTekst2),
          const SizedBox(width: 6),
          Text(
            'Przerwa $min min',
            style: const TextStyle(fontSize: 11, color: kolorTekst2),
          ),
        ],
      ),
    );
  }

  Widget _kartaZajec(Map<String, dynamic> z, bool nastepne) {
    final typ = z['type'] as String;
    final minuty = poczatekZajec(z).difference(DateTime.now()).inMinutes;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 54,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  z['time_start'],
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: nastepne ? kolorCzerwony : kolorTekst,
                  ),
                ),
                Text(
                  z['time_end'],
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: kolorTekst2,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: nastepne ? kolorCzerwony : kolorLinia,
                width: nastepne ? 1.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: _kolorTypu(typ)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            children: [
                              etykieta(
                                typ.toUpperCase(),
                                _kolorTypu(typ),
                                _tloTypu(typ),
                              ),
                              if (nastepne && minuty < 60)
                                etykieta(
                                  'ZA $minuty MIN',
                                  Colors.white,
                                  kolorCzerwony,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            z['title'],
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (z['room'] != '') ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 14,
                                  color: kolorTekst2,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text('sala ${z['room']}', style: _sz),
                                ),
                              ],
                            ),
                          ],
                          if (z['prof'] != '') ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  size: 14,
                                  color: kolorTekst2,
                                ),
                                const SizedBox(width: 5),
                                Expanded(child: Text(z['prof'], style: _sz)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kartaPrzypomnien() {
    return Column(
      children: [
        Karta(
          dzieci: [
            SwitchListTile(
              secondary: ikonaWKwadracie(Icons.notifications_outlined),
              title: const Text('Przypomnienie przed zajęciami'),
              subtitle: const Text(
                'Powiadomienie 15 min wcześniej: przedmiot, sala, prowadzący',
                style: _sz,
              ),
              value: _przypomnienia,
              onChanged: _przelaczPrzypomnienia,
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Źródło: watplan.coobie.dev · grupa z Twojego profilu',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: kolorTekst2),
        ),
      ],
    );
  }

  Widget _brakZajec(List<Map<String, dynamic>> tydzien) {
    // najbliższe zajęcia po wybranym dniu (w obrębie wczytanego tygodnia)
    final klucz = _dzien.toIso8601String().substring(0, 10);
    Map<String, dynamic>? kolejne;
    for (final z in tydzien) {
      if ((z['date'] as String).compareTo(klucz) > 0) {
        kolejne = z;
        break;
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      children: [
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: kolorGranatJasny,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.nightlight_outlined,
              color: kolorGranat,
              size: 44,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Brak zajęć ${_wDzien[_dzien.weekday - 1]}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          '${_dzien.day} ${_miesiaceDopelniacz[_dzien.month - 1]} nie masz zaplanowanych zajęć.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: kolorTekst2),
        ),
        if (kolejne != null) ...[
          const SizedBox(height: 20),
          Karta(
            dzieci: [
              ListTile(
                title: const Text(
                  'NAJBLIŻSZE ZAJĘCIA',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: kolorTekst2,
                    letterSpacing: 0.6,
                  ),
                ),
                subtitle: Text(
                  '${_dniKrotkie[DateTime.parse(kolejne['date']).weekday - 1]} ${data(kolejne['date'], zGodzina: false)} · ${kolejne['time_start']} · ${kolejne['title']}',
                  style: const TextStyle(color: kolorTekst),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _wybierz(DateTime.parse(kolejne!['date'])),
            child: const Text('Przejdź do tego dnia'),
          ),
        ],
        const SizedBox(height: 20),
        _kartaPrzypomnien(),
      ],
    );
  }
}

// ---------------------------------------------------------------- 5. profil

class ZakladkaProfil extends StatefulWidget {
  const ZakladkaProfil({super.key});

  @override
  State<ZakladkaProfil> createState() => _ZakladkaProfilState();
}

class _ZakladkaProfilState extends State<ZakladkaProfil> {
  late Future<Map<String, dynamic>> _ja;
  late Future<Map<String, dynamic>?> _zmiana;
  bool _przypomnienia = true;

  @override
  void initState() {
    super.initState();
    _wczytaj();
    przypomnieniaWlaczone()
        .then((w) {
          if (mounted) setState(() => _przypomnienia = w);
        })
        .catchError((_) {});
  }

  void _wczytaj() {
    _ja = pobierzMnie();
    _zmiana = mojaZmianaDanych();
  }

  Future<void> _przelaczPrzypomnienia(bool w) async {
    setState(() => _przypomnienia = w);
    try {
      await ustawPrzypomnienia(w);
    } catch (e) {
      if (mounted) pokazKomunikat(context, opisBledu(e));
    }
  }

  Future<void> _odswiezPrzypomnienia() async {
    try {
      final ile = await zaplanujPrzypomnienia();
      if (mounted) {
        pokazKomunikat(
          context,
          _przypomnienia
              ? 'Ustawiono $ile przypomnień na 7 dni.'
              : 'Przypomnienia są wyłączone.',
        );
      }
    } catch (e) {
      if (mounted) pokazKomunikat(context, opisBledu(e));
    }
  }

  Future<void> _zmienDane(Map<String, dynamic> ja) async {
    final wyslano = await pokazArkusz<bool>(
      context,
      'Zmiana danych',
      _ZmianaDanych(ja: ja),
    );
    if (wyslano == true && mounted) {
      pokazKomunikat(context, 'Prośba wysłana do dowódcy kompanii.');
      setState(_wczytaj);
    }
  }

  Future<void> _zmienHaslo() async {
    final zmieniono = await pokazArkusz<bool>(
      context,
      'Zmiana hasła',
      const _ZmianaHasla(),
    );
    if (zmieniono == true && mounted) {
      pokazKomunikat(context, 'Hasło zostało zmienione.');
    }
  }

  void _info(String tytul, String tekst) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tytul),
        content: Text(tekst),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _wiersz(
    IconData ikona,
    String etyk, {
    String? wartosc,
    Widget? prawa,
    VoidCallback? naKlik,
  }) {
    return ListTile(
      leading: ikonaWKwadracie(ikona, rozmiar: 34),
      title: Text(
        etyk,
        style: wartosc == null
            ? const TextStyle(fontWeight: FontWeight.w500)
            : _sz,
      ),
      subtitle: wartosc == null
          ? null
          : Text(
              wartosc,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: kolorTekst,
              ),
            ),
      trailing:
          prawa ??
          (naKlik != null
              ? const Icon(Icons.chevron_right, color: kolorTekst2)
              : null),
      onTap: naKlik,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wczytywanie(
      dane: _ja,
      ponow: () => setState(_wczytaj),
      zbuduj: (ja) {
        final imie = ja['first_name'] as String;
        final nazwisko = ja['last_name'] as String;
        final inicjaly =
            '${imie.isNotEmpty ? imie[0] : ''}${nazwisko.isNotEmpty ? nazwisko[0] : ''}';
        return RefreshIndicator(
          onRefresh: () async => setState(_wczytaj),
          child: ListView(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Profil',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: kolorCzerwony,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 31,
                            backgroundColor: kolorGranat,
                            child: Text(
                              inicjaly,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$imie $nazwisko',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ja['rank'] ?? 'stopień nie podany',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: kolorTekst2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              etykieta(
                                'KONTO AKTYWNE',
                                kolorSukces,
                                kolorSukcesJasny,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: kolorLinia),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FutureBuilder(
                      future: _zmiana,
                      builder: (context, stan) {
                        final z = stan.data;
                        if (z == null || z['status'] == 'ZAAKCEPTOWANA') {
                          return const SizedBox();
                        }
                        final czeka = z['status'] == 'OCZEKUJE';
                        return Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: czeka
                                ? kolorOstrzezenieJasny
                                : kolorCzerwonyJasny,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                czeka
                                    ? Icons.hourglass_top
                                    : Icons.block_outlined,
                                color: czeka ? kolorOstrzezenie : kolorCzerwony,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  czeka
                                      ? 'Prośba o zmianę danych z ${data(z['created_at'], zGodzina: false)} czeka na zatwierdzenie przez dowódcę.'
                                      : 'Dowódca odrzucił ostatnią prośbę o zmianę danych.',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Naglowek('Przynależność'),
                    Karta(
                      dzieci: [
                        _wiersz(
                          Icons.groups_outlined,
                          'Kompania',
                          wartosc: '${ja['company_number']} kompania',
                        ),
                        _wiersz(
                          Icons.menu_book_outlined,
                          'Grupa wydziałowa',
                          wartosc: ja['study_group'] ?? '–',
                        ),
                        _wiersz(
                          Icons.shield_outlined,
                          'Rola w aplikacji',
                          wartosc: 'Podchorąży',
                        ),
                      ],
                    ),
                    const Naglowek('Dane konta'),
                    Karta(
                      dzieci: [
                        _wiersz(
                          Icons.alternate_email,
                          'E-mail',
                          wartosc: ja['email'],
                        ),
                        _wiersz(
                          Icons.edit_outlined,
                          'Zmień dane (imię, nazwisko, stopień, grupa)',
                          naKlik: () => _zmienDane(ja),
                        ),
                        _wiersz(
                          Icons.lock_outline,
                          'Zmień hasło',
                          naKlik: _zmienHaslo,
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 6, 4, 0),
                      child: Text(
                        'Zmiana danych wymaga zatwierdzenia przez dowódcę kompanii. Hasło zmieniasz sam.',
                        style: TextStyle(fontSize: 11, color: kolorTekst2),
                      ),
                    ),
                    const Naglowek('Ustawienia'),
                    Karta(
                      dzieci: [
                        _wiersz(
                          Icons.notifications_outlined,
                          'Przypomnienia o zajęciach',
                          wartosc: '15 min przed zajęciami',
                          prawa: Switch(
                            value: _przypomnienia,
                            onChanged: _przelaczPrzypomnienia,
                          ),
                        ),
                        _wiersz(
                          Icons.refresh,
                          'Odśwież plan i przypomnienia',
                          naKlik: _odswiezPrzypomnienia,
                        ),
                      ],
                    ),
                    const Naglowek('Pomoc'),
                    Karta(
                      dzieci: [
                        _wiersz(
                          Icons.help_outline,
                          'Pomoc i najczęstsze pytania',
                          naKlik: () => _info(
                            'Pomoc',
                            'Plan zajęć pochodzi z watplan.coobie.dev według grupy z Twojego profilu.\n\n'
                                'Przypomnienie przychodzi ok. 15 minut przed zajęciami.\n\n'
                                'Wnioski trafiają do dowódcy Twojej kompanii, status zmienia się po jego decyzji.\n\n'
                                'Problem z kontem? Zgłoś się do dowódcy kompanii.',
                          ),
                        ),
                        _wiersz(
                          Icons.info_outline,
                          'O aplikacji',
                          prawa: const Text('wersja 1.0', style: _sz),
                          naKlik: () => _info(
                            'ePchor',
                            'Aplikacja dla podchorążych WAT.\nProjekt zespołowy, wersja 1.0.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kolorCzerwony,
                        side: const BorderSide(
                          color: kolorCzerwony,
                          width: 1.5,
                        ),
                      ),
                      onPressed: () => wyloguj(context),
                      icon: const Icon(Icons.logout),
                      label: const Text('Wyloguj'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ZmianaDanych extends StatefulWidget {
  const _ZmianaDanych({required this.ja});

  final Map<String, dynamic> ja;

  @override
  State<_ZmianaDanych> createState() => _ZmianaDanychState();
}

class _ZmianaDanychState extends State<_ZmianaDanych> {
  late final _pola = {
    for (final k in ['first_name', 'last_name', 'rank', 'study_group'])
      k: TextEditingController(text: widget.ja[k] ?? ''),
  };
  bool _wysylanie = false;

  static const _etykiety = {
    'first_name': 'Imię',
    'last_name': 'Nazwisko',
    'rank': 'Stopień',
    'study_group': 'Grupa wydziałowa',
  };

  @override
  void dispose() {
    for (final c in _pola.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _wyslij() async {
    // wysyłamy tylko pola, które się zmieniły
    final zmiany = <String, String>{
      for (final e in _pola.entries)
        if (e.value.text.trim().isNotEmpty &&
            e.value.text.trim() != (widget.ja[e.key] ?? ''))
          e.key: e.value.text.trim(),
    };
    if (zmiany.isEmpty) {
      pokazKomunikat(context, 'Nic nie zostało zmienione.');
      return;
    }
    setState(() => _wysylanie = true);
    try {
      await poprosOZmianeDanych(zmiany);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        pokazKomunikat(context, opisBledu(e));
        setState(() => _wysylanie = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        podpowiedz(
          'Zmiany zostaną zapisane dopiero po zatwierdzeniu przez dowódcę kompanii.',
        ),
        const SizedBox(height: 8),
        for (final e in _pola.entries)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TextField(
              controller: e.value,
              decoration: InputDecoration(
                labelText: _etykiety[e.key],
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _wysylanie ? null : _wyslij,
          child: Text(_wysylanie ? 'Wysyłanie…' : 'Wyślij do zatwierdzenia'),
        ),
      ],
    );
  }
}

class _ZmianaHasla extends StatefulWidget {
  const _ZmianaHasla();

  @override
  State<_ZmianaHasla> createState() => _ZmianaHaslaState();
}

class _ZmianaHaslaState extends State<_ZmianaHasla> {
  final _stare = TextEditingController();
  final _nowe = TextEditingController();
  final _powtorz = TextEditingController();
  bool _wysylanie = false;

  @override
  void dispose() {
    _stare.dispose();
    _nowe.dispose();
    _powtorz.dispose();
    super.dispose();
  }

  Future<void> _zmien() async {
    if (_nowe.text.length < 8) {
      pokazKomunikat(context, 'Nowe hasło musi mieć co najmniej 8 znaków.');
      return;
    }
    if (_nowe.text != _powtorz.text) {
      pokazKomunikat(context, 'Hasła nie są takie same.');
      return;
    }
    setState(() => _wysylanie = true);
    try {
      await zmienHaslo(_stare.text, _nowe.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        pokazKomunikat(context, opisBledu(e));
        setState(() => _wysylanie = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration pole(String t) =>
        InputDecoration(labelText: t, border: const OutlineInputBorder());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        TextField(
          controller: _stare,
          obscureText: true,
          decoration: pole('Obecne hasło'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _nowe,
          obscureText: true,
          decoration: pole('Nowe hasło (min. 8 znaków)'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _powtorz,
          obscureText: true,
          decoration: pole('Powtórz nowe hasło'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _wysylanie ? null : _zmien,
          child: Text(_wysylanie ? 'Zapisywanie…' : 'Zmień hasło'),
        ),
      ],
    );
  }
}
