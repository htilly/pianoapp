# Svar till App Review (riktlinje 2.1, 6 nov 2026)

Apple bad om mer information om Follow The Tune 2.0.0. Texten nedan klistras in i fältet **Notes** under
App Review Information i App Store Connect. Fältet rymmer högst 4 000 tecken.

Skärminspelningen ligger i `ReviewRecording/follow-the-tune-review-small.mp4` (spelad in i simulatorn, inte
incheckad). Bifoga den under Attachment i App Review Information.

<!-- field:review-notes:4000 -->
```
Thank you for the review. Here is the information you asked for.

1. SCREEN RECORDING
The screen recording is attached to this submission. It was made in the iOS Simulator (iPad, iOS 27.2) with an earlier build of version 2.0.0, and starts with launching the app from the home screen. It shows the song library, practicing in Wait for me mode on the on-screen keyboard, Play along, Listen with a lower tempo, choosing hands, importing a song as ABC notation, and the piano connection settings. The app works the same on a physical iPad or iPhone, where a digital piano can also be connected with MIDI. The optional microphone button described in section 3 was added after the recording and is not shown in it.

2. PURPOSE AND AUDIENCE
Follow The Tune teaches piano to beginners, children and adults. It was first made for an 11-year-old learning the piano at home. Most piano apps only let you practice the songs they sell. Follow The Tune lets you practice any song you have as a MIDI file or ABC notation, with sheet music, falling notes and instant feedback from a digital piano. There is no subscription and no in-app purchase.

3. HOW TO USE THE MAIN FEATURES
No account, login or sample files are needed. Example songs are included.
- Open the app and pick a song in the library, for example "Twinkle, Twinkle, Little Star".
- Choose a mode: "Wait for me" (the song waits until you press the right keys), "Play along" (the song plays in tempo and you are scored on timing) or "Listen" (the app plays the song and shows the keys).
- Choose right hand, left hand or both. The app can play the other hand.
- Without a piano: use the on-screen keyboard at the bottom of the screen (one key at a time).
- With an acoustic piano: tap the microphone button on the practice screen. The app then listens to the piano and recognizes the notes you play. This is optional and is the only time the microphone permission is requested.
- With a piano: connect a digital piano with a USB cable and it is found automatically. For Bluetooth MIDI, go to Settings on the home page and tap "Connect Bluetooth piano".
- To import a song: tap "Add song" (+) in the library, then "Choose file" to pick a .mid or .abc file in Files, or paste text. You can paste this ABC tune to test:

X:1
T:Test
M:4/4
L:1/4
K:C
C D E F | G2 G2 | A A A A | G4 |

4. EXTERNAL SERVICES
None. The app uses no external services, servers, analytics, advertising, payment or AI services. The only network use is when the user pastes a link to a MIDI or ABC file: the app then downloads that one file, without cookies. Many free MIDI archives only offer http, so http is allowed for these user-entered links (NSAllowsArbitraryLoads). It uses only Apple frameworks: CoreMIDI and CoreAudioKit (Bluetooth MIDI) for the piano, AVFoundation for sound and the microphone, and SwiftUI. Microphone audio is analyzed on the device to detect pitch, only while the microphone button is on. It is never recorded, stored or sent anywhere. Songs are stored locally on the device. Everything else works offline, and the app collects no data.

5. REGIONAL DIFFERENCES
None. The app works the same in all regions. Only the user interface language changes (English, Swedish, German, French and Simplified Chinese), and note names follow the language (for example C D E or do re mi).

6. THIRD-PARTY MATERIAL
The app is not in a regulated industry. The included example songs are public domain (traditional songs and Beethoven's Für Elise) or scales written for the app. The app does not provide or sell music. Users import files they already own or that are free to use, and the store description says so.

Thank you!
```
