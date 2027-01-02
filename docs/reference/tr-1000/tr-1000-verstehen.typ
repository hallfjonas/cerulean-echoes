// Roland TR-1000 verstehen
// Quelltext für Typst. Bauen mit:  typst compile tr-1000-verstehen.typ
// Bilder liegen im Unterordner img/.

// ---------- Farben ----------
#let gruen = rgb("#1d9e75")
#let dunkelgruen = rgb("#085041")
#let hellgruen = rgb("#9fe1cb")
#let blassgruen = rgb("#a5d8c8")
#let leer = rgb("#e8e8e8")
#let orange = rgb("#d85a30")
#let grau = rgb("#5a5a5a")
#let linie = rgb("#c8c8c8")
#let tipp-grund = rgb("#e1f5ee")
#let warn-grund = rgb("#faece7")

// ---------- Dokument ----------
#set document(title: "Roland TR-1000 verstehen", author: "Claude")
#set page(paper: "a4", margin: (x: 2cm, top: 2.2cm, bottom: 2.4cm), numbering: "1")
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "de")
#set par(justify: true, leading: 0.62em, spacing: 1.05em)
#set heading(numbering: "1.1.")
#show heading.where(level: 1): it => {
  v(1.4em)
  text(17pt, weight: "bold", it)
  v(0.4em)
}
#show heading.where(level: 2): it => {
  v(0.6em)
  text(12.5pt, weight: "bold", it)
  v(0.1em)
}
#set list(marker: [•], indent: 0pt, body-indent: 5pt, spacing: 0.55em)
#set enum(indent: 0pt, body-indent: 6pt, spacing: 0.75em)
#set table(stroke: 0.6pt + linie, inset: (x: 6pt, y: 5pt))
#show table.cell: set par(justify: false)
#show link: set text(fill: dunkelgruen)

// ---------- Bausteine ----------

// Taste, so wie sie auf dem Gerät steht
#let k(name) = box(
  fill: rgb("#f5f5f5"),
  stroke: 0.6pt + rgb("#333333"),
  radius: 2pt,
  inset: (x: 3.5pt, y: 1.5pt),
  outset: (y: 1pt),
  text(7.6pt, weight: "bold", upper(name)),
)

// Hinweis-Kasten, grün
#let tipp(body) = block(
  width: 100%, fill: tipp-grund, radius: 3pt, inset: (x: 10pt, y: 8pt),
  stroke: (left: 2.5pt + gruen), body,
)

// Warn-Kasten, rot
#let warnung(body) = block(
  width: 100%, fill: warn-grund, radius: 3pt, inset: (x: 10pt, y: 8pt),
  stroke: (left: 2.5pt + orange), body,
)

// Begriffs-Karte
#let karte(titel, body) = block(
  width: 100%, stroke: 0.6pt + rgb("#bebebe"), radius: 4pt, inset: 8pt,
  [*#titel* \ #body],
)

// Kette von Begriffen mit Pfeilen
#let kette(..teile) = align(center, {
  for (i, t) in teile.pos().enumerate() {
    if i > 0 { h(4pt); sym.arrow.r; h(4pt) }
    box(fill: rgb("#ebebeb"), radius: 3pt, inset: (x: 8pt, y: 4pt), text(9pt, t))
  }
})

