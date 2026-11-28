import Foundation
import Observation

/// En sparad låt: källan (ABC-text eller MIDI som base64) plus inställningar och resultat.
struct StoredSong: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var format: SongFormat
    var source: String
    var assignment: HandAssignment?
    var isExample: Bool = false
    var addedAt: Date = Date()
    var bestStars: Int = 0
    var bestAccuracy: Double = 0
    var timesPlayed: Int = 0
    /// Om man själv döpt om en exempellåt. Då behåller den namnet på alla språk.
    /// Valfri, så att låtar sparade av äldre versioner går att läsa.
    var isRenamed: Bool?

    init(id: String, title: String, format: SongFormat, source: String, assignment: HandAssignment? = nil,
         isExample: Bool = false, addedAt: Date = Date(), bestStars: Int = 0, bestAccuracy: Double = 0,
         timesPlayed: Int = 0, isRenamed: Bool? = nil) {
        self.id = id
        self.title = title
        self.format = format
        self.source = source
        self.assignment = assignment
        self.isExample = isExample
        self.addedAt = addedAt
        self.bestStars = bestStars
        self.bestAccuracy = bestAccuracy
        self.timesPlayed = timesPlayed
        self.isRenamed = isRenamed
    }

    /// Bara låten själv måste finnas i filen. Allt annat får sitt standardvärde om det saknas,
    /// så att ett nytt fält i en senare version inte gör äldre filer oläsbara.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        format = try c.decode(SongFormat.self, forKey: .format)
        source = try c.decode(String.self, forKey: .source)
        assignment = try? c.decodeIfPresent(HandAssignment.self, forKey: .assignment)
        isExample = (try? c.decodeIfPresent(Bool.self, forKey: .isExample)) ?? false
        addedAt = (try? c.decodeIfPresent(Date.self, forKey: .addedAt)) ?? Date()
        bestStars = (try? c.decodeIfPresent(Int.self, forKey: .bestStars)) ?? 0
        bestAccuracy = (try? c.decodeIfPresent(Double.self, forKey: .bestAccuracy)) ?? 0
        timesPlayed = (try? c.decodeIfPresent(Int.self, forKey: .timesPlayed)) ?? 0
        isRenamed = try? c.decodeIfPresent(Bool.self, forKey: .isRenamed)
    }
}

/// En rad i filen som inte gick att läsa hoppas över, i stället för att hela biblioteket går förlorat.
private struct LossyStoredSong: Decodable {
    let song: StoredSong?

    init(from decoder: Decoder) throws {
        song = try? StoredSong(from: decoder)
    }
}

