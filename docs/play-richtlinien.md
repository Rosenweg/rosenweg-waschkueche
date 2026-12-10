# Google Play: Berechtigungen und Erklärungen

Stand 10.12.2026 (rosenweg_basis 0.17.0). Was Rosenweg Waschküche (`ch.rosenweg4303.waschkueche`) an heiklen
Berechtigungen und Vordergrund-Diensten hat, wozu, und was in der Play Console
einzutragen ist. Vorlage: Rosenweg Messenger und Rosenweg Uhr
(`docs/play-richtlinien.md`). Die Play-Richtlinien selbst (Vordergrund-Dienste,
Datensicherheit) vor dem Einreichen nochmals lesen – Google ändert sie:

- Typen von Vordergrund-Diensten: <https://developer.android.com/develop/background-work/services/fgs/service-types>
- Play-Erklärung der Vordergrund-Dienste: <https://support.google.com/googleplay/android-developer/answer/13392821>

Der Play-Build (`play: true` in `.github/workflows/app.yml`, Gradle
`-ProsenwegPlay=true`, Dart `ROSENWEG_PLAY`) lässt den Rosenweg Updater und
damit `REQUEST_INSTALL_PACKAGES` weg. Ein eigenes Manifest-Overlay
(`src/play/`) braucht die App nicht: sie hat keine eingeschränkten
Berechtigungen (kein SMS, keine Anrufliste, kein Standort, kein Vollbild-Intent).

## Übersicht

| Berechtigung / Typ | Woher | Wofür | Play |
|---|---|---|---|
| `INTERNET`, `ACCESS_NETWORK_STATE` | App, Basis, Firebase | Rosenweg-Server, Push, Netzprüfung für die eigene Verbindung | normal; Datensicherheit ausfüllen |
| `POST_NOTIFICATIONS` (Laufzeit, 13+) | Basis (Benachrichtigung, Zustellung) | Benachrichtigungen der App, Hinweis der eigenen Verbindung | Laufzeit-Abfrage, erst wenn die Person sie einschaltet |
| `RECEIVE_BOOT_COMPLETED` | Basis (WorkManager, Zustellung) | Abfrage im Hintergrund und eigene Verbindung nach dem Neustart | normal |
| `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_SPECIAL_USE` | Basis 0.17 (commons-rosenweg `zustellung`) | Dienst `ZustellungDienst`: eigene Verbindung, siehe unten | Erklärung in der Console |
| `com.google.android.c2dm.permission.RECEIVE` | Firebase Messaging | FCM empfangen | normal |
| `CAMERA` (optional) | Basis (Anmeldeschirm) | QR-Code zum Anmelden, erst beim Tippen gefragt | Laufzeit-Abfrage |
| `NFC` | Basis (Anmeldeschirm) | Rosenweg-Karte zum Anmelden | normal |
| `ch.rosenweg4303.permission.ANLAGE` | Basis | geteilte Telefone (Rosenweg Gerät), nur Rosenweg-Signatur | eigene Signatur-Berechtigung |
| ~~`REQUEST_INSTALL_PACKAGES`~~ | Rosenweg Updater | nur im APK über Rosenweg /apps | im Play-Build entfernt (Basis 0.15) |

## Vordergrund-Dienst (Play Console: „Foreground service types“)

### specialUse – `ZustellungDienst` (eigene Verbindung, aus der Basis)

Meldungen kommen normalerweise über Firebase Cloud Messaging (Projekt
`rosenweg-4303`). Nur wenn FCM nicht zustellen kann, hält die App eine
eigene MQTT-Verbindung zum Rosenweg-Server in einem Vordergrund-Dienst.
Im Manifest mit `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` (aus commons-rosenweg
`zustellung` 0.1.0, wie in der Uhr).

