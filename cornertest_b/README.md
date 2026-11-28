# Kreuzung — aktueller Modelltest

Arbeitsbranch für diesen Stand: **`mika`**, auf Basis von GitHub-Commit `e386a41`.
Die neun Ansichten der übernommenen Kamera sind als [Review-Bild](preview/camera_sequence.png)
enthalten. Vollständige Aufnahmen, Protokolle und lokale Backups bleiben in `captures/`
und werden nicht versioniert.

**Kameraübernahme in die GitHub-Szene (28.11.2026):** `cornertest/scene.gd` verwendet jetzt
`camera_transfer/camera.gd`. Dieser Adapter übernimmt Nachführdämpfung, Q/E/Rechtsdrag,
Mausrad, Tab-Übersicht und R-Rückkehr aus unserem gesicherten Junction-Controller. Die
neutralen Kamerapositionen passen zum unveränderten GitHub-Treppenweg; Startlinse und
Startbild bleiben erhalten. Der Pivot folgt der tatsächlichen Spielerposition.
Nur die Kamera erhält unsichtbare Hindernisabfragen aus bestehenden Gebäudemeshes auf
einem eigenen Kollisionsbit. Gebäude, Wege, Figuren und deren Kollisionen sind unverändert.
Die Übernahme ersetzt in `cornertest` den vorherigen F3-Flugmodus durch die Bedienung
unseres gespeicherten Modells. Unser eigenes `junction/`-Modell bleibt erhalten.
Nachweise in `captures/camera_transfer/`: Startvergleich **0 abweichende Pixel**,
**0 Lochpixel an 121 Kamerapositionen**, **33/33 Bedienprüfungen** einschließlich
Rückwärtslaufen, Metern-Fortschritt, Zoom im Automatikmodus und Rückkehr aus der Übersicht.
`camera_sequence.png` zeigt neun Ansichten entlang des unveränderten GitHub-Wegs.

Der aktive Eintrag `cornertest_b` lädt jetzt `junction/scene.gd`. Der ursprüngliche
Corner-Walk-Versuch darunter ist archiviert. Seine Messwerte und seine Bedienung gelten
**nicht** für das neue Kreuzungsmodell.

Gesicherter Stand vom **28.11.2026**: vollständiger Datei-Checkpoint einschließlich
Bildnachweisen unter `captures/checkpoints/20261128-193455/` (`state.json`, Manifest,
verifiziertes `workspace.tar.gz` und Patch). Danach wurden `main` und der Arbeitsbranch
`spike-corner-walk-b` auf GitHub-Stand **e386a41** vorgezogen. Unsere lokalen Änderungen
wurden dabei zunächst uncommittet erhalten und später für Branch `mika` übernommen.
Der dort neu hinzugekommene Test `cornertest` ist separat
über **Taste 6** erreichbar; unser Modell heißt weiterhin `cornertest_b`.
Prüfung nach dem Update: unser Startbild unverändert, neuer GitHub-Test im regulären
Szenenstart über 90 Frames ohne Scriptfehler. Nachweise in `captures/junction/post_update/`.
Das alte SubViewport-Aufnahmewerkzeug unterstützt dessen `current_scene`-Abfrage nicht;
dafür steht der minimierte reguläre Starttest `tools/startup_check.gd` bereit.

Start: `python3 cornertest_b/run.py` oder **Art Deco Spiel.app** auf dem Schreibtisch.
Der Desktop-Starter öffnet den aktuellen lokalen Stand; ein laufendes Spiel lädt Änderungen
erst beim nächsten Start. WASD/Pfeile gehen, Umschalt läuft, Q/E oder rechte Maustaste ziehen
drehen die Kamera, Mausrad ändert den Abstand, Tab wechselt zur Übersicht, R stellt die
automatische Kameraführung wieder her. Esc beendet das Spiel.

Das Modell umfasst neun vollständige Häuserkörper, eine T-förmige Einmündung und eine
90 m breite Querschlucht entlang des ursprünglichen schrägen Bahnviadukts. Die ankommende
Fassadenlücke ist 38,2 m breit. 90 m und die zuvor unsichtbaren Gebäudeseiten sind neue
Entwurfsmaße, keine aus dem einzelnen Konzeptbild eindeutig ableitbaren Maße.

Nach dem ersten Review werden Treppe, Galerie, Nahfassaden, Hauptsteg, Laden, Fußbrücke
und Bahnviadukt direkt aus den unveränderten Originalregionen geladen. Neue Körper werden
dahinter ergänzt; eine Aussparung hält die originale Landung und Tür frei. Die zunächst
ersetzte kleine Treppe und der dafür entworfene Lichtakzent sind nicht mehr aktiv.
Auch die neue Himmelshülle benutzt die Farbrampe des Originalhimmels. Die Originalfigur
und zwei vorhandene NPC-Looks werden mit dem bestehenden Rig und Controller verwendet.

