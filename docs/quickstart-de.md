# kalendae ausprobieren · 0.1.0-alpha.5-dev

Diese Vorabversion ist für Testdaten gedacht. Die Debug-APK wurde erfolgreich gebaut und der lokale Docker-Betrieb geprüft. Der Test auf einem Android-Gerät und der gemeinsame Betrieb mit SWAG und Thunderbird stehen noch aus.

## Android ohne Server

Wähle beim ersten Start **Überspringen und offline nutzen**. Auf dem Gerät kannst du sofort Kalender und Termine anlegen. Über **Einstellungen → Mit Server verbinden** wechselst du später zum Serverkonto. Deine lokalen Termine werden dabei nicht hochgeladen. Nach der Abmeldung siehst du sie wieder. Bei der Deinstallation oder beim Löschen der App-Daten gehen lokale Kalender verloren.

Die Monatsansicht zeigt immer sechs Wochen. In **Agenda und Suche** kannst du auch einzelne Wiederholungen nach Jahr durchsuchen. Über den Stift neben einem eigenen Kalender änderst du Namen und Farbe.

## Erster Start mit Server

1. Richte eine eigene HTTPS-Adresse für kalendae ein. Die [Installationsanleitung](../README.md) beschreibt Docker Compose, das vorhandene SWAG-Netzwerk und die benötigten Umgebungsvariablen.
2. Öffne die Adresse im Browser. Lege mit dem einmaligen Einrichtungsschlüssel ein lokales Konto an. Das Passwort muss mindestens zwölf Zeichen lang sein.
3. Entferne den Einrichtungsschlüssel aus der Konfiguration und erstelle den Anwendungscontainer neu. Dein Konto liegt in PostgreSQL.
4. Öffne die Einstellungen unten links oder über das Menü auf dem Smartphone. Wähle die Sprache. Im Browser findest du die Anzeigezeitzone unter **Darstellung und Region**. Als Administrator kannst du unter **Verwaltung** im Browser Konten anlegen, deaktivieren und wieder aktivieren. Jeder Kalender ist zunächst privat.

## Kalenderansicht und Einstellungen

Im Browser steht die zweite Navigation links neben dem gewählten Bereich. Auf schmalen Bildschirmen nutzt du die Auswahlliste. Unter Android öffnet jeder Eintrag eine eigene Seite. Die Anzeigeeinstellungen gelten auf dem jeweiligen Gerät.

- **Profil** zeigt Benutzernamen und Rolle. Anzeigename und Avatarfarbe gelten auf allen Geräten. Ein leerer Anzeigename zeigt wieder den Benutzernamen an. Über **Passwort ändern** legst du online ein neues Passwort fest.

- **Kalenderansicht** zeigt auf Wunsch die Kalenderwoche als KW an. Maßgeblich ist der Donnerstag der Zeile. Das gilt auch bei Wochenbeginn am Sonntag.
- **Neue Termine** legt Kalender, Beginn, Dauer und Erinnerungen fest. Die Anzeigezeitzone im Browser ändert die Gerätezeitzone für neue Termine nicht.
- **Wetter** ist zunächst ausgeschaltet. Suche nach Ort oder Postleitzahl und wähle einen Treffer aus. Der Server sendet Suchbegriff und Sprache sowie für die Vorhersage gerundete Ortskoordinaten an Open-Meteo. Für bis zu 16 Tage siehst du über den Terminen des ausgewählten Tages Symbol, Höchst- und Tiefstwert in °C. Mit **Ausschalten** entfernst du den Ort.
- **Kalender exportieren** speichert einen Kalender als ICS-Datei. Warte zuerst auf den Abgleich. Der Export enthält den Serverstand ohne Papierkorb. Android fragt nach dem Speicherort. Bereits gespeicherte Dateien bleiben nach dem Entzug einer Freigabe lesbar.
- **Info** zeigt Version, Server, Lizenz und Kurzanleitung. [Beispiel für die Einstellungen](screenshots/prefs.png)

Bei offline gespeicherten Terminen plant Android einen Abgleich im Hintergrund, sobald wieder eine Verbindung möglich ist. Der Energiesparmodus kann den Abgleich verzögern.

## Android im lokalen Testnetz

Verwende im Alltag HTTPS. Für einen isolierten Test mit Wegwerfdaten kannst du bei der Anmeldung **Lokales HTTP zum Testen erlauben** aktivieren und eine private IPv4-Adresse mit Port wie `http://192.168.1.50:3000` eingeben. Passwort, Sitzungstoken und Kalender sind bei HTTP unverschlüsselt.

Lege das Testkonto zuerst am Rechner mit `bash start-local.sh` an. Warte auf den Abgleich und beende den Dienst mit Strg+C. Starte ihn im gleichen Modus (Docker oder nativ) mit `bash start-local.sh --lan`. Gib die angezeigte Adresse auf dem Telefon im selben Netz ein. Bei mehreren Netzwerkkarten kannst du die private IPv4-Adresse des Rechners angeben, zum Beispiel `bash start-local.sh --lan 192.168.1.50`. Ohne `--lan` ist der Dienst wieder nur lokal erreichbar. Auf dem Telefon zeigt `127.0.0.1` auf das Telefon selbst. [Hinweise zum Testbetrieb](../README.md#local-android-testing)

## Termine und Freigaben

- Wähle oben einen Tag aus. Darunter erscheinen seine Termine oder ein Hinweis auf einen freien Tag. Wische auf dem Telefon im unteren Bereich nach links oder rechts, um den Tag zu wechseln. Wische im oberen Bereich nach oben für den nächsten Monat oder nach unten für den vorherigen. Auch seitliches Wischen funktioniert.
- Lege einen Testtermin über das Plus an. Die App verwendet automatisch die Zeitzone deines Geräts. Wähle eine Wiederholung aus der Liste und markiere die gewünschten Erinnerungen. Für einen Teil der Serie wählst du **Diese und folgende Termine** und das Datum einer späteren Wiederholung. Zum Verschieben der ganzen Serie wählst du den Zielkalender aus. Für beide Aktionen brauchst du im Serverkonto eine Verbindung und einen aktuellen Datenstand. Gelöschte Termine kannst du 30 Tage lang aus dem Papierkorb zurückholen.
- Öffne die Kalenderoptionen im Browser, um einen Kalender zu teilen. Die andere Person kann je nach Freigabe lesen oder bearbeiten. Für Berliner Feiertage wähle DE als Land und BE als Region.
- Im Serverkonto kannst du nach dem ersten erfolgreichen Abgleich offline arbeiten. Ein Wolkensymbol kennzeichnet noch ausstehende Änderungen. Warte vor dem Löschen von App-Daten auf den Abgleich. Erinnerungen im Browser brauchen ein geöffnetes Fenster und die entsprechende Berechtigung.
- Erstelle für Thunderbird im Browser unter **Einstellungen → Hinweise und Zugriff** ein eigenes App-Passwort. Wähle dort einen Kalender im Netzwerk und verwende die HTTPS-Adresse, den Benutzernamen und das App-Passwort. Ein WebCal-Link erlaubt nur das Lesen. Behandle ihn wie ein Passwort.

Die [Testübersicht](status.md) nennt die noch offenen Punkte. Bewahre deinen bisherigen Kalender und seine Sicherung auf.
