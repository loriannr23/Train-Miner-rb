# Train Miner · Spielrichtung und Bildreferenzen

Dieser Brief hält die aktuelle Richtung für den eigenen Roblox-Prototyp fest. Der [Spielplan](../../GAME_PLAN.md) enthält den breiteren Umfang und die bisherigen Entscheidungen.

## Spielgefühl und erster spielbarer Abschnitt

Der Zug fährt automatisch durch eine dichte Miniaturwelt aus quadratischen Tiles. Aus der schrägen Diorama-Kamera sind Lok, Waggons, Kurven und Ressourcen auf einen Blick erkennbar. Das Spiel bleibt im Querformat. Das Diorama soll sich drehen und zoomen lassen. Third Person und First Person bleiben fürs Erkunden vorgesehen.

1. **Fahren und abbauen.** Lok → Werkzeugwagen → offene Frachtwagen. Lok und Wagen folgen der Gleismittellinie einzeln. Der montierte Rotor und der `HarvestPoint` des Sägewagens geben den Ort des Abbaus vor. Der Server berechnet Treffer in festen Intervallen. Baum, Stein und Kristall zeigen sichtbare HP-Stadien.
2. **Sammeln und verkaufen.** Beim vollständigen Abbau fällt Beute an. Im aktuellen Prototyp nimmt der Zug sie bei der nächsten Vorbeifahrt mit. Ziel ist sichtbare Fracht, die in den offenen Wagen fliegt und sich dort stapelt. Wenn die Lok das Depot erreicht, wird die Fracht entladen und verkauft. Förderband, Trichter und Münzfeedback machen den Vorgang lesbar.
3. **Aufrüsten und erweitern.** Die Münzen finanzieren Tempo, Kapazität und neue Waggons. Zwei Waggons mit gleichem Typ und Level sollen einen stärkeren Wagen ergeben. Sichtbare Tier-Änderungen gehören dazu. Das bestehende Sägen-Inventar bleibt bis zur Waggon-Umsetzung nutzbar. Danach soll sich die Strecke mit dem Abbaufortschritt in weitere Biome ausdehnen. Sägewerk, Stadtbau und thematische Boni bleiben Teil des längerfristigen Fortschritts.

Für die erste Strecke reichen ein Sägewagen, ein offener Frachtwagen, ein Depot und ein dichter Waldabschnitt. Weitere Werkzeuge, Schnee- und Erzbiome, Goldfelsen, Boosts und Prestige sind spätere Ideen. Für Modelle gilt ein gemeinsamer Massstab sowie benannte Pivots für Kupplungen, Räder, Rotor und Fracht. Zusätzliche Varianten können als Reserve dienen.

## Animation und Technik

- **Treffer und Abbau:** kurzer Lichtimpuls, Wackeln und materialabhängige Späne oder Funken. Ein gut sichtbarer Wechsel der Schadensstufe trägt die Rückmeldung. Schwebende Zahlen und Kamerawackeln sparsam einsetzen.
- **Bewegung und Verkauf:** Räder und Rotor drehen sichtbar. Der Client spielt Verladebögen, Partikel und Depotfeedback ab. Der Server entscheidet über Treffer, Bestände, Verkauf, Merge und Freischaltungen. Streckenerweiterungen und Merge bekommen später eigene kurze Animationen.
- **HUD:** Ladung, Münzen, Fortschritt und Aktionen müssen bei querformatiger Ansicht gut lesbar sein. Cedric führt Icon-Export und Nine-Slice-Skins. Die Gameplay-Anbindung bleibt in PR #9. Vor dem Merge vergleichen wir die Studio-Ansicht bei 1920 × 1080 mit dem freigegebenen Figma-Frame.

## Bildreferenzen

Die Screenshots zeigen ein anderes Spiel und dienen nur als Designreferenz. Eigene Modelle, Materialien, Icons, Layouts und Strecken werden separat erstellt. Diese Screenshots gehören nicht zu den Roblox-Spielassets.

| Bild | Beobachtung für unser Spiel |
| --- | --- |
| [01 · Zug und Wagen](01-train-and-wagons.png) | Einzelne Wagen, gut sichtbare Kurve und eine klare Form für jede Stufe. |
| [02 · Wald und Depot](02-forest-and-depot.png) | Dicht gesetzte Ressourcen rahmen einen freien Bereich ein. Zug und Depot bleiben gut sichtbar. |
| [03 · Schnee und Kurven](03-snow-and-curves.png) | Biomwechsel durch Boden, Pflanzenform und Farbe. Der Gleisverlauf bleibt klar. |
| [04 · Entladen](04-cargo-unloading.png) | Sichtbare Frachtbewegung erklärt, wie Einnahmen entstehen. |

## Gemeldeter Teststand

Cedrics Studio-Test auf `47ee5c7` nutzte temporäre Meshes aus den FBX-Geometrien. Zwölf Gleismodule schlossen mit weniger als 0,001 Stud Nahtabweichung. Lok und beide Wagen fuhren, Räder und Säge drehten, die Sägenstufe veränderte Grösse und Farbe, und die Testladung ergab 32 Münzen. HUD-Klicks und die Ladungsanzeige mit und ohne Limit bestanden. Regulärer FBX-Import und visueller HUD-Vergleich stehen noch aus.

Die [modularen Wagen in PR #10](https://github.com/loriannr23/Train-Miner-rb/pull/10) wurden in Blender reimportiert. Für den nächsten Gameplay-Schritt werden Rotor und Erntepunkt an den Sägewagen gebunden. Die Lok bleibt der Bezugspunkt für den Verkauf. Die Wagen-, Gleis- und HUD-PRs können danach anhand ihrer jeweiligen Studio-Prüfungen weitergeführt werden.