@MainActor
@Observable
final class SongStore {
    private(set) var songs: [StoredSong] = []
    @ObservationIgnored private var cache: [String: Song] = [:]

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("songs.json")
    }

    init() {
        load()
        addMissingExamples()
    }

    // MARK: - Läsa

    /// Färdig låt med handfördelning.
    func song(for stored: StoredSong) throws -> Song {
        let base = try baseSong(for: stored)
        let assignment = stored.assignment ?? HandAssigner.automatic(for: base)
        return HandAssigner.apply(assignment, to: base)
    }

    /// Låten utan handfördelning (alla spår).
    func baseSong(for stored: StoredSong) throws -> Song {
        // Namnet i biblioteket gäller, inte det som råkar stå i filen.
        if var s = cache[stored.id] {
            s.title = stored.title
            return s
        }
        var s = try SongImporter.parse(format: stored.format, source: stored.source, title: stored.title)
        cache[stored.id] = s
        s.title = stored.title
        return s
    }

    // MARK: - Ändra

    @discardableResult
    func add(_ imported: ImportedSong, title: String? = nil, assignment: HandAssignment? = nil) -> StoredSong {
        let stored = StoredSong(
            id: UUID().uuidString,
            title: (title?.isEmpty == false ? title! : imported.song.title),
            format: imported.format,
            source: imported.source,
            assignment: assignment
        )
        songs.insert(stored, at: firstUserIndex)
        cache[stored.id] = imported.song
        save()
        return stored
    }

    func update(_ song: StoredSong) {
        guard let i = songs.firstIndex(where: { $0.id == song.id }) else { return }
        let renamed = songs[i].title != song.title
        songs[i] = song
        if renamed { songs[i].isRenamed = true }
        save()
    }

    func delete(_ song: StoredSong) {
        songs.removeAll { $0.id == song.id }
        cache[song.id] = nil
        if song.isExample {
            var hidden = UserDefaults.standard.stringArray(forKey: "hiddenExamples") ?? []
            hidden.append(song.id)
            UserDefaults.standard.set(hidden, forKey: "hiddenExamples")
        }
        save()
    }

    func restoreExamples() {
        UserDefaults.standard.removeObject(forKey: "hiddenExamples")
        addMissingExamples()
    }

    func recordResult(songID: String, score: Score) {
        guard let i = songs.firstIndex(where: { $0.id == songID }) else { return }
        songs[i].timesPlayed += 1
        if score.mode != .listen {
            songs[i].bestStars = max(songs[i].bestStars, score.stars)
            songs[i].bestAccuracy = max(songs[i].bestAccuracy, score.accuracy)
        }
        save()
    }

    // MARK: - Lagring

    private var firstUserIndex: Int {
        songs.firstIndex { !$0.isExample } ?? songs.count
    }

    private func load() {
        // Ingen fil: första starten.
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([LossyStoredSong].self, from: data) else {
            keepUnreadableFile()
            return
        }
        songs = decoded.compactMap(\.song)
        // Gick någon låt inte att läsa finns den kvar i kopian.
        if songs.count < decoded.count {
            keepUnreadableFile()
            save()
        }
    }

    /// Sparar undan en fil som inte gick att läsa, innan den skrivs över med ett nytt bibliotek.
    private func keepUnreadableFile() {
        let stamp = Int(Date().timeIntervalSince1970)
        let copy = fileURL.deletingLastPathComponent().appendingPathComponent("songs-oläsbar-\(stamp).json")
        try? FileManager.default.copyItem(at: fileURL, to: copy)
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(songs)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Kunde inte spara låtar: \(error)")
        }
    }

    private func addMissingExamples() {
        let hidden = Set(UserDefaults.standard.stringArray(forKey: "hiddenExamples") ?? [])
        var changed = false
        for (i, ex) in ExampleSongs.all.enumerated() where !hidden.contains(ex.id) {
            if let existing = songs.firstIndex(where: { $0.id == ex.id }) {
                if updateExampleTitle(at: existing, abc: ex.abc) { changed = true }
                // Uppdatera noterna om de ändrats i en ny version av appen.
                if songs[existing].source != ex.abc {
                    songs[existing].source = ex.abc
                    cache[ex.id] = nil
                    changed = true
                }
                continue
            }
            guard let parsed = try? ABCParser.parse(ex.abc) else { continue }
            let s = StoredSong(id: ex.id, title: Self.localizedExampleTitle(parsed.title), format: .abc,
                               source: ex.abc, isExample: true, isRenamed: false)
            songs.insert(s, at: min(i, songs.count))
            changed = true
        }
        if addLocalExamples(hidden: hidden) { changed = true }
        if changed { save() }
    }

    /// Exempellåtarna heter det de heter på appens språk, tills man döper om dem själv.
    private func updateExampleTitle(at index: Int, abc: String) -> Bool {
        guard let original = (try? ABCParser.parse(abc))?.title else { return false }
        let before = songs[index]
        // Äldre versioner sparade alltid det svenska namnet, så allt annat är ett eget namn.
        if songs[index].isRenamed == nil {
            songs[index].isRenamed = songs[index].title != original
        }
        if songs[index].isRenamed == false {
            songs[index].title = Self.localizedExampleTitle(original)
        }
        return songs[index] != before
    }

    private static func localizedExampleTitle(_ title: String) -> String {
        Bundle.main.localizedString(forKey: title, value: title, table: nil)
    }

    /// MIDI-filer från den git-ignorerade mappen LocalExamples, som Xcode lägger i appen.
    private func addLocalExamples(hidden: Set<String>) -> Bool {
        let urls = Bundle.main.urls(forResourcesWithExtension: "mid", subdirectory: nil) ?? []
        var changed = false
        for url in urls.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let name = url.deletingPathExtension().lastPathComponent
            let id = "local.\(name)"
            guard !hidden.contains(id),
                  let data = try? Data(contentsOf: url),
                  let imported = try? SongImporter.importMIDI(data, title: name) else { continue }
            if let existing = songs.firstIndex(where: { $0.id == id }) {
                if songs[existing].source != imported.source {
                    songs[existing].source = imported.source
                    cache[id] = nil
                    changed = true
                }
                continue
            }
            let s = StoredSong(id: id, title: name, format: .midi, source: imported.source, isExample: true)
            songs.insert(s, at: firstUserIndex)
            changed = true
        }
        return changed
    }
}
