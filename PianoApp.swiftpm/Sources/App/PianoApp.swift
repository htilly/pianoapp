import SwiftUI

@main
@MainActor
struct PianoApp: App {
    @State private var midi = MIDIManager()
    @State private var store = SongStore()
    @State private var settings = AppSettings()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Starta ljudmotorn direkt så att första tonen inte dröjer.
        SoundEngine.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environment(midi)
                .environment(store)
                .environment(settings)
                .fontDesign(.rounded)
                .tint(Theme.gold)
                .preferredColorScheme(.dark)
                .onAppear { SoundEngine.shared.volume = Float(settings.volume) }
                .onChange(of: settings.volume) { _, v in SoundEngine.shared.volume = Float(v) }
        }
        .onChange(of: scenePhase) { _, phase in
            // Pianot kan ha kopplats från eller till medan appen låg i bakgrunden.
            if phase == .active {
                midi.refresh()
                SoundEngine.shared.start()
            }
        }
    }
}
