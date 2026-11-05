# Follow The Tune: designmall

Gäller allt gränssnitt i appen. Följ mallen när du ändrar eller lägger till något. Behövs något
som mallen inte täcker: lägg till det här i samma ändring, så att mallen och koden alltid stämmer.

Koden är facit för exakta värden: [Theme.swift](PianoApp.swiftpm/Sources/App/Design/Theme.swift)
och [Components.swift](PianoApp.swiftpm/Sources/App/Design/Components.swift).

## Vem och vad

Appen lär en 11-åring spela piano med fallande noter. Den ska kännas som en konsertscen på natten:
mörk, varm och lekfull utan att vara barnslig. Noterna och klaviaturen är det viktigaste på skärmen,
och allt annat håller sig lugnt runt dem.

## Färger

Appen är alltid mörk (`preferredColorScheme(.dark)`). Det finns inget ljust läge.

Använd alltid namnen i koden, aldrig egna färgvärden i vyerna.

| Namn | Värde | Används till |
|---|---|---|
| `Theme.inkDeep` | `#0E0C20` | Övningsskärmen, längst ner i sidans bakgrund |
| `Theme.ink` | `#17142F` | Bakgrund i ark, högst upp i sidans bakgrund |
| `Theme.surface` | `#231F42` | Kort, grupper, poängkapsel |
| `Theme.surfaceRaised` | `#332E5A` | Sekundära knappar, spår i reglage |
| `Theme.line` | vit 9 % | Avdelare och tunna kanter |
| `Theme.staffLine` | `#8A8690` | Linjerna i notsystemet |
| `Theme.ivory` | `#F7F2E6` | Text, knoppar, vald väljare, vita tangenter |
| `Theme.muted` | elfenben 64 % | Sekundär text |
| `Theme.gold` / `goldDeep` | `#FFC93C` / `#F7A823` | Huvudval, stjärnor, aktiva val |
| `Theme.onGold` | `#2B1F00` | Text och symboler på guld |
| `Palette.right` | `#4C9BFF` | Höger hand |
| `Palette.left` | `#FF8A3D` | Vänster hand |
| `Palette.accompaniment` | `#8D8AA8` | Komp |
| `Palette.correct` | `#3DDC97` | Rätt |
| `Palette.wrong` | `#FF5470` | Fel, felmeddelanden |

### Färgerna betyder något

- **Guld betyder "gör det här" eller "det här är på".** Högst en guldknapp per vy eller ruta, plus
  stjärnor och aktiva val.
- **Blått och orange är bara händerna.** Använd dem aldrig som dekoration eller för knappar.
- **Grönt och rosa är bara rätt och fel.**
- Orange får användas utöver händerna på ett enda ställe: kapseln för svit i rad.

## Typografi

San Francisco Rounded överallt (`.fontDesign(.rounded)` sätts i appens rot och i `pianoSheet()`).
Inga andra typsnitt, förutom monospace för ABC-noter.

| Roll | Stil |
|---|---|
| Sidrubrik | `.largeTitle` (smal skärm `.title`), heavy |
| Kortets rubrik | `.headline`, bold |
| Knapp | `.headline` bold, stor knapp `.title3` bold |
| Väljare och små val | `.subheadline`, semibold |
| Brödtext | `.body` |
| Hjälptext | `.footnote` eller `.caption`, `Theme.muted` |
| Siffror som ändras | `.monospacedDigit()` |

Använd textstilar i stället för fasta storlekar, så att större text fungerar. Fasta storlekar är
okej i symboler, klaviaturen och de fallande noterna.

## Former och mått

| Del | Hörn |
|---|---|
| Knappar, väljare, små val | Kapsel eller cirkel |
| Grupper i inställningar | 18 pt |
| Låtkort | 20 pt |
| Framlyft låt | 24 pt (smal skärm), 32 pt (bred skärm) |
| Resultatruta | 32 pt |

- Använd `style: .continuous` på rundade rektanglar.
- Tryckytor är minst 44 pt. Enda undantag: små val i liggande iPhone, som är 40 pt.
- Sidmarginal 16 pt på smal skärm och 28 pt på bred.
- Använd inga skuggor som dekoration. Djup kommer av de tre nivåerna `ink`, `surface` och `surfaceRaised`.

