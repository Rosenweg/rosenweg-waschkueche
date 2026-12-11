// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:rosenweg_basis/rosenweg_basis.dart';

import 'app.dart';
import 'attrappe.dart';
import 'erinnerung.dart';
import 'seiten/haupt.dart';
import 'wasch_api.dart';

/// Abfrage im Hintergrund (Android, iOS): eigene Reservationen holen und die
/// Erinnerungen 15 Minuten vor Beginn neu planen. Auf geteilten Telefonen und
/// ohne bestehende Anmeldung macht die Basis nichts.
@pragma('vm:entry-point')
void hintergrund() => HintergrundAbfrage.ausfuehren(appAngaben, erinnerungsAbfrage);

Future<void> erinnerungsAbfrage(HintergrundKontext k) async {
  final meine = await WaschApi(k.sitzung.api).meine();
  await erinnerungenAbgleichen(meine, k.speicher);
}

/// rosenwegStarten (rosenweg_basis): Logdatei, Fehlerfang, Anmeldung
/// (Anmeldeschirm mit Karte, QR, Konto; an Stationen still per Kerberos;
/// auf geteilten Telefonen ueber Rosenweg Geraet) und der Updater
/// (aus auf Rosenweg-Stationen, Android, iOS). Erst danach kommt [Haupt].
///
/// push: Meldungen ueber FCM, sonst eigene Verbindung (rosenweg_basis
/// docs/push.md). Jede Meldung stoesst die Abfrage sofort an (Erinnerungen neu
/// planen, z. B. wenn die Verwaltung eine Reservation aendert); bei offener App
/// laden Belegung und eigene Reservationen neu ([neueDaten]).
///
/// vorfuehrung: im Play-Build „Vorführung ansehen“ mit der Attrappe (erfundene
/// Reservationen, kein Server, keine Erinnerungen). RW_ATTRAPPE=1 startet
/// gleich die Vorfuehrung.
void main() {
  if (!rosenwegAttrappeSchalter) HintergrundAbfrage.anmelden(appAngaben, hintergrund);
  rosenwegStarten(
    appAngaben,
    (sitzung) => Haupt(sitzung: sitzung),
    push: RosenwegPush(beiNachricht: (_) => neueDaten.value++),
    vorfuehrung: RosenwegVorfuehrung(transport: Attrappe.new, text: 'Beispiel-Belegung mit erfundenen Reservationen'),
  );
}
