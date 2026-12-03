# 🎹 Follow The Tune

Allt för App Store finns i [AppStore/](AppStore/README.md).

En app för iPad och iPhone som lär barn spela piano. Appen ansluts till ett digitalpiano via
**MIDI över USB eller Bluetooth**, visar noterna som faller ner mot en klaviatur,
och lyssnar på vad som spelas.

## Funktioner

- **Tre lägen**
  - **Vänta på mig** – låten stannar vid varje ton/ackord tills rätt tangenter trycks. Perfekt för att lära sig en ny låt.
  - **Spela med** – låten går i jämn takt (med inräkning) och appen räknar träffar, missar och fel.
  - **Lyssna** – appen spelar låten (på pianot eller i iPaden) och visar tangenterna.
- **En eller två händer** – öva höger, vänster eller båda. Appen kan spela den andra handen ("Komp").
- **Tempo** 25–150 %, **metronom**, och **loop** av ett svårt ställe (tryck *Loopa* vid början och *Sätt slut* vid slutet).
- **Stjärnor**, träffsäkerhet och "x i rad" – bästa resultatet sparas per låt.
- **Importera låtar**
  - Klistra in **ABC-notation** (även flera låtar på en gång).
  - Välj en **MIDI-fil** (.mid) från Filer-appen, eller klistra in MIDI som base64/hex.
  - Klistra in en **länk** till en MIDI- eller ABC-fil, så hämtar appen den.
  - **Lyssna** på låten innan du sparar den.
  - Välj vilken hand varje spår/stämma ska spelas med, eller dela ett spår vid mitt-C.
- Svenska notnamn (C D E F G A **H**) eller engelska.
- Skärmklaviatur, så det går att testa utan piano.
- **Lyssna med mikrofon** – inget MIDI-piano? Tryck på mikrofonknappen bland valen i övningsskärmen så lyssnar appen på ett vanligt piano och hör vilka toner du spelar (enstaka toner och ackord, ca C3–C7). Appen är tyst medan mikrofonen lyssnar, annars skulle den höra sig själv. Två toner som ligger ett halvt tonsteg från varandra kan bli svåra att skilja åt.
- Inbyggda övningslåtar: C-durskala, Blinka lilla stjärna, Mary Had a Little Lamb, Glädjens sång, Jingle Bells och början av Für Elise.

## Installera på iPaden (ingen Mac behövs)

1. Installera **Swift Playgrounds** (gratis) från App Store på iPaden.
2. Ladda ner det här repot (GitHub → *Code* → *Download ZIP*) och packa upp det i Filer-appen.
3. Öppna mappen **`PianoApp.swiftpm`** i Swift Playgrounds.
4. Tryck på ▶︎ *Kör*. Vill du ha appen som en egen ikon på hemskärmen: välj *Installera på enheten*
   / "Lägg till på hemskärmen" (kräver att du loggar in med ditt Apple-ID i Swift Playgrounds).

## Köra från Xcode (Mac)

1. Öppna **`Follow The Tune.xcodeproj`** i Xcode 16 eller senare.
2. Välj ditt team under *Signing & Capabilities* för målet **Follow The Tune**.
3. Välj din iPad som destination och tryck på ▶︎ *Run*.

Projektet använder samma källkod som `PianoApp.swiftpm`, så nya filer i `Sources/App` kommer med automatiskt.
Inställningar som bundle-id, version och behörigheter finns på två ställen: i `Package.swift` och i Xcode-projektet.

## Installera på iPhone

Swift Playgrounds finns inte för iPhone, så här behövs en Mac:

- **Xcode (gratis):** öppna `PianoApp.swiftpm` i Xcode, koppla in iPhonen, välj den som mål,
  logga in med ditt Apple-ID under *Signing & Capabilities* och tryck ▶︎. Med ett gratis Apple-ID
  måste appen installeras om var 7:e dag.
- **Betalt utvecklarkonto:** ladda upp från Xcode eller Swift Playgrounds på Mac till TestFlight –
  då kan appen installeras på alla familjens enheter och håller i 90 dagar per version.

