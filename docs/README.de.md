[English](../README.md) · **Deutsch** · [Français](README.fr.md) · [Italiano](README.it.md)

# HomePad für macOS

HomePad ist eine SwiftUI-Menüleisten-App mit integriertem Hummingbird-Server. Eine einzige `HomePad.app` enthält den Server, die lokale Administration, zwei unabhängige Beispiel-Plugins und die Oberfläche für das iPad 1. Zum Betrieb werden weder Python noch Docker benötigt.

![Tagesansicht](Heute.png)

[Plugins hinzufügen und entwickeln](PLUGINS.md) · [Hochformat](Hochformat.png) · [Prüfstand](TESTS.md)

## Installation und Sprache

Für den ersten Start folge dem Abschnitt [Quellcode und Build](#quellcode-und-build). Kopiere danach die App aus `dist` nach `~/Applications`. HomePad startet auf Englisch. In der Menüleiste unter **Settings & Plugins… → HomePad → Language** kannst du Deutsch einstellen. Auf dem iPad wählst du **Customize → Language → Deutsch → Save**. Die Web-Administration hat eine eigene Sprachauswahl oben rechts. Die Abbildungen zeigen Beispieldaten. Meldungen von SRF und persönliche Inhalte bleiben in ihrer Originalsprache.

## Start und Bedienung

1. Öffne `~/Applications/HomePad.app`. Das Bergsymbol in der Menüleiste öffnet **Einstellungen und Plugins …**. Das Schliessen des Fensters lässt die App weiterlaufen. Zum Stoppen **HomePad beenden** auswählen.
2. Das [Dashboard am Mac](http://127.0.0.1:8787/) und die [lokale Administration](http://127.0.0.1:8788/) sind getrennt. Die native Ansicht **Widgets** speichert die Belegung sofort. Den Wetterort kannst du in der App oder im Browser wählen. Im Browser lassen sich zusätzlich Startseite, Farbschema, Bild- und Ansichtswechsel sowie Abrufintervalle ändern. Nach Änderungen in der App eine bereits geöffnete Administration vor dem Speichern neu laden.
3. Unter **HomePad** steht die freigegebene URL. Bei einer frischen Installation eine private Adresse auf en0 im vertrauten Heimnetz freigeben. Nach einem Adresswechsel ist die neue Adresse separat zu bestätigen. Die App prüft en0 alle acht Sekunden. Eine DHCP-Reservierung am Router hält die Adresse stabil.
4. Öffne auf dem iPad im selben WLAN die im HomePad-Menü angezeigte Adresse. Wenn der Name fehlschlägt, teste die numerische Adresse. Netzmaske, Client-Isolation und Firewall prüfen. Keine Routerfreigabe einrichten.
5. In Safari **Zum Home-Bildschirm** auswählen und über das neue Icon öffnen. Das Panel nutzt HTML, klassisches CSS, ES5, XMLHttpRequest, lokale Grafiken und ein 72 × 72-Pixel-Icon. Hochformat, Querformat und Standalone-Modus sind vorgesehen.
6. Für Dauerbetrieb unter **HomePad → Bei der Anmeldung starten** einschalten. Der Schalter verwendet SMAppService. Er ist anfangs aus. Mac und WLAN müssen erreichbar bleiben. HomePad ändert keine Energieeinstellungen oder Bildschirmsperren.

**Heute**, **Entwicklung**, **System**, **Zuhause**, **Bilder** und **Uhr** sind per Berührung erreichbar. **Auto** startet die Rotation, **Pause** hält sie an. Sonne und Mond wechseln die Darstellung für die aktuelle Sitzung. Ein Tipp auf **SRF News** öffnet alle Schlagzeilen des aktuellen Feeds im Vollbild. Tippe auf einen Titel, um den Artikel als Text zu lesen. **‹ Schlagzeilen** führt an die bisherige Position zurück. Bei Videos oder fehlendem Artikeltext bleibt der Link zum Original.

## Panel direkt am iPad anpassen

Tippe oben rechts auf **Anpassen**. Im Vollbild zuerst auf das Foto tippen. Wähle die Startansicht und den automatischen Wechsel. Unter **Widgets** kannst du für **Heute**, **Entwicklung**, **System** und **Zuhause** jeden Platz belegen. **Speichern** aktualisiert die Belegung sofort, die Startansicht gilt beim nächsten Laden. **Mac-Vorgaben übernehmen** setzt die Auswahl im Formular zurück. Erst **Speichern** übernimmt sie.

Die Option **Bilderrahmen im selben Tab wiederherstellen** ist anfangs aktiv. Sie hat nach einer manuellen Wahl von **Bilder** beim Neuladen Vorrang. Wenn du immer mit **Heute** starten möchtest, wähle **Heute** und schalte die Wiederherstellung aus. Für einen dauerhaften Bilderrahmen wähle **Bilder** und **Aus** beim automatischen Wechsel.

Die Einstellungen gelten pro Browser und Adresse. Verwende auf dem iPad daher immer denselben Zugang, etwa `mein-mac.local`. HomePad speichert die Auswahl in `localStorage`, ersatzweise in einem Cookie für bis zu ein Jahr. Ist beides gesperrt, gilt die Auswahl bis zum Neuladen. Für die Datenabfrage übermittelt das Panel die abweichenden Widget-Plätze. Der Server berücksichtigt nur bekannte Widgets und am Mac freigegebene Plugins. Geräte im freigegebenen Heimnetz können auch Widgets auswählen, die auf den Standardseiten keinen Platz haben. Zugriffe und private Vorschaufreigaben bleiben am Mac geregelt.

## Diashow

Tippe auf **Bilder**, um die Diashow im Vollbild zu starten. Die Fotos wechseln weiter, der automatische Seitenwechsel pausiert. Tippe auf das Foto oder den schwarzen Rand, um die Bedienleisten einzublenden. Ein weiterer Tipp auf das Foto öffnet dasselbe Bild wieder im Vollbild. Für die Ansicht ohne Safari-Leisten öffne HomePad über das Icon auf dem Home-Bildschirm.

**Wische mit einem Finger nach links**, um sofort das nächste Foto zu sehen. Das funktioniert auch bei eingeblendeten Bedienleisten. Die Wartezeit bis zum nächsten automatischen Bildwechsel beginnt mit jedem Wischen neu.

- **Ganzes Foto** zeigt das vollständige Motiv, bei Bedarf mit Rändern. Das ist die Voreinstellung.
- **Bild füllen** vergrössert das Foto ohne Verzerrung und zeigt den mittleren Ausschnitt. Bei Hochkantfotos im Querformat entfallen oben und unten Bildteile.

Die Auswahl oben links gilt für die gesamte Diashow. Der Browser speichert sie lokal, sofern der Speicher verfügbar ist. Bei aktivierter Wiederherstellung merkt sich Safari den manuell gewählten Bilderrahmen beim Neuladen im selben Tab. Eine andere Ansicht oder **Auto** hebt diese Fixierung auf. Wenn **Bilder** über die automatische Rotation erscheint, läuft der Seitenwechsel weiter.

## Wetterort

Unter **HomePad → Wetterort** einen Ort oder eine Postleitzahl eingeben, etwa Zofingen oder 4800. **Suchen** anklicken und den passenden Treffer wählen. In der Mac-App speichert ein Klick auf den Treffer die Auswahl direkt. In der [Web-Administration](http://127.0.0.1:8788/) unter **Wetterort** den Treffer im Auswahlfeld prüfen und unten **Speichern** anklicken. Die Suche nutzt [Open-Meteo mit Ortsdaten von GeoNames](https://open-meteo.com/en/docs/geocoding-api). Der Suchbegriff geht an den Suchdienst, für das Wetter werden die gewählten Koordinaten verwendet. Nur der Ortsname erscheint auf dem Panel.

## Zugriffe am Mac

Bergsymbol → **Einstellungen und Plugins … → Zugriffe**. Die Schalter stoppen oder aktivieren die Abfrage in HomePad. In macOS vergebene Rechte kannst du zusätzlich unter **Datenschutz & Sicherheit** entziehen. Alle angezeigten Werte sind im freigegebenen Heimnetz lesbar. Die Zugriffsverwaltung steht ausschliesslich in der Mac-App zur Verfügung.

- **Kalender und Erinnerungen** einzeln anfragen und die macOS-Dialoge bestätigen. Beide Werte erscheinen im Widget **Kalender & Aufgaben**.
- **Apple Mail** über **Prüfen & aktivieren** öffnen und die Automation erlauben. HomePad fragt die Zahl ungelesener Nachrichten im Posteingang ab. Nach der Einrichtung muss Mail für die Aktualisierung laufen. Der Zähler erscheint bei **Kalender & Aufgaben** und kann als **Apple Mail** separat platziert werden.
- **Apple Home** liefert einen Wert über einen selbst erstellten [Mac-Kurzbefehl](https://support.apple.com/guide/shortcuts-mac/run-shortcuts-from-the-command-line-apd455c82f02/mac). Öffne Kurzbefehle und erstelle **HomePad Status**. Verwende eine Home-Aktion zum Abruf eines Gerätestatus, etwa der Temperatur eines Sensors. Gib das Ergebnis mit der letzten Aktion **Text** aus, beispielsweise als `21,5 °C`, `Ein`, `Aus` oder Zahl. Teste den Kurzbefehl zuerst in Kurzbefehle und erteile dort die Home-Freigabe. Klicke danach in HomePad auf **Prüfen & aktivieren**. Der Kurzbefehl wird wiederholt ausgeführt. Verwende nur einen selbst geprüften Kurzbefehl ohne Schaltbefehle oder Rückfragen.
- **Home Assistant** mit der Serveradresse ohne Pfad und einem langlebigen Zugriffstoken aus dem Home-Assistant-Profil verbinden. HTTPS bevorzugen. Bei HTTP im Heimnetz wird auch der Token unverschlüsselt übertragen. **Prüfen & aktivieren** testet den Zugriff vor dem Speichern im macOS-Schlüsselbund. [GET /api/states](https://developers.home-assistant.io/docs/api/rest/) liefert die Zustände. Die Karte **Smart Home** zeigt neben dem Wert aus Apple Home die Zahl eingeschalteter Licht- und Schalter-Entitäten sowie die Zahl nicht verfügbarer Entitäten. **Ausschalten** pausiert den Abruf. **Token entfernen** löscht die lokale Kopie. Den Token selbst widerrufst du in Home Assistant.
- **Entwicklung & System** bietet Schalter für Docker, Codex, Claude Code und Antigravity / Gemini. Die Ansicht **Entwicklung** hat sechs Plätze. Die zusätzlichen Karten werden bei der Übernahme alter Einstellungen automatisch eingefügt.

### Vorschauen und Listen

Unter **Zugriffe → Vorschauen im Heimnetz** schaltest du die Titel für Kalender und Aufgaben, Mail und Coding-Assistenten separat ein. Die bisherigen Freigaben für Zähler bleiben erhalten. Bei ausgeschalteter Vorschau werden keine Titel dieser Quelle ausgeliefert. Das Panel lädt pro Liste nur die ersten beiden Einträge und ruft die vollständige Liste beim Antippen ab. Während eine Liste geöffnet ist, pausiert der Seitenwechsel.

- **Kalender & Aufgaben** zeigt laufende und kommende Termine der nächsten 30 Kalendertage einschliesslich heute. Abgesagte und beendete Termine entfallen. Die offenen Erinnerungen sind nach Fälligkeit sortiert, undatierte stehen am Ende. In der Liste erscheinen auch ungelesene Mails, sofern die Mailvorschau aktiv ist.
- **Apple Mail** zeigt den Betreff und in der Liste die Empfangszeit aller ungelesenen Nachrichten im Posteingang, neueste zuerst. Die Nachrichten bleiben ungelesen. HomePad ruft keine Nachrichtentexte ab.
- **Entwicklung** zeigt je Assistent bis zu 20 zuletzt bearbeitete Themen mit Zeitangabe, sofern lokale Sitzungstitel vorliegen. Die Uhrzeit gibt die letzte Aktivität der Sitzung an. Ein Titel allein sagt nichts darüber aus, ob noch ein Auftrag läuft.
- **System → Dienste** öffnet die sortierte Liste der für den Mac-Benutzer sichtbaren TCP-Ports im Zustand LISTEN mit Prozessnamen. Pro Port werden IPv4 und IPv6 zusammengefasst.

Alle freigegebenen Informationen sind im zugelassenen Heimnetz ohne Anmeldung über HTTP lesbar. Auch Betreffzeilen, Kalender- und Sitzungstitel können vertrauliche Informationen enthalten.

### Docker

Unter **System → Docker** siehst du die Anzahl aktiver Container und für die ersten drei in alphabetischer Reihenfolge den Namen, die CPU-Auslastung und den RAM-Verbrauch. Tippe auf die Karte für die vollständige Liste. **RAM %** gibt an, wie viel des von Docker gemeldeten Speicherlimits der jeweilige Container belegt. Die Detailansicht pausiert den Seitenwechsel, die Messwerte werden weiterhin aktualisiert. Das Abrufintervall beträgt standardmässig 60 Sekunden und lässt sich in der Web-Administration ändern.

Bei aktivierter Docker-Karte sind auch die Containernamen im freigegebenen Heimnetz sichtbar. Wenn die Statistikabfrage ausfällt, versucht HomePad die Namen separat zu laden. Ein Strich kennzeichnet fehlende Messwerte.

## Erweiterungen

Unter **Plugins → Beispiel hinzufügen** sind **Kalenderwoche** und **Mac-Akku** verfügbar. Erst am Mac freigeben und anschliessend unter **Widgets** zuweisen. Weitere `.homepadplugin`-Ordner unter `~/Library/Application Support/HomePad/Plugins` ablegen und **Neu laden** wählen. Für eigene Karten genügt ein separates ausführbares Programm mit JSON-Ausgabe und einem Manifest. Die App muss dafür nicht neu gebaut werden.

Plugins laufen mit Benutzerrechten. Nur vertrauenswürdige Programme freigeben. Die Anwendung gibt kein Plugin-HTML an das iPad weiter. Die generischen Karten zeigen Textzeilen oder einen Hinweis. [Beispiele, Format, Installation und Sicherheitsgrenzen](PLUGINS.md)

## Daten und Zugriffe

| Quelle | Auswertung |
| --- | --- |
| Git | Lokaler Status in den ersten zwei Ebenen von `~/Projects` und `~/Swift Projects`. Neue Dateien zählen, Submodule bleiben ausgenommen. Keine Remote-Abfrage. |
| Xcode | Der jüngste protokollierte Build und das jüngste Testpaket können zu unterschiedlichen Projekten gehören. Für Tests zählt die Änderungszeit der Info.plist. Die angezeigte Abschlusszeit kommt aus dem Ergebnis. xcresulttool arbeitet auf einer temporären Kopie bis 300 MB. |
| Codex | Schätzung anhand von Sitzungsdateien von heute und gestern, die in den letzten 15 Minuten verändert wurden. Die letzten 1 MiB pro Datei werden nach Start-, Ende- und Abbruchmarken durchsucht. Inaktive, abgestürzte oder ältere Sitzungen können falsch eingeordnet werden. Optional kurze Namen nicht archivierter Sitzungen aus der lokalen Zustandstabelle. |
| Claude Code und Antigravity / Gemini | Anzahl in 15 Minuten geänderter lokaler Sitzungen und letzte Änderung. Dateimetadaten aus `~/.claude/projects`, `~/.gemini/antigravity*/conversations` und Gemini-CLI-Chatordnern unter `~/.gemini/tmp`. Optional Titel aus Claude-Titelzeilen und lokalen Antigravity-Zusammenfassungen. Keine Gesprächsverläufe auf dem Panel. Hintergrundänderungen können mitzählen, ohne dass eine Aufgabe läuft. |
| Second Brain | **Zugriffe → Obsidian-Vault auswählen …** und den Ordner `2ndBrain` wählen. Die App zählt Markdown-Dateien und Teilmengen unter `raw/ThoughtPeg` und `Reminder`. Keine Titel oder Inhalte. Reminder-Dateien sind keine bestätigten offenen Aufgaben. |
| Kalender und Erinnerungen | Unter **Zugriffe** separat anfordern. EventKit benötigt dafür Vollzugriff. Ohne Vorschau zählt HomePad heutige Termine und offene Erinnerungen. Die macOS-Freigabe bleibt deine Entscheidung. |
| Mac | Mach-CPU-Stichprobe, RAM-Schätzung aus freien und inaktiven Speicherseiten, Platz auf dem Benutzer-Volume, kumulierte Übertragungsmengen von en0, Prozesszahl, sichtbare TCP-Ports mit Prozessnamen und Startzeit. |
| Docker | Namen, CPU-Auslastung, RAM-Verbrauch, Limit und RAM-Anteil laufender Container über `docker stats --no-stream` am lokalen Docker-Desktop-Socket. HomePad startet Docker nicht. |
| 3D-Druck | Anzahl und letzte Änderung der G-Code-Dateien in `~/3D-Models`. Kein Live-Zugriff auf den Drucker. |
| Wetter und Nachrichten | Der Mac ruft [Open-Meteo](https://open-meteo.com/en/docs) und [SRF News](https://www.srf.ch/news/bnf/rss/1646) per HTTPS ab. Zürich ist der voreingestellte Beispielort. Der Wetteranbieter erhält die gewählten Stadtkoordinaten. Für rein lokale Daten Wetter ausschalten und alle SRF-Karten ersetzen. |
| Bilderrahmen | Standardmässig lokale macOS-Motive. Für eigene Bilder unter **Zugriffe** den Freigabeordner öffnen, JPG und PNG hineinkopieren und im Web-Admin **Freigabeordner** auswählen. Bis 100 Dateien, unter 25 MB, höchstens 32 Megapixel. ImageIO liefert neue JPEGs bis 1024 Pixel ohne Originalmetadaten. Die Fotos-Mediathek bleibt privat. |

## Zugriffsschutz und Speicherung

Das iPad erhält zusammengefasste Werte. Der Server akzeptiert auf Port 8787 nur Lesezugriffe, prüft Host und Quelladresse und bindet an Loopback sowie bei Freigabe an eine bestimmte private IPv4-Adresse im /24-Netz von en0. Er vertraut keinen Proxy-Headern. Die Administration auf 127.0.0.1:8788 prüft zusätzlich Origin und ein CSRF-Token. Plugin-Freigaben erfolgen nur in der Mac-App.

HTTP ist unverschlüsselt. Alle Geräte des zugelassenen Subnetzes können angezeigte Daten und freigegebene Bilder lesen. Der Adressvergleich erkennt kein fremdes WLAN mit gleicher Adressvergabe. Vor Reisen die Freigabe ausschalten. Nur im geschützten Netz verwenden. Keine öffentliche Freigabe, kein Tunnel oder Reverse-Proxy. Lokale Benutzer mit Zugriff auf den Mac können die Konfiguration ändern.

Unter `~/Library/Application Support/HomePad` liegen `settings.json`, lokale Zugriffsoptionen und die Home-Assistant-Adresse in `permissions.json`, die Plugin-Fingerabdrücke in `approved.json`, gegebenenfalls ein lokaler Ordnerverweis in `vault.bookmark`, `Plugins` und `Bilder`. Die Netzwerkadresse wird in den Benutzereinstellungen der App gespeichert. Die App hält Widget-Daten im Speicher. Beim Abruf von `/data` aktualisiert sie nur fällige, belegte Quellen. Während des ersten Ladens fragt das iPad alle zwei Sekunden ab, danach alle zehn Sekunden. Bei Verbindungsverlust bleiben die letzten Werte mit Hinweis stehen. Pro Bilder-Cache werden maximal sechs verkleinerte Motive gehalten.

## Quellcode und Build

Das Swift-Paket lässt sich über `Package.swift` in Xcode öffnen. Swift 6.2 oder neuer und macOS 14 oder neuer sind vorgesehen. Getestet wurde auf Apple Silicon mit Swift 6.4.2. Swift Package Manager löst Hummingbird und HTTPTypes über `Package.resolved` auf. Für den ersten Build ist Netzwerkzugriff nötig.

```sh
git clone https://github.com/Tintenklecks/HomePad.git
cd HomePad
swift test -c release -j 5
bash mac/build.sh
open dist/HomePad.app
```

Der Build erstellt ein lokal signiertes App-Bundle für die aktuelle Architektur inklusive beider Beispiel-Plugins. Für eine Aktualisierung zuerst die laufende App beenden und dann das Bundle in Programme ersetzen. Eine zweite gleichzeitig laufende Kopie kann die Ports nicht erneut belegen. Die App ist nicht für die öffentliche Verteilung notarisiert.

- `Sources/HomePad/App` enthält SwiftUI, Netzfreigabe und Login-Option.
- `Sources/HomePad/Server.swift` enthält den HTTP-Server und die Zugriffskontrollen.
- `Sources/HomePad/Core` enthält Einstellungen, Cache und Plugin-Protokoll.
- `Sources/HomePad/Providers` enthält die integrierten Datenquellen.
- `Sources/HomePad/Web` enthält die beiden Browseroberflächen.
- `Examples` enthält die eigenständig kompilierbaren Swift-Plugins.

## Sieben-Tage-Wetter

Unter **Heute** oben rechts das Wetter antippen. Jeder Tag öffnet seine Stunden mit Temperatur, Wetterlage, Niederschlagswahrscheinlichkeit und Wind. Sonnenzeiten, UV-Maximum und Windmaximum beziehen sich auf den gewählten Tag. Die Regenangabe meint Niederschlag einschliesslich Schnee. Quelle ist Open-Meteo in der Zeitzone des Orts.
