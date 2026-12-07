// Punkt startowy aplikacji ePchor: motyw (kolory jak w Żołnierz RP 2.0), logo, język polski.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'logowanie.dart';
import 'powiadomienia.dart';

// Kolory z projektu w Figmie (ePchor – projekt widoku podchorążego)
const kolorGranat = Color(0xFF0A1F66);
const kolorGranatJasny = Color(0xFFE6EBF7);
const kolorCzerwony = Color(0xFFE3202D);
const kolorCzerwonyJasny = Color(0xFFFDE8EA);
const kolorTlo = Color(0xFFF4F7FC);
const kolorLinia = Color(0xFFDCE3F0);
const kolorTekst = Color(0xFF0F1A3A);
const kolorTekst2 = Color(0xFF5B6584);
const kolorSukces = Color(0xFF1B7F47);
const kolorSukcesJasny = Color(0xFFE3F4EA);
const kolorOstrzezenie = Color(0xFFB86A00);
const kolorOstrzezenieJasny = Color(0xFFFFF1DB);
const kolorNeutralny = Color(0xFF5F6676);
const kolorNeutralnyJasny = Color(0xFFEDEFF3);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await przygotujPowiadomienia();
  runApp(const EpchorApp());
}

class EpchorApp extends StatelessWidget {
  const EpchorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ePchor',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pl'),
      supportedLocales: const [Locale('pl')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: kolorGranat,
          primary: kolorGranat,
          secondary: kolorCzerwony,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: kolorTlo,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: kolorTekst,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            color: kolorTekst,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: kolorGranatJasny,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => TextStyle(
              fontSize: 11,
              fontWeight: s.contains(WidgetState.selected)
                  ? FontWeight.bold
                  : FontWeight.w500,
              color: s.contains(WidgetState.selected)
                  ? kolorGranat
                  : kolorTekst2,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(
              color: s.contains(WidgetState.selected)
                  ? kolorGranat
                  : kolorTekst2,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            side: const BorderSide(color: kolorLinia, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: const EkranLogowania(),
    );
  }
}

// Logo aplikacji: granatowy kwadrat, mała czerwona "e" i duża biała "P" (tak jak ikona na pulpicie).
class LogoEpchor extends StatelessWidget {
  const LogoEpchor({super.key, this.rozmiar = 40});

  final double rozmiar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: rozmiar,
      height: rozmiar,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kolorGranat,
        borderRadius: BorderRadius.circular(rozmiar * 0.22),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'e',
              style: TextStyle(color: kolorCzerwony, fontSize: rozmiar * 0.36),
            ),
            TextSpan(
              text: 'P',
              style: TextStyle(color: Colors.white, fontSize: rozmiar * 0.68),
            ),
          ],
        ),
        style: const TextStyle(fontWeight: FontWeight.w900, height: 1),
      ),
    );
  }
}
