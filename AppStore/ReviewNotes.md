# Svar till App Review (riktlinje 2.1, 6 nov 2026)

Apple bad om mer information om Follow The Tune 2.0.0. Texten nedan klistras in i fältet **Notes** under
App Review Information i App Store Connect. Fältet rymmer högst 4 000 tecken.

Innan du skickar in igen:

- Spela in skärmen på en riktig iPhone eller iPad med senaste iOS. Börja med att starta appen, och visa sedan
  biblioteket, en övning i Vänta på mig med piano eller skärmklaviatur, Spela med, Lyssna och en import av en fil.
- Lägg upp inspelningen som en olistad länk, eller bifoga den under Attachment i App Review Information.
  Ersätt `[LÄNK TILL INSPELNING]` nedan.
- Ändra versionsnumret i App Store Connect från 1.0 till 2.0.0 så att det stämmer med bygget.

<!-- field:review-notes:4000 -->
```
Thank you for the review. Here is the information you asked for.

1. SCREEN RECORDING
A screen recording from a physical device running the latest iOS, starting with app launch:
[LÄNK TILL INSPELNING]
It shows the song library, practicing in all three modes (Wait for me, Play along, Listen), choosing hands and tempo, and importing a song from the Files app.

2. PURPOSE AND AUDIENCE
Follow The Tune teaches piano to beginners, children and adults. It was first made for an 11-year-old learning the piano at home. Most piano apps only let you practice the songs they sell. Follow The Tune lets you practice any song you have as a MIDI file or ABC notation, with sheet music, falling notes and instant feedback from a digital piano. There is no subscription and no in-app purchase.

3. HOW TO USE THE MAIN FEATURES
No account, login or sample files are needed. Example songs are included.
- Open the app and pick a song in the library, for example "Twinkle, Twinkle, Little Star".
- Choose a mode: "Wait for me" (the song waits until you press the right keys), "Play along" (the song plays in tempo and you are scored on timing) or "Listen" (the app plays the song and shows the keys).
- Choose right hand, left hand or both. The app can play the other hand.
- Without a piano: use the on-screen keyboard at the bottom of the screen (one key at a time).
- With a piano: connect a digital piano with a USB cable and it is found automatically. For Bluetooth MIDI, go to Settings on the home page and tap "Connect Bluetooth piano".
- To import a song: tap "Add song" (+) in the library, then "Choose file" to pick a .mid or .abc file in Files, or paste text. You can paste this ABC tune to test:

X:1
T:Test
M:4/4
L:1/4
K:C
C D E F | G2 G2 | A A A A | G4 |

4. EXTERNAL SERVICES
None. The app uses no external services, servers, analytics, advertising, payment or AI services. It uses only Apple frameworks: CoreMIDI and CoreAudioKit (Bluetooth MIDI) for the piano, AVFoundation for sound and SwiftUI. Songs are stored locally on the device. The app works fully offline and collects no data.

5. REGIONAL DIFFERENCES
None. The app works the same in all regions. Only the user interface language changes (English, Swedish, German, French and Simplified Chinese), and note names follow the language (for example C D E or do re mi).

6. THIRD-PARTY MATERIAL
The app is not in a regulated industry. The included example songs are public domain (traditional songs and Beethoven's Für Elise) or scales written for the app. The app does not provide or sell music. Users import files they already own or that are free to use, and the store description says so.

Thank you!
```
