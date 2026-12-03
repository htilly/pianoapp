import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct ImportView: View {
    @Environment(SongStore.self) private var store
    @Environment(MIDIManager.self) private var midi
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var text = ""
    @State private var imported: [ImportedSong] = []
    @State private var title = ""
    @State private var assignment = HandAssignment()
    @State private var error: String?
    @State private var showFilePicker = false
    @State private var showHelp = false
    /// En länk hämtas just nu.
    @State private var isLoading = false
    @State private var loadTask: Task<Void, Never>?
    @State private var showLinkPrompt = false
    @State private var linkText = ""
    /// Spelar upp låten innan den sparas.
    @State private var player = SongPreviewPlayer()
    @Environment(\.horizontalSizeClass) private var hSize

    private var fileTypes: [UTType] {
        var t: [UTType] = [.midi, .plainText, .text]
        if let abc = UTType(filenameExtension: "abc") { t.append(abc) }
        if let mid = UTType(filenameExtension: "mid") { t.append(mid) }
        return t
    }

    private var hasText: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Texten är en länk till en fil, som hämtas i stället för att tolkas.
    private var isLink: Bool {
        SongImporter.downloadURL(in: text) != nil
    }

    var body: some View {
        NavigationStack {
            PanelPage {
                if imported.isEmpty {
                    inputSection
                } else {
                    previewSection
                }
                if let error {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text(error).fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.system(.callout, design: .rounded, weight: .medium))
                    .foregroundStyle(Palette.wrong)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.wrong.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                PanelGroup {
                    PanelRow(divider: false) {
                        DisclosureGroup("Så skriver du ABC-noter", isExpanded: $showHelp) {
                            Text(Self.helpText)
                                .font(.system(.footnote, design: .monospaced))
                                .foregroundStyle(Theme.muted)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        }
                    }
                }
            }
            .foregroundStyle(Theme.ivory)
            .navigationTitle("Lägg till låt")
            .navigationBarTitleDisplayMode(.inline)
            .pianoNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if !imported.isEmpty {
                        Button(imported.count > 1 ? "Spara alla (\(imported.count))" : "Spara") { save() }
                            .bold()
                    }
                }
            }
            .fileImporter(isPresented: $showFilePicker, allowedContentTypes: fileTypes) { result in
                handleFile(result)
            }
            .alert("Hämta från länk", isPresented: $showLinkPrompt) {
                TextField(text: $linkText, prompt: Text(verbatim: "https://")) { Text("Länk") }
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Hämta låten") { downloadLink() }
                Button("Avbryt", role: .cancel) {}
            } message: {
                Text("Klistra in länken till en MIDI- eller ABC-fil.")
            }
            .onChange(of: scenePhase) { _, phase in
                // Tonerna ska inte klinga kvar när appen lämnar förgrunden.
                if phase != .active { player.stop() }
            }
            .onDisappear {
                loadTask?.cancel()
                player.stop()
            }
        }
    }

    // MARK: - Delar

    private var inputSection: some View {
        PanelGroup(
            title: "Noter",
            footer: "Gratis ABC-låtar finns till exempel på abcnotation.com. MIDI-filer kan laddas ner från musescore.com eller bitmidi.com. Du kan också be en AI-assistent skriva en låt i ABC-notation."
        ) {
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Klistra in ABC-noter här\n\nX:1\nT:Min låt\nM:4/4\nL:1/4\nK:C\nC D E F | G2 G2 |]\n\neller en länk till en MIDI- eller ABC-fil.")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(Theme.muted.opacity(0.6))
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $text)
                    .font(.system(.body, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .frame(minHeight: hSize == .compact ? 200 : 280)
            }
            .padding(10)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { importButtons(spacer: true) }
                VStack(alignment: .leading, spacing: 10) { importButtons(spacer: false) }
            }
            .padding(12)
        }
    }

    @ViewBuilder
    private func importButtons(spacer: Bool) -> some View {
        // Apples egen knapp: den läser urklipp utan att iOS frågar om lov varje gång.
        PasteButton(payloadType: String.self) { strings in
            guard let s = strings.first else { return }
            DispatchQueue.main.async {
                text = s
                parseText()
            }
        }
        .labelStyle(.titleAndIcon)
        .buttonBorderShape(.capsule)
        .tint(Theme.surfaceRaised)
        .disabled(isLoading)

        Button {
            showFilePicker = true
        } label: {
            Label("Välj fil", systemImage: "folder")
        }
        .buttonStyle(QuietButtonStyle())
        .disabled(isLoading)

        Button {
            linkText = ""
            showLinkPrompt = true
        } label: {
            Label("Hämta från länk", systemImage: "link")
        }
        .buttonStyle(QuietButtonStyle())
        .disabled(isLoading)

        if spacer { Spacer() }

        Button {
            parseText()
        } label: {
            if isLoading {
                HStack(spacing: 8) {
                    ProgressView().tint(Theme.onGold)
                    Text("Hämtar låten")
                }
            } else {
                isLink ? Text("Hämta låten") : Text("Läs in noterna")
            }
        }
        .buttonStyle(GoldButtonStyle())
        .disabled(!hasText || isLoading)
    }

    @ViewBuilder
    private var previewSection: some View {
        if imported.count > 1 {
            PanelGroup(title: "Hittade \(imported.count) låtar") {
                ForEach(Array(imported.enumerated()), id: \.offset) { i, item in
                    PanelRow(divider: i < imported.count - 1) {
                        HStack(spacing: 12) {
                            Button {
                                player.toggle(item.song, id: i, midi: midi, settings: settings)
                            } label: {
                                Image(systemName: player.playingID == i ? "stop.fill" : "play.fill")
                            }
                            .buttonStyle(RoundButtonStyle())
                            .accessibilityLabel(player.playingID == i ? Text("Stoppa") : Text("Lyssna på \(item.song.title)"))
                            Text(item.song.title)
                            Spacer()
                            Text("\(item.song.notes.count) toner").foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
        } else if let first = imported.first {
            PianoRollCover(song: HandAssigner.apply(assignment, to: first.song), window: 14)
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            listenRow(HandAssigner.apply(assignment, to: first.song))
            PanelGroup(title: "Låt") {
                PanelRow {
                    TextField("Namn", text: $title)
                        .font(.system(.headline, design: .rounded))
                }
                factRow("Format", first.format == .midi ? "MIDI" : "ABC")
                factRow("Antal toner", "\(first.song.notes.count)")
                factRow("Längd", String(format: "%d:%02d", Int(first.song.duration) / 60, Int(first.song.duration) % 60))
                factRow("Tempo", String(localized: "\(Int(first.song.tempoMap.initialBPM.rounded())) slag/min"), divider: false)
            }
            HandEditor(song: first.song, assignment: $assignment)
        }
        Button("Börja om", role: .destructive) {
            player.stop()
            imported = []
            error = nil
        }
        .buttonStyle(QuietButtonStyle())
    }

    /// Lyssna på låten innan den sparas. Spelar med de händer som är valda, så att tysta spår är tysta.
    private func listenRow(_ song: Song) -> some View {
        let isPlaying = player.playingID == 0
        return HStack(spacing: 14) {
            Button {
                player.toggle(song, midi: midi, settings: settings)
            } label: {
                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
            }
            .buttonStyle(RoundButtonStyle(diameter: 56, prominent: true))
            .accessibilityLabel(isPlaying ? Text("Stoppa") : Text("Lyssna"))
            VStack(alignment: .leading, spacing: 8) {
                (isPlaying ? Text("Spelar låten") : Text("Lyssna på låten innan du sparar"))
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
                PreviewProgress(player: player)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func factRow(_ label: LocalizedStringKey, _ value: String, divider: Bool = true) -> some View {
        PanelRow(divider: divider) {
            HStack {
                Text(label)
                Spacer()
                Text(value).foregroundStyle(Theme.muted).monospacedDigit()
            }
        }
    }

    // MARK: - Logik

    private func parseText() {
        error = nil
        if let url = SongImporter.downloadURL(in: text) {
            download(url)
            return
        }
        do {
            setImported(try SongImporter.importText(text))
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Länken som skrevs i rutan Hämta från länk. Saknas http:// eller https:// provas https.
    private func downloadLink() {
        error = nil
        let link = linkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !link.isEmpty else { return }
        guard let url = SongImporter.downloadURL(in: link.contains("://") ? link : "https://" + link) else {
            error = String(localized: "Det där är ingen länk. En länk börjar med http:// eller https://.")
            return
        }
        download(url)
    }

    private func download(_ url: URL) {
        loadTask?.cancel()
        isLoading = true
        loadTask = Task {
            do {
                let songs = try await SongDownloader.download(url)
                if !Task.isCancelled { setImported(songs) }
            } catch is CancellationError {
                // Arket stängdes medan låten hämtades.
            } catch {
                self.error = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func handleFile(_ result: Result<URL, Error>) {
        error = nil
        switch result {
        case .failure(let e):
            error = e.localizedDescription
        case .success(let url):
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                setImported(try SongImporter.importFile(data: data, fileName: url.lastPathComponent))
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func setImported(_ songs: [ImportedSong]) {
        imported = songs
        if let first = songs.first {
            title = first.song.title
            assignment = HandAssigner.automatic(for: first.song)
        }
    }

    private func save() {
        player.stop()
        if imported.count == 1, let first = imported.first {
            store.add(first, title: title, assignment: assignment)
        } else {
            for item in imported { store.add(item) }
        }
        dismiss()
    }

    static var helpText: String {
        String(localized: """
        ABC är ett enkelt sätt att skriva noter med vanliga bokstäver.

        Huvud (överst):
          X:1            låtens nummer
          T:Blinka lilla titel
          M:4/4          taktart
          L:1/4          grundlängd (1/4 = fjärdedel)
          Q:1/4=90       tempo
          K:C            tonart (G, F, Dm, Bb …)

        Noter:
          C D E F G A B  = mitt-C och uppåt
          c d e … b      = en oktav högre
          C, D,          = en oktav lägre (komma)
          c'             = två oktaver högre
          ^F  _B  =F     = kors, b, återställt
          C2  C/2  C3/2  = dubbelt så lång, halv, en och en halv
          z              = paus
          [CEG]          = ackord
          C-C            = bindebåge
          |  |:  :|      = taktstreck och repris
          [1 … :|[2 …    = 1:a och 2:a slut

        Två händer – skriv två stämmor:
          V:1
          V:2 clef=bass
          [V:1] E E F G | G F E D |
          [V:2] C,4     | G,,4    |

        Stämma 1 blir höger hand och stämma 2 (basklav) vänster hand. Det går att ändra när låten läses in.
        """)
    }
}

/// Visar hur långt förhandslyssningen har kommit. Egen vy, så att bara den ritas om medan låten spelas.
private struct PreviewProgress: View {
    let player: SongPreviewPlayer

    var body: some View {
        ProgressView(value: player.progress)
            .tint(Theme.gold)
            .accessibilityHidden(true)
    }
}

/// Välj vilken hand varje spår/stämma ska spelas med.
struct HandEditor: View {
    let song: Song
    @Binding var assignment: HandAssignment
    @Environment(AppSettings.self) private var settings

    private var showsSplit: Bool {
        song.tracks.contains { assignment.role(for: $0.id) == .split }
    }

    var body: some View {
        PanelGroup(
            title: "Händer",
            footer: "Höger hand visas i blått och vänster hand i orange. Dela låter toner under delningspunkten spelas med vänster hand. Komp spelas av appen."
        ) {
            ForEach(song.tracks) { track in
                PanelRow {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Bundle.main.localizedString(forKey: track.name, value: track.name, table: nil))
                            Text("\(track.noteCount) toner, \(settings.noteNaming.name(for: track.lowestPitch, withOctave: true))–\(settings.noteNaming.name(for: track.highestPitch, withOctave: true))")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 8)
                        Picker(track.name, selection: Binding(
                            get: { assignment.role(for: track.id) },
                            set: { assignment.roles[track.id] = $0 }
                        )) {
                            ForEach(TrackRole.allCases, id: \.self) { r in Text(r.label).tag(r) }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                    .padding(.vertical, 4)
                }
            }
            if showsSplit {
                PanelRow {
                    Stepper(value: $assignment.splitPitch, in: 0...128) {
                        HStack {
                            Text("Delningspunkt")
                            Spacer()
                            Text(splitLabel).foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
            PanelRow(divider: false) { summary }
        }
    }

    private var splitLabel: String {
        switch assignment.splitPitch {
        case ...0: return String(localized: "allt höger hand")
        case 128...: return String(localized: "allt vänster hand")
        default: return String(localized: "under \(settings.noteNaming.name(for: assignment.splitPitch, withOctave: true))")
        }
    }

    private var summary: some View {
        let applied = HandAssigner.apply(assignment, to: song)
        let r = applied.notes.filter { $0.part == .right }.count
        let l = applied.notes.filter { $0.part == .left }.count
        let a = applied.notes.filter { $0.part == .accompaniment }.count
        return HStack(spacing: 16) {
            count("\(r) höger", Palette.right)
            count("\(l) vänster", Palette.left)
            if a > 0 { count("\(a) komp", Palette.accompaniment) }
        }
        .font(.system(.callout, design: .rounded, weight: .medium))
    }

    private func count(_ label: LocalizedStringKey, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(label)
        }
    }
}

/// Ändra händer för en sparad låt.
@MainActor
struct HandEditSheet: View {
    let stored: StoredSong
    @Environment(SongStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var assignment = HandAssignment()
    @State private var base: Song?

    var body: some View {
        NavigationStack {
            PanelPage {
                if let base {
                    PianoRollCover(song: HandAssigner.apply(assignment, to: base), window: 14)
                        .frame(height: 130)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    HandEditor(song: base, assignment: $assignment)
                    Button("Återställ automatiskt val") { assignment = HandAssigner.automatic(for: base) }
                        .buttonStyle(QuietButtonStyle())
                } else {
                    Text("Noterna gick inte att läsa.")
                        .foregroundStyle(Palette.wrong)
                }
            }
            .foregroundStyle(Theme.ivory)
            .navigationTitle(stored.title)
            .navigationBarTitleDisplayMode(.inline)
            .pianoNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Spara") {
                        var s = stored
                        s.assignment = assignment
                        store.update(s)
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                base = try? store.baseSong(for: stored)
                if let base { assignment = stored.assignment ?? HandAssigner.automatic(for: base) }
            }
        }
    }
}
