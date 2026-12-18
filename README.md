# Monster-Schmiede

![Vorschau](docs/vorschau.png)

Ein düsterer Kreaturen-Baukasten in Godot 4.7. Du setzt Abscheulichkeiten aus Körper, Kopf, Armen, Fortbewegung, Mutationen und einem Fluch zusammen. Werte und Synergien rechnen sich automatisch.

## Starten
1. Godot 4.7 öffnen, „Importieren“, diesen Ordner wählen (`project.godot`).
2. F5 drückt „Play“.

Im Programm: **R** würfelt, **F5** lädt `data/teile.json` neu, **D** zeigt die Daten der gewählten Teile.

Als Windows-Programm (.exe): in Godot „Projekt → Exportieren → Windows Desktop“. Beim ersten Mal fragt Godot nach den Export-Vorlagen, die lädt es selbst herunter.

## Wo steht was
- `data/teile.json`: **der Inhalt.** Alle Teile, Zahlen, Tags, Synergien, Klassen. Hier darfst du frei ändern.
- `scripts/daten.gd`: **die Regeln.** Liest die JSON, prüft sie und rechnet Werte, Synergien und den Namen aus.
- `scripts/monster.gd`: **die Bühne.** Eine 3D-Gruft mit Beschwörungskreis, Fackellicht und Nebel. Baut jede „form“ als 3D-Modell und animiert sie.
- `scripts/dunkel.gdshader`: **der Filter.** Vignette, Körnung, wenige Farbstufen.
- `scripts/main.gd`: **die Oberfläche.** Knöpfe, Balken, Texte. Zeigt nur an, was `daten.gd` ausrechnet.
- `tools/test_daten.gd`: prüft Daten und Regeln ohne Fenster.

## Ein Teil hinzufügen
Kopiere einen Eintrag in `data/teile.json`, gib ihm eine neue `id` und einen neuen `name`, ändere Zahlen und Tags. Die `form` muss eine sein, die die Bühne schon bauen kann (steht oben in `scripts/monster.gd` unter `FORMEN`). Speichern, im Programm F5 drücken. Ist etwas falsch, steht oben links in Rot, was.

## Etappen
1. Fleischbaukasten: Teile, Werte, Synergien als Daten ✔
2. Der Chronist: KI schreibt Bestiarium-Einträge
3. Der lügende Chronist: Prüfer gegen erfundene Fähigkeiten
4. Porträts per Bild-KI
5. Der Beschwörer: Agent baut Kreaturen aus einem Satz
6. Arena
7. Blender (Bonus)
