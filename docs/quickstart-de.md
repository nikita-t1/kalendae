# kalendae ausprobieren

Diese Vorabversion ist für Testdaten gedacht. Die Android-App wurde noch nicht auf einem Gerät installiert. Auch der gemeinsame Betrieb mit Docker, SWAG und Thunderbird steht als Praxistest aus.

## Erster Start

1. Richte eine eigene HTTPS-Adresse für kalendae ein. Die [Installationsanleitung](../README.md) beschreibt Docker Compose, das vorhandene SWAG-Netzwerk und die benötigten Umgebungsvariablen.
2. Öffne die Adresse im Browser. Lege mit dem einmaligen Einrichtungsschlüssel ein lokales Konto an. Das Passwort muss mindestens zwölf Zeichen lang sein.
3. Entferne den Einrichtungsschlüssel aus der Konfiguration und erstelle den Anwendungscontainer neu. Dein Konto liegt in PostgreSQL.
4. Öffne die Einstellungen unten links oder über das Menü auf dem Smartphone. Wähle die Sprache und die Zeitzone. Lege bei Bedarf ein zweites Konto an. Jeder Kalender ist zunächst privat.

## Termine und Freigaben

- Wähle oben einen Tag aus. Darunter erscheinen seine Termine oder ein Hinweis auf einen freien Tag. Wische auf dem Telefon im unteren Bereich nach links oder rechts, um den Tag zu wechseln. Im oberen Bereich wechselst du den Monat.
- Lege einen Testtermin über das Plus an. Die App verwendet automatisch die Zeitzone deines Geräts. Wähle eine Wiederholung aus der Liste und markiere die gewünschten Erinnerungen. Änderungen an einer Terminserie gelten momentan für die gesamte Serie. Gelöschte Termine kannst du 30 Tage lang aus dem Papierkorb zurückholen.
- Öffne die Kalenderoptionen im Browser, um einen Kalender zu teilen. Die andere Person kann je nach Freigabe lesen oder bearbeiten. Für Berliner Feiertage wähle DE als Land und BE als Region.
- Nach dem ersten erfolgreichen Abgleich kannst du offline arbeiten. Ein Wolkensymbol kennzeichnet noch ausstehende Änderungen. Warte vor dem Löschen von App-Daten auf den Abgleich. Erinnerungen im Browser brauchen ein geöffnetes Fenster und die entsprechende Berechtigung.
- Erstelle für Thunderbird in den Einstellungen ein eigenes App-Passwort. Wähle dort einen Kalender im Netzwerk und verwende die HTTPS-Adresse, den Benutzernamen und das App-Passwort. Ein WebCal-Link erlaubt nur das Lesen. Behandle ihn wie ein Passwort.

Die [Testübersicht](status.md) nennt die noch offenen Punkte. Bewahre deinen bisherigen Kalender und seine Sicherung auf.