## Komponenter

Använd de här i stället för systemets knappar och väljare. Bygg nytt bara när inget passar, och lägg
det då i `Design/` och i listan här.

| Komponent | Till vad |
|---|---|
| `GoldButtonStyle` | Vyns huvudval |
| `QuietButtonStyle` | Övriga knappar |
| `PasteButton` | Klistra in. Apples egen knapp, som läser urklipp utan att iOS frågar om lov. Kapsel med `Theme.surfaceRaised` som ton |
| `RoundButtonStyle` | Knappar med bara en symbol. `prominent: true` för spela-knappen |
| `ToggleChip` | Av och på, till exempel metronom |
| `ChipLabel` | Utseendet på små val och menyknappar |
| `PillPicker` | Två till fyra val som alla får plats |
| `PianoSlider` | Alla reglage |
| `PanelPage`, `PanelGroup`, `PanelRow` | Sidor med inställningar och formulär |
| `StarsView` | Stjärnor, alltid tre |
| `MIDIStatusBadge` | Om pianot är anslutet |
| `ScoreBadge` | Poäng under spelet |
| `PianoRollCover` | Låtens omslag, ritat från låtens noter |
| `LogoMark` | Loggan i appen |
| `CardActionLabel` | Små runda knappar ovanpå ett låtomslag |
| `NoteBurstView` | Noten i notsystem stiger och exploderar när man spelar rätt |
| `ScoreView` | Låten som noter i ett notsystem, som rullar förbi en spelmarkör |

Ark visas med `.pianoSheet()` och deras navigeringsrad med `.pianoNavigationBar()`.

Menyer (`Menu` med `Picker`) får behålla systemets utseende. Det gäller också `Toggle`,
`TextField` och `Stepper`, som får sin färg av appens guldton.

## Klaviatur och noter

- En not ritas i handens färg med gradient, ljusare upptill. Noter som ska spelas får ett mjukt sken.
- Noter som inte ska spelas tonas ner till 35 %, utom i läget Lyssna där alla noter är lika viktiga.
- En tangent lyser i handens färg när den ska spelas, och blir grön eller rosa när man trycker på den.
- Träfflinjen är elfenben, och guld när låten väntar på att man spelar.
- När man trycker rätt tangent stiger den riktiga noten genomskinligt ovanför tangenten: ett litet notsystem
  med klav och noten på rätt plats. Den växer mot barnet och exploderar i grönt (`NoteBurstView`). Fel
  tangent ger ingen effekt. Ett ackord sprids isär så att alla noter går att läsa.
- Klaviaturens geometri och interaktion ändras i `KeyboardLayout` och `KeyboardView`, inte i vyerna runt.
- Notsystemet (`ScoreView`) står på `Theme.ink` med noter i händernas färger och klaver i samma färger.
  Spelmarkören följer träfflinjen: elfenben, och guld när låten väntar. Nedtryckta tangenter visas vid
  markören med sitt notnamn, grönt om det är rätt och rosa om det är fel.
- Klavertecknen ritas med typsnittet Apple Symbols, som enda undantag från San Francisco Rounded.

## Utskrift

Bokstavsbladet (`LetterSheetPDF`) är papper och följer inte det mörka temat: svart text på vit botten,
för att spara bläck och gå att läsa. Förhandsvisningen runt bladet följer mallen.

## iPad och iPhone

Välj layout med storleksklasser, aldrig med enhetstyp. Alla layouter ska testas.

| Läge | Regel |
|---|---|
| iPad liggande | Övningen har en rad för spela och titel, en rad för val, sedan tidslinjen |
| iPad stående | Samma, men valen delas på två rader (`ViewThatFits`) |
| iPhone liggande | Allt på en rad, små val kan dras i sidled. Klaviaturen får så mycket plats som möjligt |
| iPhone stående | Titel och poäng överst, sedan kontroller. Tips om att vrida telefonen går att stänga |