Die Bahn wird ohne Verschiebung oder Skalierung übernommen. Das Original besitzt ein
Gleisbett und die Schienenoberkante als Zugdatum, aber keine separat modellierten
Laufschienen. Das ergänzte Schienenpaar liegt auf dieser Achse; seine Spurweite von
1,435 m ist eine ausdrücklich neue Modellannahme. Der Zug steht im Modelltest in seiner
Original-Referenzposition.

Die Geländer folgen den tatsächlich begehbaren Kanten: beide Brückenseiten sind gesichert,
die Übergänge in die seitlichen Wege bleiben offen, und Galerieabschlüsse liegen an den
realen Bodenkanten. Sichtbare Sperren und Collider verwenden dieselben Anschlussmaße.
Die ursprünglichen City-Quelldateien bleiben unverändert; der neue Test korrigiert ihre
Geländeranschlüsse nur beim lokalen Aufbau. Die Regel gilt durch den ergänzten Abschnitt
in `AGENTS.md` künftig projektweit. Die übrigen bestehenden Szenen wurden auf vergleichbare
begehbare Absturzkanten geprüft; daraus ergaben sich keine weiteren notwendigen Änderungen.

Der Test zeigt auch die Grenzen der Vorlage: Die originale Fassadenkulisse ist für einen
einzigen Blick gebaut. Hinter ihrem Kragarm bleibt ein sehr niedriger Durchlass; die grobe
statische Abschätzung ergibt etwa 6 cm über der Figurenmitte und deutlich weniger am Hutrand.
Das ist ein Provisorium, keine fertige Durchgangsgeometrie. Die Kamera muss die Ecke früh
umfahren, damit die Originalwand die Figur nicht vollständig verdeckt. Frei gewählte
Kamerawinkel können weiterhin ungünstige Verdeckungen und die ursprüngliche erzwungene
Perspektive zeigen. Die Startansicht des neuen Kreuzungsmodells liegt näher an der Kreuzung
als die unveränderte City-Kamera; sie ist kein pixelidentischer City-Start mehr.
Die Viaduktpfeiler erhalten zusätzlich unsichtbare Kamerakollisionen aus ihren exakten
Originaldreiecken. Für die ursprüngliche feste Kamera waren solche Hindernisse unnötig;
die bewegliche Kamera würde sonst in einen Pfeiler geraten.

Aktuelle Prüfwerkzeuge: `junction/tools/capture.py` für einzelne Ansichten und
`--sweep=121` für die Kamerastrecke; anschließend `tools/verify.py --existing --out …`.
Abschlussprüfung des aktuellen Modells: **0 Lochpixel an 121 Kamerapositionen**, jeweils
mit Magenta/Grün geprüft; **9/9 Farb- und Helligkeitsprüfungen bestanden**. Dies sind
Stichproben der geführten Kamerastrecke, kein Nachweis für jeden freien Kamerawinkel.
Der echte Eingabelauf mit dem bestehenden Spielercontroller erreicht alle neun Wegpunkte
in 30,32 s: 61/61 protokollierte Bodenkontakte, kein Fall/Respawn, keine Teleports,
eine einzige Welt- und Szeneninstanz, Zielabweichung 0,081 m. Die zwei zusätzlichen
Aufnahmen direkt am niedrigen Durchlass zeigen die Figur auch während des Laufens.

Nachweise unter `captures/junction/`:

- `bildfolge.png`: neun Ansichten; Originalbilder in `sweep/frame_01.png` bis `frame_09.png`.
- `vorlage_und_modell.png`: unveränderte City neben der neuen Gehansicht, ausdrücklich mit
  den unterschiedlichen Kamerapositionen beschriftet.
- `overview_final.png`: Gesamtaufbau mit breiter Querschlucht und neun Häuserkörpern.
- `sweep/gap_report.json`, `style_report.json`: Lücken-, Farb- und Werteprüfung.
- `walk_final.walk.json`, `walk_final_annex_entry.png`, `walk_final_annex_exit.png`:
  physischer Lauf und Sichtkontrolle am provisorischen Durchlass.

Originalregionen und `scripts/scenes/city.gd` unverändert.

