import SwiftUI
import CoreMIDI

@MainActor
struct SettingsView: View {
    @Environment(MIDIManager.self) private var midi
    @Environment(AppSettings.self) private var settings
    @Environment(SongStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showBluetooth = false

    var body: some View {
        @Bindable var settings = settings
        @Bindable var midi = midi
        NavigationStack {
            PanelPage {
                PanelGroup(title: "Spelare") {
                    PanelRow(divider: false) {
                        TextField("Vad heter du?", text: $settings.playerName)
                            .font(.system(.body, design: .rounded))
                    }
                }

                PanelGroup(
                    title: "Piano",
                    footer: "USB: koppla pianot med en USB-kabel, så hittas det automatiskt. Äldre enheter behöver Apples Lightning-till-USB-kameraadapter.\nBluetooth: slå på Bluetooth-MIDI på pianot och tryck på Anslut Bluetooth-piano. Parkoppla inte pianot under \(DeviceName.genitive) vanliga Bluetooth-inställningar."
                ) {
                    if midi.sources.isEmpty {
                        PanelRow {
                            Label("Inget piano hittat", systemImage: "pianokeys")
                                .foregroundStyle(Theme.muted)
                        }
                    } else {
                        ForEach(midi.sources) { s in
                            PanelRow {
                                HStack(spacing: 10) {
                                    Circle().fill(Palette.correct).frame(width: 10, height: 10)
                                    Text(s.name).foregroundStyle(Theme.ivory)
                                }
                            }
                        }
                    }
                    if let e = midi.lastError {
                        PanelRow {
                            Text(e).foregroundStyle(Palette.wrong)
                        }
                    }
                    PanelRow(divider: false) {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 10) { pianoButtons }
                            VStack(alignment: .leading, spacing: 10) { pianoButtons }
                        }
                        .padding(.vertical, 8)
                    }
                }

                PanelGroup(
                    title: "Ljud",
                    footer: "Automatiskt spelar komp och Lyssna-läget på pianot när det är anslutet, annars i \(DeviceName.definite). Det du själv spelar på pianot låter alltid från pianot."
                ) {
                    PanelRow {
                        LabeledPicker(title: "Appens toner spelas på") {
                            Picker("Appens toner spelas på", selection: $settings.soundOutput) {
                                ForEach(SoundOutput.allCases) { o in Text(label(for: o)).tag(o) }
                            }
                        }
                    }
                    if midi.destinations.count > 1 {
                        PanelRow {
                            LabeledPicker(title: "Skicka till") {
                                Picker("Skicka till", selection: $midi.selectedDestinationID) {
                                    Text("Första hittade").tag(MIDIUniqueID?.none)
                                    ForEach(midi.destinations) { d in Text(d.name).tag(Optional(d.id)) }
                                }
                            }
                        }
                    }
                    PanelRow {
                        SliderRow(title: "Volym i \(DeviceName.definite)",
                                  value: "\(Int((settings.volume * 100).rounded())) %") {
                            PianoSlider(label: "Volym", value: $settings.volume, range: 0...1,
                                        valueText: "\(Int((settings.volume * 100).rounded())) procent")
                        }
                    }
                    PanelRow(divider: false) {
                        Button { testSound() } label: {
                            Label("Testa ljudet", systemImage: "speaker.wave.2.fill")
                        }
                        .buttonStyle(QuietButtonStyle())
                        .padding(.vertical, 8)
                    }
                }

                PanelGroup(title: "Visning") {
                    PanelRow {
                        LabeledPicker(title: "Vid övning visas") {
                            Picker("Vid övning visas", selection: $settings.scoreDisplay) {
                                ForEach(ScoreDisplay.allCases) { d in Text(d.label).tag(d) }
                            }
                        }
                    }
                    PanelRow {
                        LabeledPicker(title: "Notnamn") {
                            Picker("Notnamn", selection: $settings.noteNaming) {
                                Text("Svenska (C D E F G A H)").tag(NoteNaming.swedish)
                                Text("Engelska (C D E F G A B)").tag(NoteNaming.english)
                                Text("Do ré mi fa sol la si").tag(NoteNaming.solfege)
                            }
                        }
                    }
                    PanelRow {
                        Toggle("Visa notnamn på noterna", isOn: $settings.showNoteNames)
                    }
                    PanelRow {
                        Toggle("Visa notnamn på tangenterna", isOn: $settings.showKeyLabels)
                    }
                    PanelRow(divider: false) {
                        SliderRow(title: "Hur snabbt noterna faller", value: "\(Int(settings.fallSpeed))") {
                            PianoSlider(label: "Hur snabbt noterna faller", value: $settings.fallSpeed,
                                        range: 80...360, step: 10)
                        }
                    }
                }

                PanelGroup(
                    title: "Spela med",
                    footer: "Hur nära i tid man måste trycka för att det ska räknas som rätt. Större är lättare."
                ) {
                    PanelRow(divider: false) {
                        SliderRow(title: "Tidsmarginal", value: "\(Int((settings.hitWindow * 1000).rounded())) ms") {
                            PianoSlider(label: "Tidsmarginal", value: $settings.hitWindow, range: 0.08...0.4, step: 0.01,
                                        valueText: "\(Int((settings.hitWindow * 1000).rounded())) millisekunder")
                        }
                    }
                }

                PanelGroup(title: "Låtar") {
                    PanelRow(divider: false) {
                        Button("Lägg tillbaka exempel-låtarna") { store.restoreExamples() }
                            .buttonStyle(QuietButtonStyle())
                            .padding(.vertical, 8)
                    }
                }
            }
            .foregroundStyle(Theme.ivory)
            .navigationTitle("Inställningar")
            .navigationBarTitleDisplayMode(.inline)
            .pianoNavigationBar()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Klar") { dismiss() }.bold()
                }
            }
            .sheet(isPresented: $showBluetooth, onDismiss: { midi.refresh() }) {
                BluetoothMIDIView { showBluetooth = false }
            }
        }
    }

    @ViewBuilder
    private var pianoButtons: some View {
        Button { showBluetooth = true } label: {
            Label("Anslut Bluetooth-piano", systemImage: "dot.radiowaves.left.and.right")
        }
        .buttonStyle(GoldButtonStyle())
        Button { midi.refresh() } label: {
            Label("Sök igen", systemImage: "arrow.clockwise")
        }
        .buttonStyle(QuietButtonStyle())
    }

    private func label(for output: SoundOutput) -> String {
        output == .device ? DeviceName.definite : output.label
    }

    private func testSound() {
        let notes = [60, 64, 67, 72]
        let sendToPiano = midi.canSend && settings.soundOutput != .device
        let onDevice = !sendToPiano || settings.soundOutput == .both
        let midi = midi
        Task { @MainActor in
            for n in notes {
                if sendToPiano { midi.sendNoteOn(n, velocity: 90) }
                if onDevice { SoundEngine.shared.noteOn(n, velocity: 90) }
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            try? await Task.sleep(nanoseconds: 500_000_000)
            for n in notes {
                if sendToPiano { midi.sendNoteOff(n) }
                SoundEngine.shared.noteOff(n)
            }
        }
    }
}

/// Rubrik till vänster och en menyväljare till höger.
struct LabeledPicker<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder var picker: Content

    var body: some View {
        HStack {
            Text(title)
            Spacer(minLength: 8)
            picker
                .labelsHidden()
                .pickerStyle(.menu)
        }
    }
}

/// Rubrik och värde ovanför ett reglage.
struct SliderRow<Content: View>: View {
    let title: LocalizedStringKey
    let value: LocalizedStringKey
    @ViewBuilder var slider: Content

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(value)
                    .monospacedDigit()
                    .foregroundStyle(Theme.muted)
            }
            slider
        }
        .padding(.top, 8)
    }
}