Text får inte klippas eller brytas fult: korta texten, använd `.lineLimit` med `minimumScaleFactor`,
eller visa bara symbolen.

## Rörelse

- Animera det som svarar på vad man gör: trycka in knappar, flytta väljaren, öppna rutor.
- Det enda firandet är resultatet, där stjärnorna tänds en i taget. Noten som exploderar vid rätt tangent
  är inget firande utan en bekräftelse som lär ut var noten står.
- Respektera `accessibilityReduceMotion`: visa slutläget direkt och låt tangenterna inte pulsera. Noten vid rätt tangent
  står då stilla och tonas bort, utan explosion.
- Rita aldrig `Canvas` med dyra filter, eftersom övningsskärmen ritas om varje bildruta.

## Språk

- Appen finns på svenska, engelska, tyska, franska och förenklad kinesiska (`zh-Hans`) och följer enhetens språk.
  Andra språk får engelska. Appens namn översätts inte.
- Koden skrivs på svenska och översättningarna ligger i `Localizable.xcstrings` och `InfoPlist.xcstrings`.
  Ny text ska översättas till alla språken i samma ändring.
- Texten är inte alltid lika lång på alla språk, så kontrollera nya rader på tyska. Följ reglerna för klippt text under
  "iPad och iPhone".
- Svenska, i sidfallet: "Lägg till låt", inte "Lägg Till Låt". Inga rubriker med bara versaler.
- Skriv till barnet, med enkla ord och aktiva verb. Knappen säger vad som händer: "Spela igen".
- Samma sak heter samma sak överallt.
- Fel säger vad som hände och vad man kan göra åt det. Inga ursäkter.
- Inga emojier i gränssnittet. Använd SF Symbols.
- Säg "iPaden" eller "iPhonen" med `DeviceName`, aldrig bara en av dem.
- Sätt inte ihop text med mittpunkt ("0:32 · Två händer"). Använd separata element med mellanrum.

## Tillgänglighet

- Varje knapp med bara en symbol har `.accessibilityLabel`.
- Eget reglage har `.accessibilityValue` och `.accessibilityAdjustableAction`.
- Valda alternativ har `.isSelected`.
- Färg är aldrig den enda signalen om något är fel eller rätt, utan kompletteras med symbol, text eller placering.

## Logga

Märket visar två fallande noter i händernas färger och en guldstjärna ovanför tre pianotangenter:
det man gör i appen och det man får för det.

| Fil | Till vad |
|---|---|
| [Branding/logo-mark.svg](Branding/logo-mark.svg) | Original i vektor |
| [Branding/logo-mark.png](Branding/logo-mark.png) | Märket med rundade hörn, 1024 px |
| [Branding/logo-icon-1024.png](Branding/logo-icon-1024.png) | Fyrkantig ikon, till exempel för App Store |
| [Branding/logo-lockup.png](Branding/logo-lockup.png) | Märke och namn, bara på mörk botten |

- Ändra inte färger, proportioner eller delar, och lägg inget ovanpå märket.
- Lämna fritt utrymme runt märket på minst en fjärdedel av dess bredd.
- Minsta storlek är 24 pt.
- Namnet skrivs "Follow The Tune", i SF Rounded heavy.

Allt genereras av ett skript. Ändra där och kör det från repots rot:

```sh
swift Branding/generate-logo.swift
```

Skriptet skriver också appikonen (även den tonade varianten), `LogoMark` och `LaunchMark` i
`Assets.xcassets`. Startskärmen är inställd att visa märket i 240 pt mitt på `inkDeep`, i
`PianoApp.swiftpm/Info.plist`.

## Innan du är klar

- [ ] Inga egna färgvärden, och inga systemknappar där det finns en komponent
- [ ] Blått, orange, grönt och rosa används bara till det de betyder
- [ ] Högst en guldknapp i varje vy
- [ ] Kontrollerat på iPad och iPhone, stående och liggande
- [ ] Tryckytor på minst 44 pt, och etiketter på knappar med bara en symbol
- [ ] Inga API:er nyare än iOS 17
- [ ] Mallen uppdaterad om något nytt tillkommit