| | |
|---|---|
| Was | Eigene Verbindung (MQTT über WebSocket/TLS) zum Rosenweg-Server, **nur** solange FCM nicht zustellen kann: keine Google-Play-Dienste, kein FCM-Token bzw. nicht beim Server angemeldet, Server ohne FCM für die App, Netz ohne geprüftes Internet aber Rosenweg-Server erreichbar, Krisenmodus, oder die Person hat „Immer eigene Verbindung“ gewählt. Endet von selbst, sobald FCM wieder geht (entprellt 3 min). Nie abgemeldet, nie in der Vorführung. |
| Warum `specialUse` | `remoteMessaging` ist für Weiterleiten von Textnachrichten zwischen Geräten; `dataSync` darf ab Android 15 nicht aus `BOOT_COMPLETED` starten und hat ein Zeitlimit; `connectedDevice` ist für externe Geräte. |
| Wahrnehmbar | dauerhafte, leise Benachrichtigung „Eigene Verbindung zum Rosenweg“; die Einstellungen zeigen „Meldungen: eigene Verbindung (Grund)“. |
| Start | nur wenn die Regel es verlangt; aus dem Hintergrund nur, wo Android es erlaubt (App sichtbar, `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`). Keine Ausnahme von der Akku-Optimierung, keine genauen Wecker. |

Erklärung für die Console (englisch, wie dort verlangt):

> Rosenweg Waschküche lets residents of a residential cooperative book the shared laundry rooms and reminds them shortly before their booking. Updates are announced by the cooperative's own server through
> Firebase Cloud Messaging; a message makes the app fetch the user's bookings at once and reschedule its local reminders (e.g. when the administration moves or cancels a booking). When FCM cannot deliver – the device has
> no Google Play services, no FCM token can be obtained or registered, or the
> local network has no internet access during an outage while the
> cooperative's own server is still reachable – or when the user explicitly
> chooses "always use own connection", the app keeps a single low-bandwidth MQTT
> connection to the same self-hosted server in a foreground service. The
> service shows a permanent notification ("Eigene Verbindung zum Rosenweg"),
> stops automatically as soon as FCM works again, and never runs while the user
> is signed out or in the demo. No other foreground service type fits:
> remoteMessaging is for relaying messages between devices, dataSync is limited
> in duration and may not start at boot.

Folgen bei Unterbrechung (englisch):

> A booking moved or cancelled by the administration would only be noticed with the next periodic check (about every 15 minutes) or when the app is opened; the reminder could come at the old time.

Video für die Console: Gerät ohne Google-Play-Dienste (oder WLAN ohne
Internet) → App anmelden → Benachrichtigung „Eigene Verbindung zum Rosenweg“
erscheint, die Einstellungen zeigen den Grund; WLAN mit Internet → nach 3 min
verschwindet die Benachrichtigung („Meldungen: Google (FCM)“).

## Datensicherheit

Erhoben werden Name und E-Mail der angemeldeten Person (Konto der Genossenschaft) und ihre Reservationen der Waschküche. Alles geht nur an den Rosenweg-Server (selbst betrieben) und an
Firebase Cloud Messaging (nur Gerätetoken und Datennachrichten ohne Inhalt).
Keine Werbung, kein Tracking, keine Weitergabe an Dritte.

## Zugang für die Prüfung (Play Console: „App-Zugriff“)

Kein Prüfkonto (Entscheid Stefan 10.12.2026, wie im Messenger): ein echtes
Konto sähe echte Personen und Daten der Genossenschaft. Stattdessen zeigt der
Play-Build (`rosenwegPlayBuild`) vor der Anmeldung eine Startseite mit
„Anmelden“ und „Vorführung ansehen“ (rosenweg_basis `RosenwegVorfuehrung`,
`docs/vorfuehrung.md`). Die Vorführung läuft mit der Attrappe der App
(`lib/attrappe.dart`): erfundene Belegung und Reservationen (keine echten Personen); Erinnerungen werden dort nicht geplant, ohne Server, nichts wird gesendet.

Text für die Console („Weitere Informationen“, englisch):

> The app is for residents of the Rosenweg housing cooperative; accounts are
> created by the cooperative, so no reviewer account can be provided. To review
> all features without an account, tap "Vorführung ansehen" (Demo) on the start
> screen. The demo uses an invented laundry schedule and bookings (no real people) and schedules no real reminders, works offline and sends nothing.
