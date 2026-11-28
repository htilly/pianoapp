import SwiftUI
import QuartzCore

/// Laddar låten och visar övningsskärmen (eller ett fel).
@MainActor
struct PracticeContainer: View {
    let stored: StoredSong
    @Environment(SongStore.self) private var store
    @Environment(MIDIManager.self) private var midi
    @Environment(AppSettings.self) private var settings

    var body: some View {
        if let song = try? store.song(for: stored), !song.notes.isEmpty {
            PracticeView(stored: stored, song: song, midi: midi, settings: settings, store: store)
        } else {
            ContentUnavailableView("Låten gick inte att öppna", systemImage: "exclamationmark.triangle",
                                   description: Text("Noterna gick inte att läsa, eller alla spår är tysta. Ändra händerna eller lägg till låten igen."))
                .background(Theme.page.ignoresSafeArea())
        }
    }
}

@MainActor
struct PracticeView: View {
    @State private var controller: PracticeController
    private let settings: AppSettings
    private let midi: MIDIManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var hideRotateHint = false
    @GestureState private var isDraggingNotes = false
    /// Var i noterna (tick) en spolning i notsystemet började.
    @State private var scoreDragAnchor: Double?

    /// iPhone (eller smalt iPad-fönster): kompakt layout.
    private var isCompact: Bool { hSize == .compact || vSize == .compact }
    /// Stående iPhone.
    private var isPortraitPhone: Bool { hSize == .compact && vSize == .regular }

    init(stored: StoredSong, song: Song, midi: MIDIManager, settings: AppSettings, store: SongStore) {
        let c = PracticeController(stored: stored, song: song, midi: midi, settings: settings)
        c.onFinished = { [weak store] score in store?.recordResult(songID: stored.id, score: score) }
        _controller = State(initialValue: c)
        self.settings = settings
        self.midi = midi
    }