// Schritt-Raster
// Zeichen pro Schritt:  x = spielt   . = leer   d = Akzent   l = leise
//                       p = spielt nur manchmal   f = Fill   - = Spur zu Ende
#let zelle(c) = {
  let h = 0.42cm
  if c == "-" {
    box(width: 100%, height: h, radius: 1.5pt,
      stroke: (paint: rgb("#9a9a9a"), thickness: 0.5pt, dash: "dashed"))
  } else {
    let farben = ("x": gruen, ".": leer, "d": dunkelgruen, "l": hellgruen, "p": blassgruen, "f": orange)
    box(width: 100%, height: h, radius: 1.5pt, fill: farben.at(c))
  }
}
#let schritte(kopf: true, notiz: none, ..zeilen) = block(breakable: false, {
  let kopfzeile = if kopf {
    ([],) + range(1, 17).map(i => align(center, text(6pt, fill: grau)[#i]))
  } else { () }
  grid(
    columns: (2.8cm,) + (1fr,) * 16,
    column-gutter: 2.4pt,
    row-gutter: 0.36cm,
    ..kopfzeile,
    ..zeilen.pos().map(z =>
      (align(horizon, text(8pt, z.at(0))),) + z.at(1).clusters().map(zelle)
    ).flatten(),
  )
  if notiz != none { v(4pt); text(7.5pt, fill: grau, notiz) }
})

// ================= Titelseite =================

#v(2.2cm)
#align(center, text(21pt, weight: "bold")[Roland TR-1000 verstehen])
#v(0.5cm)
#align(center, block(width: 85%, text(12pt)[Wie die Drum Machine funktioniert, wie man sie spielt und was davon für unser Instrument wichtig ist]))
#v(0.6cm)
#image("img/bedienfeld-zonen.jpg", width: 100%)
#v(0.3cm)
#align(center, text(8pt, fill: grau)[Ein Tutorial für jemanden, der das Gerät nicht besitzt. Grundlage sind das Referenzhandbuch von Roland, Testberichte und Spieltipps für die Vorgänger TR-8 und TR-8S. Tastennamen stehen so da, wie sie auf dem Gerät gedruckt sind.])

#pagebreak()

// ================= Inhalt =================

#show outline.entry.where(level: 1): set text(weight: "regular")
#outline(title: text(14pt)[Inhalt], indent: 1em)

= Was der TR-1000 ist

Der TR-1000 ist Rolands große Drum Machine von 2025. Er verbindet echte analoge Schaltungen nach dem Vorbild der TR-808 und TR-909 mit digitalen Klangerzeugern und einem Sampler. Laut einem Testbericht hat er 16 analoge Stimmen, dazu Modelle, FM-Klänge, Samples und eine analoge Effektsektion. Er kostet etwa 2.700 Euro und wiegt rund 5,5 Kilogramm.

Für uns ist er wegen seiner *Bedienlogik* interessant: Jedes Instrument hat eine eigene Spalte mit Reglern und Fader, wie ein Mischpult. Darunter liegen 16 Schritt-Tasten, mit denen man Beats eintippt. Fast alles ist direkt erreichbar, ohne Menü.

== Die zehn Spuren

Der TR-1000 hat zehn Spuren, jede mit eigenem Fader und eigener Auswahl-Taste:

#table(
  columns: (auto, 1fr, auto, 1fr),
  [*Taste*], [*Instrument*], [*Taste*], [*Instrument*],
  k[BD], [Bass Drum, also Kick], k[HC], [Hand Clap],
  k[SD], [Snare Drum], k[CH], [Geschlossene Hi-Hat],
  k[LT], [Tiefe Tom], k[OH], [Offene Hi-Hat],
  k[HT], [Hohe Tom], k[CC], [Crash-Becken],
  k[RS], [Rim Shot], k[RC], [Ride-Becken],
)

Die ersten vier Spuren haben zwei Ebenen, *Layer A* und *Layer B*. Auf einer Spur können so zwei Klänge übereinander liegen, etwa eine 808- und eine 909-Kick. Sie teilen sich aber Fader und Stummschaltung.

== Die Klangerzeuger

Die Namen auf den Spur-Tasten sind nur Vorschläge. Jede Spur kann aus jeder Quelle spielen, ein analoger Klang allerdings nur einmal pro Kit. Insgesamt gibt es fünf Arten von Klangerzeugern:

#table(
  columns: (auto, auto, 1fr),
  [*Art*], [*Anzahl*], [*Was dazugehört*],
  [*Analog*], [16], [Neu gebaute analoge Schaltungen. Von der 808: Bass Drum, Snare, tiefe und hohe Tom, Rim Shot, Hand Clap, offene und geschlossene Hi-Hat, Becken und Kuhglocke. Von der 909: Bass Drum, Snare, tiefe und hohe Tom, Rim Shot und Hand Clap.],
  [*ACB*, digital modelliert], [75], [Rolands Nachbildung analoger Schaltungen. Die TR-606, TR-707, TR-727 und CR-78 vollständig, dazu die Hi-Hats, Crash und Ride der 909. Außerdem 21 verfremdete Modelle im Stil von Circuit Bending, nur für 808 und 909, und virtuell analoge Oszillatoren mit den üblichen Wellenformen.],
  [*FM*], [7], [Digitale Frequenzmodulation, für Drums und für tonale Klänge.],
  [*PCM*], [340], [Kurze, fest eingebaute Samples, vor allem Bass, Synth und Effekte.],
  [*Samples*], [2121], [Mitgelieferte Samples. Dazu 46 GB freier Speicher für eigene Aufnahmen und Importe.],
)

Analog sind also nur die klassischen 808- und 909-Instrumente. Die Hi-Hats und Becken der 909 fehlen dort, weil sie schon im Original von 1983 Samples waren. Auch die 707 und 727 waren im Original gesampelt. Bass- und Synthklänge kommen aus virtuell analoger Synthese, FM oder Samples.