```sh
python3 cornertest_b/junction/tools/capture.py cornertest_b/captures/junction/entry_final.png --extra=--junction-view=entry
python3 cornertest_b/junction/tools/capture.py cornertest_b/captures/junction/overview_final.png --extra=--junction-view=overview
python3 cornertest_b/junction/tools/capture.py cornertest_b/captures/junction/sweep --sweep=121 --timeout=600
python3 cornertest_b/tools/verify.py --existing --out cornertest_b/captures/junction/sweep
python3 cornertest_b/junction/tools/capture.py cornertest_b/captures/junction/walk_final.png --walk-check --timeout=100
python3 cornertest_b/junction/tools/review_sheet.py
```

Die beiden Python-Auswertungen benötigen Pillow und NumPy. Die macOS-Aufnahme rendert
in einem eigenen SubViewport mit minimiertem, nicht fokussierendem Testfenster.

# Archiv: erster Corner-Walk-Versuch

Der folgende Bericht dokumentiert ausschließlich den vorherigen, verworfenen Versuch
in `cornertest_b/scene.gd`. Seine alte Startanleitung ist historisch.

Ein zusammenhängender Weg von der unveränderten City-Komposition um die hintere Ecke des
rechten Gebäudes. Kein Portal, kein Szenenwechsel, kein Nachladen, keine Überblendung.
Alle Flächen werden einmal beim Start gebaut. Die Kamera folgt der Position des vorhandenen
Detektivs; sie dreht insgesamt 90 Grad, ohne Zoom oder Pitch. Ausgangslinse und Bildausschnitt
bleiben die der City. Dies ist ein begrenzter Versuch mit einer geführten Kamera, kein fertiges
Open-World-System.

## Ausprobieren

Vom Repository-Verzeichnis auf dem Mac:

```sh
python3 cornertest_b/run.py
```

WASD/Pfeile bewegen die vorhandene Figur, Shift läuft schneller. **Leertaste** startet/pausiert
den geführten Testlauf, Esc beendet ihn. Der geführte Lauf dauert etwa 87 Sekunden. Er benutzt
dieselben Eingaben, Beschleunigung, Animation und Kollisionen wie manuelles Laufen. Nach dem
Ende lässt sich manuell zurücklaufen; die Kamera folgt wieder zurück. Maus-Parallaxe und Zoom
sind in diesem Spike ausgeschaltet, damit sein Prüfbereich eindeutig bleibt.

Direkt mit Führung starten: `python3 cornertest_b/run.py --corner-demo`.
`GODOT` kann auf einen anderen Godot-4.7.2-Pfad gesetzt werden. Der Starter findet auch die
bereits vorhandene lokale Installation aus dem ursprünglichen Clone-Chat.

## Was hält

- Der Start entspricht der unveränderten Szene `city` pixelgenau bei 1672×941. Dieselben
  Region-Dateien, Darsteller, Shader, Farben und dieselbe Kamera werden wiederverwendet.
- Bewegung und 90-Grad-Drehung funktionieren in derselben Welt. Die Kamera hängt am
  Wegfortschritt, nicht an einem Film-Timer; sie kann stehen bleiben und zurückfahren.
- Auf der neu gebauten Rückseite funktionieren große flache Fassaden, gestaffelte Türme,
  türkiser Dunst und wenige gemalte warme Akzente weiterhin. Neue Flächen haben `fog=0`
  und `light=0`: ihre Farben sind Endfarben. Es gibt dort keine neuen Engine-Lampen.

## Was bricht

- Die alte Bildkomposition hält nicht unter beliebig großen Bewegungen: Brücke, Treppe und
  Pfeiler werden zeitweise viel dominanter; der dunkle Bildrahmen und das Café wandern hinaus.
- Die Originalstadt besitzt einseitige, auf den Startblick zugeschnittene Fassaden. Ohne
  Ergänzungen werden unter dem Kragarm große Durchblicke in den Himmel sichtbar. Die
  ursprünglichen Himmels- und Dunstflächen decken eine 90-Grad-Drehung ebenfalls nicht ab.
- Erzwungene Perspektive wird erkennbar: flache Kulissen, harte Rückkanten, stellenweise
  sichtbare Oberseiten und bewusst übergroße ursprüngliche NPCs. Der Detektiv wird am engen
  Treppenfuß teilweise vom vorhandenen Geländer verdeckt.
- Die alten Farben wurden gegen den Nebel am ursprünglichen Kamerapunkt korrigiert.
  Beim Näherkommen verschieben sich deshalb deren Helligkeiten. Die neue Rückseite verwendet
  feste Endfarben, behebt aber nicht die gesamte ursprüngliche Stadt.