    private var song: Song { controller.song }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if isPortraitPhone {
                    portraitControls
                } else if isCompact {
                    landscapeControls
                } else {
                    regularControls
                }
            }
            .padding(.horizontal, isCompact ? 10 : 18)
            .padding(.top, isCompact ? 4 : 10)
            .padding(.bottom, isCompact ? 2 : 6)

            if isPortraitPhone && !hideRotateHint {
                rotateHint
            }

            GeometryReader { geo in
                let range = KeyboardLayout.range(for: song, width: geo.size.width)
                let layout = KeyboardLayout(lowest: range.0, highest: range.1, width: geo.size.width)
                let keyboardHeight = min(220, max(isCompact ? 80 : 120, geo.size.height * 0.28))
                let lit = highlights
                let available = geo.size.height - keyboardHeight
                VStack(spacing: 0) {
                    switch effectiveDisplay(available: available) {
                    case .notes:
                        ZStack(alignment: .bottom) {
                            scoreView(height: available)
                            statusOverlay.padding(.bottom, 12)
                        }
                        .frame(height: available)
                    case .both:
                        let scoreHeight = scoreHeight(available: available)
                        scoreView(height: scoreHeight)
                            .frame(height: scoreHeight)
                        fallingNotes(layout: layout, lit: lit)
                    case .falling:
                        fallingNotes(layout: layout, lit: lit)
                    }
                    KeyboardView(
                        layout: layout,
                        highlights: lit,
                        held: controller.heldKeys,
                        naming: settings.noteNaming,
                        showLabels: settings.showKeyLabels,
                        pulse: pulse,
                        onDown: { controller.keyDown($0, fromTouch: true) },
                        onUp: { controller.keyUp($0, fromTouch: true) }
                    )
                    .frame(height: keyboardHeight)
                }
            }
        }
        .background(Theme.inkDeep.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .overlay {
            if controller.showResult {
                ResultView(
                    score: controller.score,
                    title: song.title,
                    speed: controller.config.speed,
                    onAgain: { controller.restart() },
                    onSlower: {
                        controller.updateConfig { $0.speed = max(0.25, (($0.speed - 0.1) * 20).rounded() / 20) }
                        controller.restart()
                    },
                    onDone: {
                        controller.restart()
                        dismiss()
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: controller.showResult)
        .alert(micAlertTitle, isPresented: micAlertBinding) {
            Button("OK", role: .cancel) { controller.mic.stop() }
        } message: {
            Text(micAlertMessage)
        }
        .onAppear { controller.attach() }
        .onDisappear { controller.detach() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { controller.pauseForBackground() }
        }
        .onChange(of: isDraggingNotes) { _, dragging in
            if !dragging {
                scoreDragAnchor = nil
                controller.endScrub()
            }
        }
    }

    // MARK: - Mikrofon

    /// Lyssna på ett vanligt piano med mikrofonen (när man inte har MIDI).
    private func micChip(height: CGFloat) -> some View {
        ToggleChip(title: "Lyssna med mikrofon", systemImage: "mic.fill", isOn: micBinding, iconOnly: true, height: height)
    }

    private var micBinding: Binding<Bool> {
        Binding(get: { controller.mic.isOn }, set: { _ in controller.toggleMic() })
    }

    private var micAlertBinding: Binding<Bool> {
        Binding(
            get: {
                switch controller.mic.state {
                case .denied, .failed: return true
                default: return false
                }
            },
            set: { _ in }
        )
    }

    private var micAlertTitle: LocalizedStringKey {
        controller.mic.state == .denied ? "Mikrofonen är avstängd" : "Kunde inte lyssna"
    }

    private var micAlertMessage: String {
        switch controller.mic.state {
        case .denied:
            return String(localized: "Tillåt mikrofonen för appen under Inställningar > Integritet och säkerhet > Mikrofon om du vill att appen ska lyssna på pianot. Du kan alltid använda skärmklaviaturen eller ett MIDI-piano i stället.")
        case let .failed(message):
            return message
        default:
            return ""
        }
    }

    // MARK: - Noter

    /// Minsta plats som de fallande noterna behöver bredvid notsystemet.
    private static let minimumFallingHeight: CGFloat = 110

    /// Får inte båda plats (liggande iPhone) visas de fallande noterna.
    /// Bara noter går då fortfarande att välja i menyn.
    private func effectiveDisplay(available: CGFloat) -> ScoreDisplay {
        guard settings.scoreDisplay == .both else { return settings.scoreDisplay }
        let needed = ScoreMetrics.minimumHeight(staves: controller.notation.clefs.count) + Self.minimumFallingHeight
        return available >= needed ? .both : .falling
    }

    private func scoreHeight(available: CGFloat) -> CGFloat {
        let staves = controller.notation.clefs.count
        let comfortable = ScoreMetrics.unitsTall(staves: staves) * 11
        return max(ScoreMetrics.minimumHeight(staves: staves),
                   min(comfortable, available - Self.minimumFallingHeight, available * 0.6))
    }

    private func fallingNotes(layout: KeyboardLayout, lit: [Int: Color]) -> some View {
        ZStack(alignment: .top) {
            FallingNotesView(
                song: song,
                layout: layout,
                time: controller.time,
                results: controller.results,
                targets: controller.targets,
                pixelsPerSecond: settings.fallSpeed,
                naming: settings.noteNaming,
                showNames: settings.showNoteNames,
                loop: controller.config.loop,
                loopStartCandidate: controller.loopStartCandidate,
                isWaiting: controller.isWaiting,
                dimOtherNotes: controller.config.mode != .listen,
                litKeys: litKeys(highlights: lit)
            )
            .contentShape(Rectangle())
            .gesture(notesScrubGesture)
            NoteBurstView(
                bursts: controller.noteBursts,
                layout: layout,
                naming: settings.noteNaming
            )
            statusOverlay
        }
    }

    private func scoreView(height: CGFloat) -> some View {
        ScoreView(
            notation: controller.notation,
            time: controller.time,
            results: controller.results,
            targets: controller.targets,
            held: controller.heldKeys,
            naming: settings.noteNaming,
            showNames: settings.showNoteNames,
            loop: controller.config.loop,
            loopStartCandidate: controller.loopStartCandidate,
            isWaiting: controller.isWaiting,
            isListening: controller.config.mode == .listen
        )
        .contentShape(Rectangle())
        .gesture(scoreScrubGesture(height: height))
    }

    /// Noterna följer fingret i sidled: dra åt höger för att spola tillbaka.
    private func scoreScrubGesture(height: CGFloat) -> some Gesture {
        let notation = controller.notation
        let perTick = ScoreMetrics(notation: notation, height: height).pointsPerTick
        return DragGesture(minimumDistance: 10)
            .updating($isDraggingNotes) { _, state, _ in state = true }
            .onChanged { value in
                let anchor = scoreDragAnchor ?? max(0, notation.tick(atTime: controller.time))
                scoreDragAnchor = anchor
                controller.scrub(to: notation.time(atTick: anchor - Double(value.translation.width / perTick)))
            }
    }

    /// Välj om noterna, de fallande noterna eller båda ska visas.
    private func displayMenu(showTitle: Bool, height: CGFloat) -> some View {
        Menu {
            Picker("Visa", selection: Binding(
                get: { settings.scoreDisplay },
                set: { settings.scoreDisplay = $0 }
            )) {
                ForEach(ScoreDisplay.allCases) { d in
                    Label(d.label, systemImage: d.systemImage).tag(d)
                }
            }
        } label: {
            ChipLabel(title: showTitle ? "Visa" : nil, systemImage: settings.scoreDisplay.systemImage, height: height)
        }
        .accessibilityLabel("Visa")
        .accessibilityValue(settings.scoreDisplay.label)
    }

    // MARK: - Spola

    /// Noterna följer fingret: dra uppåt för att spola tillbaka.
    /// GestureState nollställs även om gesten avbryts, så att låten alltid fortsätter.
    private var notesScrubGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .updating($isDraggingNotes) { _, state, _ in state = true }
            .onChanged { value in
                controller.scrub(by: value.translation.height / settings.fallSpeed)
            }
    }

    // MARK: - Ljus

    /// Mjuk puls för tangenterna som ska spelas. Vyn ritas om varje bildruta under övningen.
    private var pulse: Double {
        if reduceMotion { return 1 }
        return 0.5 + 0.5 * sin(CACurrentMediaTime() * 5)
    }

    private var highlights: [Int: Color] {
        var out: [Int: Color] = [:]
        for i in controller.highlighted where i < song.notes.count {
            let n = song.notes[i]
            let isTarget = controller.config.mode != .listen && controller.config.hands.contains(n.part)
            // Målnoter går före komp om båda lyser på samma tangent.
            if out[n.pitch] == nil || isTarget {
                out[n.pitch] = isTarget || controller.config.mode == .listen
                    ? Palette.color(for: n.part)
                    : Palette.accompaniment.opacity(0.6)
            }
        }
        return out
    }

    /// Färgen på skenet ovanför varje tangent: det man trycker på går före det som ska spelas.
    private func litKeys(highlights: [Int: Color]) -> [Int: Color] {
        var out = highlights
        for (pitch, ok) in controller.heldKeys {
            out[pitch] = ok ? Palette.correct : Palette.wrong
        }
        return out
    }

    // MARK: - Kontroller: iPad

    private var regularControls: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                backButton(diameter: 44)
                playButton(diameter: 56)
                restartButton(diameter: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text(song.title)
                        .font(.system(.title3, design: .rounded, weight: .heavy))
                        .foregroundStyle(Theme.ivory)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(modeHint)
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
                .padding(.leading, 4)
                Spacer(minLength: 8)
                ScoreBadge(score: controller.score, mode: controller.config.mode)
                MIDIStatusBadge()
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    modePicker
                    handPicker
                    Spacer(minLength: 4)
                    tempoControl
                    toggles
                }
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        modePicker
                        Spacer(minLength: 4)
                        toggles
                    }
                    HStack(spacing: 12) {
                        handPicker
                        Spacer(minLength: 4)
                        tempoControl
                    }
                }
            }

            TimelineBar(controller: controller)
        }
    }

    private var modePicker: some View {
        PillPicker(
            label: "Läge",
            items: PracticeMode.allCases.map { .init(value: $0, title: $0.label, systemImage: icon(for: $0)) },
            selection: modeBinding
        )
    }

    private var handPicker: some View {
        let parts = controller.availableParts
        var items: [PillPicker<String>.Item] = []
        if parts.contains(.left) { items.append(.init(value: "left", title: String(localized: "Vänster"), dot: Palette.left)) }
        if parts.contains(.left) && parts.contains(.right) { items.append(.init(value: "both", title: String(localized: "Båda"))) }
        if parts.contains(.right) { items.append(.init(value: "right", title: String(localized: "Höger"), dot: Palette.right)) }
        return PillPicker(label: "Hand", items: items, selection: handBinding)
            .disabled(controller.config.mode == .listen || parts.count < 2)
    }

    private var tempoControl: some View {
        HStack(spacing: 8) {
            Image(systemName: "tortoise.fill").foregroundStyle(Theme.muted)
            PianoSlider(label: "Tempo", value: speedBinding, range: 0.25...1.5,
                        valueText: "\(speedPercent) procent")
                .frame(width: 150)
            Image(systemName: "hare.fill").foregroundStyle(Theme.muted)
            Text("\(speedPercent) %")
                .font(.system(.subheadline, design: .rounded, weight: .bold).monospacedDigit())
                .foregroundStyle(Theme.ivory)
                .lineLimit(1)
                .fixedSize()
                .frame(width: 58, alignment: .trailing)
        }
    }

    private var toggles: some View {
        HStack(spacing: 8) {
            displayMenu(showTitle: true, height: 44)
            ToggleChip(title: "Metronom", systemImage: "metronome.fill", isOn: metronomeBinding, iconOnly: true)
            micChip(height: 44)
            if controller.config.mode != .listen && !otherParts.isEmpty {
                ToggleChip(title: "Komp: appen spelar andra handen", systemImage: "music.note.list",
                           isOn: accompanimentBinding, iconOnly: true)
            }
            Button {
                controller.loopButtonTapped()
            } label: {
                ChipLabel(title: loopLabel, systemImage: "repeat", active: loopActive)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Kontroller: iPhone

    /// Liggande: allt på en rad, så att klaviaturen får plats.
    private var landscapeControls: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                backButton(diameter: 40)
                playButton(diameter: 44)
                restartButton(diameter: 40)
                compactChips
                ScoreBadge(score: controller.score, mode: controller.config.mode, compact: true)
            }
            TimelineBar(controller: controller, compact: true)
        }
    }

    /// Stående: titel och poäng överst, kontrollerna under.
    private var portraitControls: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                backButton(diameter: 44)
                Text(song.title)
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                    .foregroundStyle(Theme.ivory)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                ScoreBadge(score: controller.score, mode: controller.config.mode, compact: true)
            }
            HStack(spacing: 8) {
                playButton(diameter: 52)
                restartButton(diameter: 44)
                compactChips
            }
            TimelineBar(controller: controller, compact: true)
        }
    }

    private var compactChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                Menu {
                    Picker("Läge", selection: modeBinding) {
                        ForEach(PracticeMode.allCases, id: \.self) { m in
                            Label(m.label, systemImage: icon(for: m)).tag(m)
                        }
                    }
                } label: {
                    ChipLabel(title: modeShortLabel, systemImage: icon(for: controller.config.mode), height: 40)
                }

                if controller.config.mode != .listen && controller.availableParts.count > 1 {
                    Menu {
                        Picker("Hand", selection: handBinding) {
                            Text("Vänster hand").tag("left")
                            Text("Båda händerna").tag("both")
                            Text("Höger hand").tag("right")
                        }
                    } label: {
                        ChipLabel(title: handShortLabel, systemImage: "hand.raised.fill", height: 40)
                    }
                }

                Menu {
                    Picker("Tempo", selection: speedBinding) {
                        ForEach([0.25, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5], id: \.self) { v in
                            Text("\(Int(v * 100)) %").tag(v)
                        }
                    }
                } label: {
                    ChipLabel(title: "\(speedPercent) %", systemImage: "speedometer", height: 40)
                }

                displayMenu(showTitle: false, height: 40)

                ToggleChip(title: "Metronom", systemImage: "metronome.fill", isOn: metronomeBinding, iconOnly: true, height: 40)

                micChip(height: 40)

                if controller.config.mode != .listen && !otherParts.isEmpty {
                    ToggleChip(title: "Komp: appen spelar andra handen", systemImage: "music.note.list",
                               isOn: accompanimentBinding, iconOnly: true, height: 40)
                }

                Button {
                    controller.loopButtonTapped()
                } label: {
                    // Utan aktiv loop räcker symbolen; texten visar nästa steg när man väljer loop.
                    ChipLabel(title: loopActive ? loopLabel : nil, systemImage: "repeat", active: loopActive, height: 40)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(loopLabel)
            }
            .padding(.trailing, 14)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        // Tonar ut högerkanten: visar att raden går att dra i sidled.
        .mask {
            HStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 14)
            }
        }
    }

    // MARK: - Knappar

    private func backButton(diameter: CGFloat) -> some View {
        Button { dismiss() } label: { Image(systemName: "chevron.left") }
            .buttonStyle(RoundButtonStyle(diameter: diameter))
            .accessibilityLabel("Tillbaka till låtarna")
    }

    private func playButton(diameter: CGFloat) -> some View {
        Button {
            controller.togglePlay()
        } label: {
            Image(systemName: controller.isRunning ? "pause.fill" : "play.fill")
        }
        .buttonStyle(RoundButtonStyle(diameter: diameter, prominent: true))
        .keyboardShortcut(.space, modifiers: [])
        .accessibilityLabel(controller.isRunning ? "Pausa" : "Spela")
    }

    private func restartButton(diameter: CGFloat) -> some View {
        Button { controller.restart() } label: { Image(systemName: "backward.end.fill") }
            .buttonStyle(RoundButtonStyle(diameter: diameter))
            .accessibilityLabel("Börja om från början")
    }

    private var rotateHint: some View {
        HStack(spacing: 8) {
            Image(systemName: "rotate.right")
            Text("Vrid telefonen för större tangenter")
                .font(.system(.footnote, design: .rounded, weight: .medium))
            Spacer()
            Button { hideRotateHint = true } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Stäng tipset")
        }
        .foregroundStyle(Theme.gold)
        .padding(.leading, 14)
        .padding(.trailing, 4)
        .background(Theme.surface)
    }

    // MARK: - Texter och symboler

    private func icon(for mode: PracticeMode) -> String {
        switch mode {
        case .listen: return "ear.fill"
        case .wait: return "hourglass"
        case .playAlong: return "music.note"
        }
    }

    private var modeShortLabel: LocalizedStringKey {
        switch controller.config.mode {
        case .listen: return "Lyssna"
        case .wait: return "Vänta"
        case .playAlong: return "Spela med"
        }
    }

    private var handShortLabel: LocalizedStringKey {
        switch handKey(controller.config.hands) {
        case "right": return "Höger"
        case "left": return "Vänster"
        default: return "Båda"
        }
    }

    private var speedPercent: Int { Int((controller.config.speed * 100).rounded()) }

    private var loopActive: Bool {
        controller.config.loop != nil || controller.loopStartCandidate != nil
    }

    private var loopLabel: LocalizedStringKey {
        if controller.config.loop != nil { return "Sluta loopa" }
        if controller.loopStartCandidate != nil { return "Sätt slut" }
        return "Loopa"
    }

    private var modeHint: LocalizedStringKey {
        switch controller.config.mode {
        case .wait: return "Låten väntar på dig vid varje ton. Ta den tid du behöver."
        case .playAlong: return "Låten går i jämn takt. Träffa när noten når linjen."
        case .listen: return "Lyssna och titta på hur låten ska låta."
        }
    }

    // MARK: - Bindningar

    private var modeBinding: Binding<PracticeMode> {
        Binding(get: { controller.config.mode }, set: { m in controller.updateConfig { $0.mode = m } })
    }

    private var handBinding: Binding<String> {
        Binding(
            get: { handKey(controller.config.hands) },
            set: { key in
                controller.updateConfig { c in
                    switch key {
                    case "right": c.hands = [.right]
                    case "left": c.hands = [.left]
                    default: c.hands = [.right, .left]
                    }
                }
            }
        )
    }

    private var speedBinding: Binding<Double> {
        Binding(get: { controller.config.speed }, set: { v in controller.updateConfig { $0.speed = (v * 20).rounded() / 20 } })
    }

    private var metronomeBinding: Binding<Bool> {
        Binding(get: { controller.config.metronome }, set: { v in controller.updateConfig { $0.metronome = v } })
    }

    private var accompanimentBinding: Binding<Bool> {
        Binding(get: { controller.config.accompaniment }, set: { v in controller.updateConfig { $0.accompaniment = v } })
    }

    private var otherParts: Set<Part> {
        Set(song.notes.map(\.part)).subtracting(controller.config.hands)
    }

    private func handKey(_ hands: Set<Part>) -> String {
        if hands == [.right] { return "right" }
        if hands == [.left] { return "left" }
        return "both"
    }

    // MARK: - Meddelanden över noterna

    @ViewBuilder
    private var statusOverlay: some View {
        VStack(spacing: 8) {
            if !controller.isRunning && !controller.isFinished && !controller.isScrubbing && controller.time <= 0.01 {
                VStack(spacing: 6) {
                    Text(controller.config.mode == .wait ? "Tryck på en lysande tangent för att börja" : "Tryck på spela för att börja")
                        .font(.system(isCompact ? .headline : .title2, design: .rounded, weight: .heavy))
                        .foregroundStyle(Theme.ivory)
                    if isCompact {
                        Text(modeHint)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(Theme.muted)
                    }
                    if !midi.isConnected {
                        Text("Inget piano anslutet. Spela på skärmen, eller anslut pianot under Inställningar på startsidan.")
                            .font(.system(.footnote, design: .rounded, weight: .medium))
                            .foregroundStyle(Theme.gold)
                    }
                }
                .multilineTextAlignment(.center)
                .padding(isCompact ? 12 : 18)
                .background(Theme.ink.opacity(0.92), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
                .padding(.horizontal, 14)
                .padding(.top, isCompact ? 10 : 36)
            } else if controller.isWaiting && controller.config.mode == .wait {
                Text("Spela de lysande tangenterna")
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.onGold)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(Theme.goldGradient, in: Capsule())
                    .padding(.top, 12)
            } else if controller.time < 0 {
                Text("\(Int(ceil(-controller.time / song.firstBeatInterval)))")
                    .font(.system(size: isCompact ? 56 : 96, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.gold)
                    .monospacedDigit()
                    .padding(.top, isCompact ? 8 : 36)
            }
            if controller.score.streak >= 10 && controller.config.mode != .listen {
                Label("\(controller.score.streak) i rad", systemImage: "flame.fill")
                    .font(.system(.subheadline, design: .rounded, weight: .heavy).monospacedDigit())
                    .foregroundStyle(Theme.ivory)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Palette.left.opacity(0.9), in: Capsule())
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Tidslinje

/// Visar och flyttar positionen i låten. Tryck eller dra var som helst på
/// stapeln, även medan låten spelar.
@MainActor
private struct TimelineBar: View {
    let controller: PracticeController
    var compact = false
    @GestureState private var isDragging = false

    private var duration: Double { max(0.1, controller.song.duration) }
    private var position: Double { min(duration, max(0, controller.time)) }

    var body: some View {
        HStack(spacing: 10) {
            if !compact { timeLabel(position) }
            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let x = { (t: Double) in CGFloat(t / duration) * width }
                let knob: CGFloat = isDragging ? 22 : 16
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surfaceRaised).frame(height: 6)
                    Capsule().fill(Theme.goldGradient).frame(width: x(position), height: 6)
                    if let loop = controller.config.loop {
                        Rectangle()
                            .fill(Theme.ivory.opacity(0.55))
                            .frame(width: max(2, x(loop.upperBound) - x(loop.lowerBound)), height: 6)
                            .offset(x: x(loop.lowerBound))
                    }
                    Circle()
                        .fill(Theme.ivory)
                        .frame(width: knob, height: knob)
                        .offset(x: x(position) - knob / 2)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .updating($isDragging) { _, state, _ in state = true }
                        .onChanged { value in
                            controller.scrub(to: Double(value.location.x / width) * duration)
                        }
                )
            }
            .frame(height: compact ? 20 : 26)
            .accessibilityElement()
            .accessibilityLabel("Position i låten")
            .accessibilityValue(format(position))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: controller.seek(to: position + 5)
                case .decrement: controller.seek(to: position - 5)
                @unknown default: break
                }
            }
            if !compact { timeLabel(duration) }
        }
        .onChange(of: isDragging) { _, dragging in
            if !dragging { controller.endScrub() }
        }
    }

    private func timeLabel(_ t: Double) -> some View {
        Text(format(t))
            .font(.system(.caption, design: .rounded, weight: .medium).monospacedDigit())
            .foregroundStyle(Theme.muted)
    }

    private func format(_ t: Double) -> String {
        let s = Int(t)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// MARK: - Poäng

/// Stjärnor och poäng under spelet.
struct ScoreBadge: View {
    let score: Score
    let mode: PracticeMode
    var compact = false

    var body: some View {
        if mode != .listen {
            HStack(spacing: compact ? 7 : 12) {
                StarsView(stars: score.stars, size: compact ? 12 : 17)
                count(score.hits, "checkmark", Palette.correct, label: "\(score.hits) rätt")
                if mode == .playAlong && !compact {
                    count(score.misses, "circle.dashed", Theme.muted, label: "\(score.misses) missade")
                }
                count(score.wrong, "xmark", Palette.wrong, label: "\(score.wrong) fel")
            }
            .font(.system(compact ? .caption : .headline, design: .rounded, weight: .bold).monospacedDigit())
            .padding(.horizontal, compact ? 10 : 14)
            .frame(minHeight: compact ? 36 : 44)
            .background(Theme.surface, in: Capsule())
            .fixedSize()
        }
    }

    private func count(_ n: Int, _ icon: String, _ color: Color, label: LocalizedStringKey) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: compact ? 10 : 13, weight: .heavy))
            Text("\(n)")
        }
        .foregroundStyle(color)
        .accessibilityElement()
        .accessibilityLabel(label)
    }
}