= Das Bedienfeld

Das Titelbild teilt das Bedienfeld in Zonen. Von links nach rechts:

#table(
  columns: (auto, 1fr),
  [*A*], [*Modus-Tasten:* #k[SONG] für Songs, #k[PTN SELECT] zum Wählen eines Patterns, #k[TR-REC] zum Eintippen von Schritten, #k[INST PLAY] und #k[INST REC] zum Spielen und Aufnehmen in Echtzeit.],
  [*B*], [*Sequenzer-Werkzeuge:* #k[LAST] für die Länge, #k[SUB] für Unterschritte, #k[STEP LOOP] zum Schleifen einzelner Schritte, #k[MOTION ON] und #k[REC] für aufgenommene Reglerbewegungen, #k[VARI CHAIN] für Ketten von Varianten.],
  [*C*], [*Varianten* #k[A] bis #k[H]: acht Versionen desselben Patterns.],
  [*D*], [#k[SHIFT] für Zweitfunktionen, #k[CLEAR] zum Löschen, #k[MUTE] zum Stummschalten.],
  [*E*], [*Effekte für alle:* Akzent, Hall, Delay, Master-Effekt und analoger Filter mit Drive.],
  [*F*], [*Die Instrument-Spalten:* pro Instrument #k[TUNE], #k[DECAY], frei belegbare #k[CTRL]-Regler und ein Fader für die Lautstärke. Das ist das Herz des Live-Spiels.],
  [*G*], [*Spur-Tasten* #k[BD] bis #k[RC]: wählen aus, welches Instrument du gerade bearbeitest.],
  [*H*], [*16 Schritt-Tasten:* Hier tippst du den Beat ein. In anderen Modi spielen sie Instrumente, Wirbel oder gespeicherte Klangzustände.],
  [*I*], [*Display mit sechs Reglern* #k[C1] bis #k[C6]: für alles, was keine eigene Taste hat, zum Beispiel Wahrscheinlichkeit pro Schritt.],
  [*J*], [*Menü und Klangbearbeitung:* Kopieren, Speichern, Tempo, Layer A und B, tiefe Klangeinstellungen.],
  [*K*], [*Morph-Fader und Fill:* #k[MORPH] überblendet zwischen Klangzuständen, #k[FILL IN TRIG] spielt einen Fill.],
  [*L*], [#k[START] und #k[STOP/CONT].],
)

= Die Grundbegriffe

Vier Begriffe musst du kennen, dann ergibt alles andere Sinn.

#grid(columns: (1fr, 1fr), column-gutter: 0.6cm, row-gutter: 0.5cm,
  karte[Pattern][Der gespeicherte Beat für alle zehn Spuren zusammen: welches Instrument auf welchem Schritt spielt, wie laut, mit welcher Wahrscheinlichkeit.],
  karte[Variante A bis H][Jedes Pattern enthält acht Varianten, also abgewandelte Versionen desselben Beats, jeweils bis zu 16 Schritte lang.],
  karte[Fill][Ein besonderer Takt, der einmal spielt, meist vor einem Übergang. Jedes Pattern hat vier eigene Fills.],
  karte[Kit][Die Klänge und ihre Einstellungen, also welche Kick, welche Snare, Hall und Effekte. Ein Pattern verweist auf ein Kit.],
)

Die Ebenen von groß nach klein:

#kette[Song][Pattern][Variante A–H und Fills][Spur][Schritt]

Ein *Song* ist eine Abfolge von Patterns. Live spielt man meist innerhalb eines Patterns und wechselt dort zwischen Varianten und Fills. Das ganze Pattern wechselt man eher zwischen größeren Abschnitten.

#tipp[*Pattern und Kit getrennt denken:* Wechselst du das Pattern, ändert sich der Beat. Wechselst du das Kit, klingt derselbe Beat mit anderen Klängen. Normalerweise lädt ein Pattern sein eigenes Kit mit. Wer live dieselben Klänge behalten will, schaltet diese Kopplung im Menü aus.]

= Den ersten Beat bauen

Die Zahlen beziehen sich auf das Bild unten. Der Sequenzer kann dabei die ganze Zeit laufen, du hörst jede Änderung sofort.

#image("img/erster-beat.jpg", width: 100%)

+ #k[PTN SELECT] drücken, dann eine der Schritt-Tasten: Damit wählst du ein Pattern.
+ #k[TR-REC] drücken: Der Eingabe-Modus ist an.
+ #k[A] drücken: Alles, was du jetzt eintippst, landet in Variante A. Mit #k[START] läuft der Beat.
+ #k[BD] drücken: Die Schritt-Tasten zeigen jetzt nur die Schritte der Kick.
+ Die Schritt-Tasten 1, 5, 9 und 13 antippen: Sie leuchten, und die Kick spielt dort. Nochmal antippen löscht einen Schritt.
+ Einen Schritt *halten* und #k[C1] drehen ändert seine Anschlagstärke, #k[C4] seine Wahrscheinlichkeit.
+ Live: #k[FILL IN TRIG] spielt einmal einen Fill.

Dann wählst du das nächste Instrument mit seiner Spur-Taste und tippst dessen Schritte. So entsteht ein klassischer Beat:

#schritte(
  ([Kick BD], "x...x...x...x..."),
  ([Clap HC], "....x.......x..."),
  ([Hi-Hat CH], "x.x.x.x.x.x.x.x."),
  ([Offen OH], "..x...x...x...x."),
)

#tipp[*Die wichtigste Geste:* Spur wählen, Schritte antippen, und für Feinheiten einen Schritt halten und an einem Regler drehen. Fast alles am TR-1000 folgt diesem Muster.]

= Feinheiten pro Schritt

Ein Beat aus lauter gleichen Schlägen klingt maschinell. Die folgenden Werkzeuge machen ihn lebendig. Fast alle funktionieren mit *Schritt halten und drehen*.

== Anschlagstärke und Akzent

*Anschlagstärke:* Schritt halten, #k[C1] drehen. So spielen Hi-Hats auf den Zwischenschritten leiser als auf den Zählzeiten.

*Akzent:* #k[STEP] in der Akzent-Sektion oben links drücken, dann die Schritte antippen, die betont werden sollen. Der Akzent betont an diesen Stellen *alle* Instrumente gemeinsam. Wie stark, regelt der Akzent-Regler #k[LEVEL]. Das ist das klassische Gefühl der 909.

#schritte(
  notiz: [Dunkel = Akzent, mittel = normal, hell = leise.],
  ([Hi-Hat], "dlxldlxldlxldlxl"),
)

== Unterschritte, Wirbel und Flam

#k[SUB] drücken, dann einen Schritt antippen: Dieser Schritt wird in schnelle Unterschläge geteilt. Die Teilung wählst du mit #k[SUB] gehalten und #k[C6/VALUE]: halbe, Drittel oder Viertel. So entstehen Wirbel und Ratchets, typisch auf Hi-Hats und vor Übergängen. Ein *Flam* sind zwei Schläge sehr dicht hintereinander, wie bei einem Schlagzeuger.

== Wahrscheinlichkeit

Schritt halten, #k[C4] drehen: Der Schritt spielt nur noch mit dieser Wahrscheinlichkeit. Eine Hi-Hat mit 50 Prozent spielt im Schnitt jedes zweite Mal. Über lange Sets wiederholt sich der Beat so nie ganz genau.

#schritte(
  notiz: [Blass = spielt nur manchmal.],
  ([Hi-Hat], "x.x.xpx.x.x.xpxp"),
  ([Perkussion], "...p...p...p.p.."),
)

== Zyklen

Schritt halten, #k[C5] drehen: Der Schritt spielt nur in bestimmten Durchläufen. Bei *1/2* nur jeden ersten von zwei Durchläufen, bei *1/4* nur jeden ersten von vier, bei *1st Only* nur beim allerersten Mal. So entsteht ein Beat, der über vier oder acht Takte atmet, obwohl er nur 16 Schritte lang ist. Beispiel: Ein Crash nur auf jedem vierten Durchlauf markiert die Phrasen.

== Mikro-Timing

Laut Handbuch verschiebt man den Startpunkt eines Schritts, indem man den Schritt hält und den Morph-Fader bewegt. So rückt eine Snare minimal nach hinten und der Groove wird lässiger. Alternativ gibt es Aufnahme ohne Raster über #k[INST REC].

= Länge, Richtung und Shuffle

== Eigene Länge pro Spur: Polymetrie

#k[LAST] drücken, eine Spur-Taste wählen und dann die Schritt-Taste, auf der die Spur enden soll. Mit #k[SHIFT] und einer Schritt-Taste setzt man den Startpunkt. Die Spur läuft dann in ihrer eigenen Länge. Haben Kick, Hi-Hat und Perkussion verschiedene Längen, laufen sie gegeneinander und treffen sich erst nach vielen Takten wieder.

#schritte(
  notiz: [Gestrichelt = die Spur ist zu Ende und beginnt von vorn.],
  ([Kick, 16], "x...x...x...x..."),
  ([Hi-Hat, 12], "x..x..x..x..----"),
  ([Perk., 7], "x..x.x.---------"),
)

== Richtung und Shuffle

Mit #k[SHIFT] und einer Spur-Taste öffnet sich die Spur-Einstellung. #k[C1] wählt die Laufrichtung: vorwärts, rückwärts, hin und her, zufällig und andere. #k[C6] stellt den Shuffle dieser Spur ein, also wie stark die Zwischenschritte nach hinten rutschen. Ein globaler Shuffle im Tempo-Menü wirkt zusätzlich auf alles.

#tipp[Shuffle nur auf den Hi-Hats, die Kick gerade lassen: Das ist ein typischer Trick, damit der Beat swingt, aber trotzdem fest steht.]

= Varianten, Ketten und Fills

== Varianten anlegen

Meist baut man Variante A als Grundbeat und kopiert sie dann: #k[COPY] halten und #k[A] drücken, dann das Ziel wählen, etwa #k[B]. In B ändert man nur wenig, zum Beispiel zusätzliche Hi-Hats oder eine fehlende Kick. So bleiben die Varianten verwandt.

#schritte(
  ([Var A, Hat], "..x...x...x...x."),
  ([Var B, Hat], ".xxx.xxx.xxx.xxx"),
  ([Var C, Kick], "x.......x......."),
)

== Varianten live wechseln

- Eine Varianten-Taste drücken: Am Ende der laufenden Variante wechselt der Beat.
- Mehrere Varianten-Tasten zusammen drücken: Sie spielen nacheinander als Kette, #k[VARI CHAIN] leuchtet. Zum Beispiel A, A, A, B. Das ist auch der Weg zu Beats, die länger als 16 Schritte sind.

== Fills

Ein Fill ist ein eigener Takt, typischerweise mit Wirbeln oder Breaks. Jedes Pattern hat vier.

- *Auswählen:* #k[SHIFT] halten, #k[FILL IN TRIG] drücken, mit #k[C6/VALUE] den Fill wählen.
- *Auslösen:* Während der Wiedergabe #k[FILL IN TRIG] drücken. Der Fill spielt einmal, danach geht es mit der Variante weiter.
- *Automatisch:* Im selben Menü Auto-Fill einschalten und den Abstand wählen: alle 2, 4, 8, 12, 16 oder 32 Takte. Dann bleiben die Hände frei.

#schritte(
  ([Normal], "x...x...x...x..."),
  ([Fill], "x...x...x.x.ffff"),
)

= Live spielen

Bis hierhin ging es ums Vorbereiten. Live macht man vor allem Folgendes.

== Fader und Regler

Die Spalten sind das Instrument. Typische Bewegungen:
- *Fader:* Instrumente ein- und ausblenden, etwa die Kick langsam wegziehen vor einem Break.
- *DECAY:* Kick kurz und trocken oder lang und dröhnend, Hi-Hat knapp oder offen.
- *TUNE:* Toms und Kick stimmen, auch als Effekt während eines Aufbaus.
- *CTRL:* frei belegte Klangparameter, zum Beispiel Attack der Kick oder Verzerrung.
- *Effekte oben:* Hall und Delay auf einzelne Instrumente schicken, der analoge Filter und Drive auf alles.

== Stummschalten

#k[MUTE] drücken, dann die Spur-Tasten der Instrumente, die stumm sein sollen. Nochmal drücken holt sie zurück. #k[MUTE] gehalten und #k[CLEAR] holt alle zurück. Bei der TR-8S konnte man Mute auch nur halten, um kurz etwas herauszunehmen, und beim Loslassen kam es zurück. Das eignet sich für kurze Lücken.

#tipp[Der klassische Aufbau: Kick stumm, Spannung aufbauen mit Hi-Hats, Snare-Wirbel als Fill, dann die Kick genau auf die Eins zurück.]

== Step Loop und Wirbel

*Step Loop:* #k[STEP LOOP] drücken, dann Schritt-Tasten halten. Solange du hältst, wiederholen sich nur diese Schritte. Loslassen, und das Pattern läuft normal weiter. Damit baut man Spannung auf, etwa durch Schleifen der letzten vier Schritte vor einem Übergang.

*Wirbel:* Im Spielmodus #k[INST] hält man #k[X1] für Sechzehntel oder #k[X2] für Zweiunddreißigstel, beide zusammen für Vierundsechzigstel, und drückt dazu die Taste eines Instruments. Es wirbelt, solange man hält.

== Motion: Reglerbewegungen aufnehmen

#k[MOTION REC] drücken, während das Pattern läuft, und an Reglern drehen. Die Bewegungen werden pro Schritt gespeichert und mit #k[MOTION ON] abgespielt. So läuft eine Filterfahrt oder ein Decay-Verlauf automatisch weiter, während du etwas anderes spielst.

== Morph und Snapshots

*Morph:* Ein Fader, der zwischen dem aktuellen Klang und gespeicherten Klangzuständen überblendet. Man legt fest, welche Regler sich wie verändern sollen, etwa mehr Hall, mehr Drive, kürzere Decays. Dann schiebt man den Morph-Fader, und alles bewegt sich gemeinsam. Ein Testbericht hebt Morph und Snapshots als besonders gut für das Live-Spiel hervor.

*Snapshots:* Pro Spur lassen sich mehrere Klangzustände speichern und per Schritt-Taste abrufen. Man springt so zwischen zum Beispiel drei Kick-Klängen hin und her.

== Song-Modus

Für feste Abläufe reiht man im Song-Modus Patterns, Varianten und Fills aneinander, jeweils mit einer Zahl von Wiederholungen. Live-Spieler nutzen ihn eher wenig und wechseln lieber von Hand.

= Wie man ein Live-Set damit spielt

Ein typischer Ablauf für etwa acht Minuten Techno, vorbereitet in einem Pattern mit drei Varianten und zwei Fills:

#table(
  columns: (auto, 1fr),
  [*Takte 1–16*], [Nur Hi-Hats und Perkussion, Kick stumm. Hall auf der Perkussion.],
  [*17–32*], [Kick per Mute zurück, Variante A. Decay der Kick langsam länger.],
  [*33–64*], [Kette A, A, A, B. Auto-Fill alle 8 Takte, Hände frei für Fader und Filter.],
  [*65–72*], [Break: Kick und Clap stumm, Step Loop auf den letzten vier Schritten, Filter zu.],
  [*73*], [Fill, dann alles auf die Eins zurück, Variante C mit mehr Hi-Hats.],
  [*Danach*], [Morph-Fader langsam hoch für mehr Drive und Hall, Wahrscheinlichkeiten lassen den Beat atmen.],
)

