# Släppa Follow The Tune 2.0.1

Appen heter Follow The Tune i App Store och på enheten, och Xcode-projektet och målet heter likadant.

| Fil | Innehåll |
|---|---|
| [Metadata.md](Metadata.md) | Alla texter till App Store Connect, på engelska och svenska |
| [Screenshots/](Screenshots/) | Färdiga skärmbilder och verktygen som skapar dem |
| [../docs/](../docs/) | Webbsidorna: start, support och sekretesspolicy |
| [../Branding/](../Branding/) | Loggor och app-ikon |

## Klart i projektet

- Bundle-id `unotilly.PianoFlow`, version 2.0.1 och bygge 20261203
- Appens namn på enheten och i Bluetooth-frågan på alla språk
- `PrivacyInfo.xcprivacy`: ingen spårning, ingen datainsamling och skälet till `UserDefaults`
- `ITSAppUsesNonExemptEncryption = false`, så att frågan om kryptering slipper besvaras för varje bygge
- App-ikon på 1024 × 1024 utan genomskinlighet, med tonad variant
- Dokumentfilerna är borttagna ur appens resurser
- `A quiet time - RDR2.mid` är undantagen från release-bygget (`EXCLUDED_SOURCE_FILE_NAMES`)

## Det här gör du själv

### 1. Kontrollera

- [ ] Att `unotilly.PianoFlow` tillhör teamet `6BQVHUFLD4`, som projektet signerar med
- [ ] Att bygge 20261203 är högre än det senaste du laddat upp. Öka numret för varje ny uppladdning
- [ ] Att `code@tilly.se` tas emot, eftersom adressen står på webbsidorna och i granskningsanteckningarna

### 2. Publicera webbsidorna

Support- och sekretessadresserna måste fungera och visa rätt appnamn innan granskningen.
Webbplatsen byggs från mappen `docs/` på grenen `main`, så sidorna syns först när de finns där.
Lägg till App Store-länken i `docs/index.md` när appen är publik.

### 3. Testa på riktig enhet

- [ ] Riktigt piano över USB och Bluetooth
- [ ] Ljudet från enheten med och utan piano
- [ ] Mikrofonen: behörighetsfrågan visas, appen känner igen toner från ett vanligt piano, och mikrofonen stängs av när appen lämnar förgrunden
- [ ] Import av en MIDI-fil från appen Filer
- [ ] Uppdatering från den tidigare versionen via TestFlight. Kontrollera att appen startar och att inget viktigt försvinner. Sparad data från version 1 kan inte läsas om formatet skiljer sig

### 4. Ladda upp

Välj **Any iOS Device** i Xcode, kör **Product → Archive**, sedan **Validate App** och
**Distribute App → App Store Connect**.

### 5. Fyll i App Store Connect

- [ ] Skapa version 2.0.1 i den befintliga appen. Version 2.0.0 är godkänd och tar inte emot fler byggen
- [ ] Klistra in texterna från [Metadata.md](Metadata.md), och lägg till svenska som språk
- [ ] Ladda upp skärmbilderna för iPhone 6,9" och iPad 13" per språk. Apple skalar dem till mindre skärmar
- [ ] App Privacy: **Data Not Collected**
- [ ] Besvara frågorna om åldersgräns och innehållsrättigheter
- [ ] Klistra in anteckningarna till granskaren
- [ ] Välj bygget och skicka in för granskning

## Uppdatera skärmbilderna

Se [Screenshots/README.md](Screenshots/README.md).
