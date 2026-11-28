# Skärmbilder till App Store

Färdiga bilder för uppladdning ligger i `en/` och `sv/`, en mapp per skärmstorlek:

| Mapp | Fält i App Store Connect | Storlek |
|---|---|---|
| `iphone-6.3` | iPhone med Dynamic Island, 6,1" och 6,3" | 1206 × 2622 |
| `iphone-6.9` | iPhone 6.9" Display, om App Store Connect visar den platsen | 1320 × 2868 |
| `ipad-13` | iPad 13" Display | 2752 × 2064 |

Apple skalar bilderna till mindre skärmar. Ordningen i filnamnen är tänkt ordning i butiken, med
egna låtar först. Bilderna visar release-bygget. `raw/` innehåller originalen utan rubrik.

## Ta nya bilder

1. Bygg konfigurationen **Release** och installera i simulatorerna *iPhone 18 Pro Max* och *iPad Pro 13-inch*. Vrid iPaden till liggande.
2. Sätt statusraden: `xcrun simctl status_bar <enhet> override --time 9:41 --cellularBars 4 --wifiBars 3 --batteryState charged --batteryLevel 100`.
3. Starta appen med språket: `xcrun simctl launch <enhet> unotilly.PianoFlow -AppleLanguages '(sv)' -AppleLocale sv_SE`.
4. Skapa låten och lägg den i urklipp: `python3 tools/make-demo-midi.py /tmp/prelude.mid | xcrun simctl pbcopy <enhet>`.
5. Importera med **Lägg till låt → Klistra in**, ge låten namn och ta bilden `import.png` innan du sparar. Spara sedan.
6. Avsluta appen och kör `python3 tools/seed-demo.py <appens Documents>/songs.json "Låtens namn"`, så att låten lyfts fram och några låtar får stjärnor.
7. Ta resten av bilderna med `xcrun simctl io <enhet> screenshot raw/<språk>/<enhet>/<namn>.png`:

| Fil | Skärm |
|---|---|
| `library.png` | Biblioteket |
| `practice.png` | Lyssna, en bit in i låten |
| `wait.png` | Vänta på mig, precis efter rätt tangent när noten visas |
| `print.png` | Utskrift av låten |
| `connect.png` | Inställningar |

8. Kör `swift AppStore/Screenshots/tools/compose.swift` från projektets rot. Rubrikerna finns i skriptet.

Visa bara musik som är fri från upphovsrätt på bilderna. Demolåten är Bachs Preludium i C.