Daraus lassen sich die Grundprinzipien ablesen:
- *Vorbereiten statt programmieren:* Live wird kaum programmiert. Man spielt mit Material, das vorher in Varianten, Fills und Wahrscheinlichkeiten angelegt wurde.
- *Wenige, große Bewegungen:* Mute, Fader, Filter und Morph verändern viel auf einmal.
- *Automatik für freie Hände:* Auto-Fill, Motion und Wahrscheinlichkeit sorgen für Bewegung, wenn die Hände woanders sind.
- *Spannung und Lösung:* Elemente wegnehmen, Spannung mit Step Loop oder Wirbeln aufbauen, dann alles auf die Eins zurück.

= Stärken und Schwächen

#grid(columns: (1fr, 1fr), column-gutter: 0.4cm,
  block(width: 100%, height: auto, fill: tipp-grund, radius: 3pt, inset: 9pt)[
    *Stärken* laut Testberichten
    - Fast alles direkt am Gerät, mit Fadern und Reglern pro Instrument
    - Morph und Snapshots sind sehr gut spielbar
    - Kräftiger Klang, besonders die analogen Stimmen
    - Viele Ausgänge und Anschlüsse
  ],
  block(width: 100%, fill: warn-grund, radius: 3pt, inset: 9pt)[
    *Schwächen* laut Testberichten
    - Schwer, rund 5,5 Kilogramm
    - Synchronisation mit externem Takt zum Testzeitpunkt unzuverlässig
    - Kleines Display, für Tiefes muss man in Menüs
    - Zwei Layer teilen sich Fader und Mute
  ],
)

