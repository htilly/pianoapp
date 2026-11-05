import SwiftUI

@MainActor
struct LibraryView: View {
    @Environment(SongStore.self) private var store
    @Environment(AppSettings.self) private var settings

    @State private var showImport = false
    @State private var showSettings = false
    @State private var editing: StoredSong?
    @State private var renaming: StoredSong?
    @State private var printing: StoredSong?
    @State private var newName = ""
    @State private var path: [StoredSong] = []

    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize

    private var narrow: Bool { hSize == .compact }
    private var short: Bool { vSize == .compact }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: narrow ? 150 : 230), spacing: narrow ? 12 : 18)]
    }

    /// Låten som lyfts fram: en påbörjad låt man inte klarat ännu, annars nästa nya.
    private var featured: StoredSong? {
        store.songs.first { $0.timesPlayed > 0 && $0.bestStars < 3 }
            ?? store.songs.first { $0.timesPlayed == 0 }
            ?? store.songs.first
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: narrow ? 20 : 28) {
                    header
                    if let featured {
                        NavigationLink(value: featured) {
                            FeaturedSongCard(song: featured, height: short ? 150 : (narrow ? 200 : 280))
                        }
                        .buttonStyle(CardPressStyle())
                        .overlay(alignment: .topTrailing) { cardActions(featured, showMenu: true) }
                        .contextMenu { songMenu(featured) }
                    }
                    grid
                    Text("Börja gärna med en hand i taget i läget Vänta på mig, och höj tempot när det går bra.")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, narrow ? 16 : 28)
                .padding(.top, narrow ? 8 : 16)
                .padding(.bottom, 28)
                .frame(maxWidth: 1240)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.page.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: StoredSong.self) { song in
                PracticeContainer(stored: song)
            }
            .sheet(isPresented: $showImport) { ImportView().pianoSheet() }
            .sheet(isPresented: $showSettings) { SettingsView().pianoSheet() }
            .sheet(item: $editing) { song in HandEditSheet(stored: song).pianoSheet() }
            .sheet(item: $printing) { song in PrintLettersView(stored: song).pianoSheet() }
            .alert("Byt namn", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Namn", text: $newName)
                Button("Spara") {
                    if var s = renaming, !newName.trimmingCharacters(in: .whitespaces).isEmpty {
                        s.title = newName
                        store.update(s)
                    }
                    renaming = nil
                }
                Button("Avbryt", role: .cancel) { renaming = nil }
            }
        }
    }

    // MARK: - Delar

    private var title: some View {
        Text(settings.playerName.isEmpty ? "Follow The Tune" : "Hej \(settings.playerName)!")
            .font(.system(narrow ? .title : .largeTitle, design: .rounded, weight: .heavy))
            .foregroundStyle(Theme.ivory)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var subtitle: some View {
        Text("Vad vill du spela idag?")
            .font(.system(narrow ? .subheadline : .title3, design: .rounded, weight: .medium))
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    /// På smal skärm får underrubriken en egen rad, så att den inte klipps av knapparna.
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                LogoMark(size: narrow ? 44 : 64)
                    .padding(.trailing, 2)
                if narrow {
                    title
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        title
                        subtitle
                    }
                }
                Spacer(minLength: 8)
                if !narrow { midiBadge }
                Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                    .buttonStyle(RoundButtonStyle())
                    .accessibilityLabel("Inställningar")
                if narrow {
                    Button { showImport = true } label: { Image(systemName: "plus") }
                        .buttonStyle(RoundButtonStyle(prominent: true))
                        .accessibilityLabel("Lägg till låt")
                } else {
                    Button { showImport = true } label: { Label("Lägg till låt", systemImage: "plus") }
                        .buttonStyle(GoldButtonStyle())
                }
            }
            if narrow {
                // Märket står här så att appens namn får plats på raden ovanför.
                HStack(spacing: 8) {
                    subtitle
                    Spacer(minLength: 8)
                    midiBadge
                }
            }
        }
    }

    private var midiBadge: some View {
        Button { showSettings = true } label: { MIDIStatusBadge(compact: narrow) }
            .buttonStyle(.plain)
            .accessibilityHint("Öppnar inställningarna")
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: narrow ? 12 : 18) {
            ForEach(store.songs.filter { $0.id != featured?.id }) { song in
                NavigationLink(value: song) {
                    SongCard(song: song, onMenu: { AnyView(songMenu(song)) })
                }
                .buttonStyle(CardPressStyle())
                .overlay(alignment: .topTrailing) { cardActions(song, showMenu: false) }
                .contextMenu { songMenu(song) }
            }
            Button { showImport = true } label: { AddSongTile() }
                .buttonStyle(CardPressStyle())
        }
    }

    /// Knappar ovanpå omslaget. De ligger utanför kortets länk, så att ett tryck inte öppnar låten.
    private func cardActions(_ song: StoredSong, showMenu: Bool) -> some View {
        HStack(spacing: 0) {
            Button { printing = song } label: { CardActionLabel(systemImage: "printer.fill") }
                .buttonStyle(.plain)
                .accessibilityLabel("Skriv ut \(song.title) som bokstäver")
            if showMenu {
                Menu { songMenu(song) } label: { CardActionLabel(systemImage: "ellipsis") }
                    .accessibilityLabel("Mer för \(song.title)")
            } else {
                // Plats för kortets egen meny.
                Color.clear.frame(width: 44, height: 44).allowsHitTesting(false)
            }
        }
        .padding(showMenu ? 6 : 0)
    }

    @ViewBuilder
    private func songMenu(_ song: StoredSong) -> some View {
        Button { printing = song } label: { Label("Skriv ut bokstäver", systemImage: "printer") }
        Button { editing = song } label: { Label("Ändra händer", systemImage: "hand.raised") }
        Button { newName = song.title; renaming = song } label: { Label("Byt namn", systemImage: "pencil") }
        Button(role: .destructive) { store.delete(song) } label: { Label("Ta bort", systemImage: "trash") }
    }
}