Damit ist ein zusammenhängender, sorgfältig gestalteter Kamerakorridor möglich. Eine frei
rotierende Stadtkamera bei unverändertem Malstil ist mit diesem Test nicht nachgewiesen.

## Neu gebaut oder lokal geflickt

- `scene.gd`, `regions/city.gd`, `actors/city.gd`: City-Konfiguration, Regionen und Darsteller
  werden direkt wiederverwendet. Keine Kopie oder Änderung ihrer Quelldateien.
- `path.gd`, `camera_rail.gd`: ungefähr 112 Meter Weg mit engem Knick am Treppenfuß und einer
  mitfahrenden Kamera nach dem Muster von `casino/camera_rail.gd` / `CAMERA_RIG`.
  An der Querbrücke sinkt die Kamera weich von 5,2 auf 2,4 Meter und steigt wieder zurück.
  Ohne diese Anpassung nahm die helle Brückenoberseite 5,3 % des Bildes ein und überschritt
  die Stilgrenze von 4 %. Die tiefere Ansicht reduziert diesen Anteil auf 2,6 %; sie macht
  zugleich die zeitweise Verdeckung der Figur am Treppenfuß deutlicher.
- `regions/route.gd`: begehbarer L-förmiger Anschluss, niedrige Geländer und Kollisionen.
  Nur die in dieser Instanz aufgebaute unsichtbare Endsperre bei d=90 wurde entfernt.
  Die Geländerhöhe wurde so angepasst, dass sie am Start kein einziges Pixel verändert.
- `regions/extension.gd`: Rückfassade, sechs Tiefenbänder mit Türmen, gemaltes Türlicht,
  Dunstschichten und eine geschlossene ferne Himmelskulisse. Zusätzliche Seitenflächen
  entlang der ursprünglichen Kamerastrahlen schließen die Fassadenöffnungen; sie sind
  vom Startblick aus unsichtbar. Keine Flächen werden während der Fahrt ein-/ausgeblendet.
- `tools/`: lokale macOS-Aufnahme und Prüfroutinen. Die Windows-Werkzeuge bleiben unverändert.

## Nachweise

Abschlussprüfung: **0 abweichende Startpixel**, **0 Lochpixel an 121 Kamerapositionen**,
**9/9 Farb- und Werteprüfungen bestanden**, vollständiger physischer Lauf ohne Szenenwechsel.

Die lokalen Bilder und Protokolle stehen in `captures/` (bewusst nicht für Git vorgemerkt):

- `bildfolge.png`: neun Ansichten von Start bis hinter die Ecke. Die unbeschrifteten
  Originalaufnahmen liegen als `sweep/frame_01.png` bis `frame_09.png` vor.
- `startvergleich.png`, `start_comparison.json`: unveränderte City neben dem Spike-Start.
- `sweep/gap_report.json`: 121 Positionen in einem einzigen Szenenlauf, jeweils Magenta
  und Grün über `--gap-color`; Differenzschwelle wie `tools/holes.py`. Die Untersuchung
  prüft sichtbaren Hintergrund, nicht die künstlerische Qualität einer Wand oder Kulisse.
- `style_report.json`, `sweep/frame_*.style.txt`: Palette/Werte gegen die City-Vorgaben.
- `live_walk.png`, `live_walk.log`, `live_walk.walk_report.json`: separater echter
  Durchlauf mit dem Spielercontroller; 43/43 protokollierte Bodenkontakte, 100
  Kamerastichproben, eine Weltinitialisierung, Zielabweichung beim Abschluss 0,134 m.
  Dieser Lauf erfolgte vor der letzten rein visuellen Fassadenkorrektur; Weg und Kollisionen
  wurden danach nicht geändert.

Reproduktion mit einer Python-Umgebung mit Pillow und NumPy:

```sh
python3 cornertest_b/tools/capture.py cornertest_b/captures/city_reference.png --scene city
python3 cornertest_b/tools/verify.py --out cornertest_b/captures/sweep
python3 cornertest_b/tools/review_sheet.py
python3 cornertest_b/tools/capture.py cornertest_b/captures/live_walk.png --scene cornertest_b --extra=--corner-demo --extra=--rail-log=60 --frames=6000
python3 cornertest_b/tools/check_walk.py cornertest_b/captures/live_walk.log
```

Basis: `main` bei `2fd5a6f9bda6a78c230d140b0ab2dac65db7f898`.
Branch: `spike-corner-walk-b`. Außerhalb dieses Ordners gibt es genau eine neue Registry-Zeile
in `scripts/main.gd`. `regions/` und `scripts/scenes/city.gd` sind unverändert.
Nichts committet oder gepusht.