#warnung[Ich habe das Gerät nicht selbst gespielt. Manche Details schwanken zwischen Quellen, etwa die Zahl der Snapshots pro Spur. Und für die Tap-Tempo-Funktion nennt das Handbuch zwei verschiedene Tastenkombinationen. Im Zweifel gilt das aktuelle Handbuch von Roland.]

= Was wir für unser Instrument übernehmen

- *Spalte = Instrument* auf der LC: Fader für die Lautstärke, Regler für Tune, Decay und einen freien Klangparameter.
- *Schritt halten und drehen* als universelle Geste für Feinheiten. Das passt zu unserer Geste, ein Pad zu halten und dann Regler zu drehen.
- *Varianten A bis H und Fills* auf Tasten, mit Ketten und Auto-Fill.
- *Wahrscheinlichkeit und Zyklen* pro Schritt, plus ein globaler Regler zum Dosieren.
- *Eigene Länge pro Spur* für Polymetrie.
- *Mute, Step Loop, Wirbel und Morph* als Live-Werkzeuge.

Was wir anders machen: Unser Beat kann zusätzlich über Kopplung mit den Texturen wechselwirken. Das hat der TR-1000 nicht.

= Die Klangerzeuger in SuperCollider

Was es von den Klängen des TR-1000 in SuperCollider schon gibt und wie schwer der Rest ist. Stand: Dezember 2026.