/// Kortet trycks in lite när man rör det.
private struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - Kort

/// Den framlyfta låten: omslaget fyller hela kortet.
struct FeaturedSongCard: View {
    let song: StoredSong
    let height: CGFloat
    @Environment(SongStore.self) private var store
    @Environment(\.horizontalSizeClass) private var hSize

    var body: some View {
        let parsed = try? store.song(for: song)
        PianoRollCover(song: parsed, window: 14)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .overlay {
                LinearGradient(stops: [.init(color: Theme.inkDeep.opacity(0.94), location: 0),
                                       .init(color: Theme.inkDeep.opacity(0.75), location: 0.5),
                                       .init(color: Theme.inkDeep.opacity(0), location: 0.85)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(song.timesPlayed > 0 ? "Öva vidare" : "Börja här")
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .foregroundStyle(Theme.gold)
                    Text(song.title)
                        .font(.system(hSize == .compact ? .title2 : .largeTitle, design: .rounded, weight: .heavy))
                        .foregroundStyle(Theme.ivory)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if let parsed {
                        SongFacts(song: parsed)
                    }
                    StarsView(stars: song.bestStars, size: 16)
                        .padding(.top, 2)
                }
                .padding(.leading, hSize == .compact ? 18 : 28)
                .padding(.trailing, 100)
            }
            .overlay(alignment: .trailing) {
                Image(systemName: "play.fill")
                    .font(.system(size: hSize == .compact ? 24 : 32, weight: .bold))
                    .foregroundStyle(Theme.onGold)
                    .frame(width: hSize == .compact ? 60 : 84, height: hSize == .compact ? 60 : 84)
                    .background(Theme.goldGradient, in: Circle())
                    .padding(.trailing, hSize == .compact ? 18 : 28)
            }
            .clipShape(RoundedRectangle(cornerRadius: hSize == .compact ? 24 : 32, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Spela \(song.title)")
    }
}

struct SongCard: View {
    let song: StoredSong
    var onMenu: () -> AnyView
    @Environment(SongStore.self) private var store

    var body: some View {
        let parsed = try? store.song(for: song)
        VStack(alignment: .leading, spacing: 0) {
            PianoRollCover(song: parsed)
                .frame(height: 104)
                .overlay(alignment: .topTrailing) {
                    Menu { onMenu() } label: { CardActionLabel(systemImage: "ellipsis") }
                    .accessibilityLabel("Mer för \(song.title)")
                }
            VStack(alignment: .leading, spacing: 6) {
                Text(song.title)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.ivory)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                if let parsed {
                    SongFacts(song: parsed)
                } else {
                    Text("Noterna gick inte att läsa")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(Palette.wrong)
                }
                StarsView(stars: song.bestStars, size: 13)
            }
            .padding(12)
        }
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// Liten rund knapp ovanpå omslaget, med en tryckyta på 44 pt.
private struct CardActionLabel: View {
    let systemImage: String

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Theme.ivory)
            .frame(width: 32, height: 32)
            .background(Theme.inkDeep.opacity(0.7), in: Circle())
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}

/// Låtens längd och vilka händer den spelas med.
private struct SongFacts: View {
    let song: Song

    private var hands: (text: String, colors: [Color]) {
        let parts = Set(song.notes.map(\.part))
        if parts.contains(.left) && parts.contains(.right) { return (String(localized: "Två händer"), [Palette.left, Palette.right]) }
        if parts.contains(.left) { return (String(localized: "Vänster hand"), [Palette.left]) }
        return (String(localized: "Höger hand"), [Palette.right])
    }

    private var duration: String {
        let s = Int(song.duration.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(duration).monospacedDigit()
            HStack(spacing: 4) {
                ForEach(hands.colors.indices, id: \.self) { i in
                    Circle().fill(hands.colors[i]).frame(width: 8, height: 8)
                }
                Text(hands.text)
            }
        }
        .font(.system(.caption, design: .rounded, weight: .medium))
        .foregroundStyle(Theme.muted)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

/// Sista rutan i rutnätet.
private struct AddSongTile: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.onGold)
                .frame(width: 48, height: 48)
                .background(Theme.goldGradient, in: Circle())
            Text("Lägg till låt")
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(Theme.ivory)
            Text("Klistra in ABC-noter eller välj en MIDI-fil")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 210)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Theme.surfaceRaised, lineWidth: 2)
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