På iPhone fungerar appen bäst i **liggande läge** (större tangenter). Kontrollerna samlas då i en
kompakt rad med menyer för läge, hand och tempo, och under ⋯ finns metronom, komp och loop.
Klaviaturen visar så många tangenter som ryms och centreras på låtens toner.

Anslutning: iPhone 15 och senare har USB-C – en vanlig USB-kabel till pianot räcker. Äldre
iPhone behöver Apples *Lightning-till-USB 3-kameraadapter*. Bluetooth-MIDI fungerar som på iPaden.

## Ansluta pianot

**USB (enklast, ingen fördröjning):** koppla pianots USB-port (*USB to Host*) till iPaden med en USB-kabel.
iPad med USB-C: vanlig USB-A→USB-C eller USB-B→USB-C-kabel. Äldre iPad med Lightning:
Apples *Lightning-till-USB 3-kameraadapter*. Pianot dyker upp automatiskt. Samma sak gäller iPhone.

**Bluetooth:** slå på Bluetooth-MIDI på pianot och tryck på **⚙︎ → Anslut Bluetooth-piano** i appen.
Parkoppla *inte* pianot under iPadens vanliga Bluetooth-inställningar – MIDI-anslutningen görs inifrån appen.

Under *Inställningar → Ljud* väljer du om appens toner (komp och Lyssna-läget) ska spelas på pianot eller i iPaden.

## Skriva egna låtar i ABC

```
X:1
T:Glädjens sång
M:4/4          % taktart
L:1/4          % grundlängd: fjärdedel
Q:1/4=100      % tempo
K:C            % tonart
V:1 name="Höger hand"
V:2 name="Vänster hand" clef=bass
[V:1] E E F G | G F E D | C C D E | E3/2 D/2 D2 |
[V:2] C,4     | G,,4    | C,4     | C,2 G,,2   |
```

- `C D E F G A B` = mitt-C och uppåt, `c d e …` en oktav högre, `C,` en oktav lägre, `c'` två oktaver högre
- `^F` kors, `_B` b, `=F` återställt (gäller resten av takten)
- `C2` dubbel längd, `C/2` eller `C/` halv, `C3/2` punkterad; `z` = paus
- `[CEG]` ackord, `C-C` bindebåge, `C>D` punkterad rytm, `(3CDE` triol
- `|:` … `:|` repris, `[1` … `:|[2` första och andra slut

Gratis låtar finns t.ex. på [abcnotation.com](https://abcnotation.com). Man kan också be en AI-assistent
"skriv *låtnamn* i ABC-notation för piano med två stämmor, V:1 höger hand och V:2 vänster hand med clef=bass".

## Projektstruktur

```
PianoApp.swiftpm/
  Package.swift                 Swift Playgrounds-app (iOS 17+). På Linux byggs bara kärnan.
  Sources/App/
    Core/                       Plattformsoberoende logik – testas med `swift test`
      Song.swift                Datamodell, tempokarta
      MIDIFileParser.swift      Standard MIDI File typ 0/1
      ABCParser.swift           ABC-notation
      HandAssigner.swift        Höger/vänster hand per spår eller delningspunkt
      SongImporter.swift        Känner igen ABC / base64-MIDI / hex-MIDI / filer
      PracticeEngine.swift      Lägena Vänta, Spela med och Lyssna, poäng, loop, metronom
      ExampleSongs.swift        Inbyggda låtar
    MIDI/                       CoreMIDI (USB/Bluetooth) och Bluetooth-parkoppling
    Audio/                      Inbyggd pianosynt och metronomklick
    Store/                      Sparade låtar och inställningar
    Design/                     Färger, knappar och andra delade komponenter
    Views/                      SwiftUI-vyer
    Assets.xcassets/            Appikon, logga och färger (genereras av Branding/generate-logo.swift)
  Tests/PianoCoreTests/         Enhetstester för kärnan
```

## Utseende

Regler för färger, typografi, knappar och logga finns i [DESIGN.md](DESIGN.md).

## Utveckling

Kärnan går att testa på Linux eller macOS:

```sh
cd PianoApp.swiftpm
swift test
```