#table(
  columns: (3.6cm, 1fr, 3.1cm),
  [*Klang*], [*In SuperCollider*], [*Aufwand*],
  [808, alle zehn Instrumente], [SC-808 von Yoshinosuke Horiuchi: synthetisiert, ohne Samples, angelehnt an die Originalschaltung. Kostenlos, eine erweiterte Fassung kostet 29 Dollar.], [fertig],
  [909 analog: Kick, Snare, Toms, Rim, Clap], [Keine fertige Emulation, nur einzelne Beispiele. Als Bauplan taugt eine Analyse der 909-Kick nach Schaltplänen aus der Reaktor-Community.], [leicht bis mittel],
  [909 Hi-Hats, Crash, Ride], [Im Original Samples.], [leicht als Sample, schwer als Synthese],
  [606 und CR-78], [Nichts Nennenswertes gefunden. Im Original analog, ähnliche Prinzipien wie die 808.], [mittel],
  [707 und 727], [Im Original Samples. Sammlung tidal-drum-machines mit Samples vieler Maschinen.], [leicht als Sample, schwer als Synthese],
  [Circuit-Bending-Varianten], [Nicht genau nachbaubar. Als eigene Idee einfach: Regelbereiche über das Original hinaus, Rückkopplung.], [leicht als Idee],
  [Virtuell analog und FM], [Grundhandwerk in SuperCollider.], [leicht],
  [Samples und Slicing], [Grundhandwerk. Die Arbeit steckt in der Sample-Bibliothek.], [leicht],
  [Time-Stretching], [Möglich, aber schwächer als kommerzielle Verfahren.], [mittel bis schwer],
  [Analoger Filter und Drive], [portedplugins von Mads Kjeldgaard mit Ladder-, Dioden- und Korg35-Filter nach Zavalishin, dazu Bandsättigung. In sc3-plugins der übersteuerbare Filter DFM1.], [mittel als Annäherung],
  [Schaltungsgenau wie ACB], [Kaum Werkzeuge dafür.], [schwer],
)

Weitere Vorlagen: Die Drum-Synths von SuperDirt aus der Tidal-Welt, etwa `superkick`, sind einfach und gut dokumentiert. Auf sccode.org gibt es viele kleine Drum-Kits zum Lernen.

#tipp[*Faustregel:* Was im Original analog war, kommt in SuperCollider als gute Annäherung schnell zustande. Schwer sind Metallklänge wie Hi-Hats und Becken als echte Synthese und schaltungsgenaue Nachbildung. Für uns heißt das: Kick, Snare, Clap und Toms synthetisieren, Hi-Hats und Becken als Samples. Genau so hat es Roland bei der 909 auch gemacht.]

== Unser Weg

- *SC-808 als Grundlage:* Die Klänge der 808 nehmen wir aus SC-808 und bauen sie als eigene Stems ein, ohne dessen Oberfläche und MIDI-Einrichtung. Eine Lizenz nennen die Artikel nicht. Bevor der Code in ein öffentliches Repo geht, fragen wir nach oder prüfen den Download.
- *Synthese, wo es gute Vorlagen gibt:* 808 aus SC-808, dazu die Drum-Modelle von MiPlaits als zweite Quelle. Die 909-Instrumente bauen wir selbst, mit der Schaltungsanalyse der 909-Kick als Bauplan.
- *Samples als Platzhalter:* Hi-Hats, Becken, 707, 727 und alles, wofür es noch keinen guten Synth gibt. Ins Repo kommen nur Samples, die weitergegeben werden dürfen. Andere Pakete bleiben lokal als Vergleich.
- *Vergleichen:* Das Werkzeug `tools/sound-compare/` stellt Synth und Sample gleich laut nebeneinander, mit Blindtest, Kurven und Abstandsmaßen.
- *Später automatisch:* Sound Matching sucht die Synth-Parameter, die einem Sample am nächsten kommen. Für Kicks, Toms und Snares aussichtsreich, für Metallklänge schwerer.

Die ausführliche Recherche zu Stimmen, Samples und Effekten steht englisch im Plan zur Klangqualität: `sc/PLAN-SOUND-QUALITY.md`, Abschnitt 4.4.

== Übersichten über SuperCollider

#table(
  columns: (auto, 1fr),
  [*Übersicht*], [*Was sie bietet*],
  [#link("https://github.com/madskjeldgaard/awesome-supercollider")[awesome-supercollider]], [Kuratierte Liste mit Lernmaterial, Plugins, Quarks und Emulationen. Seit 2022 archiviert, aber noch nützlich.],
  [#link("https://github.com/capital-G/baryon")[Baryon]], [Index für Quarks und Erweiterungen, auch für die, die kein offizieller Index erfasst.],
  [`Quarks.gui`], [Die Quark-Liste direkt in SuperCollider, zum Suchen und Installieren.],
  [#link("https://supercollider.github.io/sc3-plugins")[sc3-plugins]], [Die Sammlung der Community-Klangerzeuger und -Effekte.],
  [#link("https://sccode.org")[sccode.org], #link("https://scsynth.org")[scsynth.org]], [Code-Beispiele und das Forum.],
)

= Kurzreferenz

#table(
  columns: (1fr, 1.4fr),
  [*Was*], [*Wie*],
  [Pattern wählen], [#k[PTN SELECT], dann Schritt-Taste],
  [Beat eintippen], [#k[TR-REC], Variante, Spur-Taste, Schritte],
  [Anschlagstärke], [Schritt halten, #k[C1]],
  [Wahrscheinlichkeit], [Schritt halten, #k[C4]],
  [Zyklus], [Schritt halten, #k[C5]],
  [Unterschritte], [#k[SUB], dann Schritt; Teilung mit #k[SUB] + #k[C6/VALUE]],
  [Akzent], [Akzent-#k[STEP], dann Schritte; Stärke mit #k[LEVEL]],
  [Länge einer Spur], [#k[LAST], Spur-Taste, End-Schritt],
  [Richtung, Shuffle], [#k[SHIFT] + Spur-Taste, dann #k[C1] bzw. #k[C6]],
  [Variante kopieren], [#k[COPY] halten + Variante, dann Ziel],
  [Varianten-Kette], [Mehrere Varianten-Tasten zusammen],
  [Fill auslösen], [#k[FILL IN TRIG]],
  [Auto-Fill], [#k[SHIFT] + #k[FILL IN TRIG], Auto einschalten, Abstand wählen],
  [Stummschalten], [#k[MUTE], dann Spur-Tasten; alle zurück mit #k[MUTE] + #k[CLEAR]],
  [Step Loop], [#k[STEP LOOP], dann Schritte halten],
  [Wirbel], [#k[X1] oder #k[X2] halten + Instrument],
  [Motion aufnehmen], [#k[MOTION REC] und Regler drehen],
  [Speichern], [#k[SHIFT] + #k[COPY]],
)

#v(0.4cm)
#text(7.5pt, fill: grau)[
  *Quellen zum Gerät:* Roland TR-1000 Reference Manual; Roland-Produktseiten zu TR-1000 und TR-8S; Testberichte von MusicRadar, Sound On Sound und Recordcase; Spieltipps zur TR-8S aus Future Music. Zu den Klangerzeugern: #link("https://www.roland.com/global/products/tr-1000/")[Roland], #link("https://www.thomann.de/de/roland_tr_1000.htm")[Thomann], #link("https://www.musicstore.de/de_DE/EUR/Roland-TR-1000/art-SYN0009341-000")[Music Store], #link("https://cdm.link/tr-1000-technical-details/")[CDM], #link("https://www.soundonsound.com/reviews/roland-tr-1000")[Sound On Sound]. Das Bedienfeld-Foto stammt aus der Unterhaltung und dient hier nur zur Erklärung.

  *Quellen zu SuperCollider:* #link("https://rekkerd.org/?p=160805")[SC-808], #link("https://bzoennchen.github.io/supercollider-book/chapters/sounddesign/cookbook/superdirt.html")[SuperDirt-Synths], #link("https://github.com/madskjeldgaard/portedplugins")[portedplugins], #link("https://supercollider.github.io/sc3-plugins")[sc3-plugins], #link("https://github.com/geikha/tidal-drum-machines")[tidal-drum-machines], #link("https://www.native-instruments.com/reaktor-community/reaktor-user-library/entry/show/9877/")[909-Kick-Analyse], #link("https://sccode.org")[sccode.org].
]
