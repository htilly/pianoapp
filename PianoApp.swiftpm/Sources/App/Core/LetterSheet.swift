import Foundation

/// Utskriftsblad där låten står som bokstäver (E–D♯–E–H …) med noten ovanför.
/// Det här är bara innehållet; själva ritandet görs i vyn.
public struct LetterSheet: Hashable, Sendable {

    public enum Clef: Hashable, Sendable {
        case treble, bass

        /// Notsystemets understa linje, i samma skala som `SheetPitch.step`.
        public var bottomLineStep: Int { self == .treble ? 30 : 18 } // E4 / G2
    }

    public enum Accidental: Hashable, Sendable {
        case sharp, flat, natural
    }

    public struct SheetPitch: Hashable, Sendable {
        public var pitch: Int
        /// Plats i notsystemet: ett steg per linje/mellanrum, C4 = 28.
        public var step: Int
        /// Förtecken som ska ritas (nil = inget).
        public var accidental: Accidental?
        /// Bokstaven som skrivs under noten, t.ex. "D♯".
        public var name: String
    }

    public enum NoteValue: Double, CaseIterable, Hashable, Sendable {
        case whole = 4, dottedHalf = 3, half = 2, dottedQuarter = 1.5
        case quarter = 1, dottedEighth = 0.75, eighth = 0.5, sixteenth = 0.25

        /// Det notvärde som ligger närmast en längd i fjärdedelar.
        public static func nearest(toQuarters q: Double) -> NoteValue {
            let length = max(q, 0.01)
            return allCases.min { abs(log($0.rawValue / length)) < abs(log($1.rawValue / length)) } ?? .quarter
        }

        public var isHollow: Bool { rawValue >= 2 }
        public var hasStem: Bool { self != .whole }
        public var isDotted: Bool { [.dottedHalf, .dottedQuarter, .dottedEighth].contains(self) }
        public var flags: Int {
            switch self {
            case .eighth, .dottedEighth: return 1
            case .sixteenth: return 2
            default: return 0
            }
        }
    }

    /// En eller flera noter som spelas samtidigt.
    public struct Chord: Hashable, Sendable {
        public var start: Double
        public var value: NoteValue
        /// Lägsta tonen först.
        public var pitches: [SheetPitch]
    }

    public struct Staff: Hashable, Sendable {
        public var part: Part
        public var clef: Clef
        public var name: String
    }

    /// En takt, eller en del av en takt som är för lång för att få plats på en rad.
    public struct Bar: Hashable, Sendable {
        /// Ackord per notsystem, i samma ordning som `staves`.
        public var chords: [[Chord]]
        /// Falskt om takten fortsätter i nästa `Bar`: då ritas inget taktstreck.
        public var endsBar: Bool

        /// Starttider där någon hand spelar. Det som spelas samtidigt hamnar i samma kolumn.
        public var columns: [Double] { LetterSheet.columns(of: chords) }
        public var width: Int { columns.count }

        public func column(of chord: Chord, in columns: [Double]) -> Int {
            columns.lastIndex { $0 <= chord.start + LetterSheet.chordTolerance } ?? 0
        }
    }

    public var title: String
    public var staves: [Staff]
    public var bars: [Bar]

    public static let maxChordsPerBar = 16

    public init(song: Song, naming: NoteNaming) {
        title = song.title

        // Kompet spelas av appen, så bara händerna skrivs ut.
        var notes = song.notes.filter { $0.part != .accompaniment }
        if notes.isEmpty {
            notes = song.notes.map { var n = $0; n.part = $0.pitch >= 60 ? .right : .left; return n }
        }

        let barTimes = song.barTimes.isEmpty ? [0] : song.barTimes
        var staves: [Staff] = []
        var chordsPerStaff: [[Chord]] = []
        for (part, clef, name) in [(Part.right, Clef.treble, NSLocalizedString("Höger hand", comment: "")), (Part.left, Clef.bass, NSLocalizedString("Vänster hand", comment: ""))] {
            let own = notes.filter { $0.part == part }
            guard !own.isEmpty else { continue }
            staves.append(Staff(part: part, clef: clef, name: name))
            chordsPerStaff.append(Self.chords(from: own, tempoMap: song.tempoMap, barTimes: barTimes, naming: naming))
        }
        self.staves = staves

        var bars: [Bar] = []
        for (i, barStart) in barTimes.enumerated() {
            let barEnd = i + 1 < barTimes.count ? barTimes[i + 1] : Double.infinity
            let inBar = chordsPerStaff.map { chords in
                chords.filter { Self.barIndex(of: $0.start, in: barTimes) == i }
            }
            guard inBar.contains(where: { !$0.isEmpty }) else { continue }
            let lastStart = inBar.flatMap { $0 }.map(\.start).max() ?? barStart
            bars += Self.split(inBar, from: barStart, to: barEnd.isFinite ? barEnd : lastStart + 1)
        }
        self.bars = bars
    }

    /// Hela låtens bokstäver på en rad per hand, t.ex. "E–D♯–E".
    public func letters(for part: Part) -> String {
        guard let index = staves.firstIndex(where: { $0.part == part }) else { return "" }
        return bars.flatMap { $0.chords[index] }
            .map { $0.pitches.reversed().map(\.name).joined(separator: "+") }
            .joined(separator: "–")
    }

    // MARK: - Byggstenar

    /// Toner som börjar så här nära varandra räknas som ett ackord (MIDI är sällan exakt).
    fileprivate static let chordTolerance = 0.04

    fileprivate static func columns(of chords: [[Chord]]) -> [Double] {
        var result: [Double] = []
        for start in chords.flatMap({ $0 }).map(\.start).sorted() {
            if let last = result.last, start - last < chordTolerance { continue }
            result.append(start)
        }
        return result
    }

    private static func barIndex(of time: Double, in barTimes: [Double]) -> Int {
        barTimes.lastIndex { $0 <= time + chordTolerance } ?? 0
    }

    private static func chords(from notes: [Note], tempoMap: TempoMap, barTimes: [Double], naming: NoteNaming) -> [Chord] {
        var groups: [[Note]] = []
        for note in notes.sorted(by: { ($0.start, $0.pitch) < ($1.start, $1.pitch) }) {
            if let first = groups.last?.first, note.start - first.start < chordTolerance {
                if !groups[groups.count - 1].contains(where: { $0.pitch == note.pitch }) {
                    groups[groups.count - 1].append(note)
                }
            } else {
                groups.append([note])
            }
        }

        // Ett förtecken gäller takten ut: håll reda på vad som redan står.
        var altered: [Int: Int] = [:]
        var currentBar = -1
        var result: [Chord] = []
        for (i, group) in groups.enumerated() {
            let start = group[0].start
            let bar = barIndex(of: start, in: barTimes)
            if bar != currentBar {
                altered = [:]
                currentBar = bar
            }

            var end = group.map(\.end).max() ?? start
            if i + 1 < groups.count { end = min(end, groups[i + 1][0].start) }
            let quarters = tempoMap.beat(atSeconds: end) - tempoMap.beat(atSeconds: start)

            let pitches: [SheetPitch] = group.sorted { $0.pitch < $1.pitch }.map { note in
                let (letter, alteration) = spelling(of: note.pitch, naming: naming)
                let octave = Int((Double(note.pitch) / 12).rounded(.down)) - 1
                let step = octave * 7 + letter
                var accidental: Accidental?
                if alteration != (altered[step] ?? 0) {
                    accidental = alteration > 0 ? .sharp : alteration < 0 ? .flat : .natural
                }
                altered[step] = alteration
                return SheetPitch(
                    pitch: note.pitch,
                    step: step,
                    accidental: accidental,
                    name: naming.name(for: note.pitch).replacingOccurrences(of: "#", with: "♯")
                )
            }
            result.append(Chord(start: start, value: .nearest(toQuarters: quarters), pitches: pitches))
        }
        return result
    }

    /// Notlinjeplats (0 = C … 6 = H) och förtecken, så att noten stämmer med bokstaven:
    /// svenskt B ritas som H♭, engelskt A♯ som A med kors.
    private static func spelling(of pitch: Int, naming: NoteNaming) -> (letter: Int, alteration: Int) {
        let pc = ((pitch % 12) + 12) % 12
        if pc == 10 { return naming == .swedish ? (6, -1) : (5, 1) }
        let table: [(Int, Int)] = [(0, 0), (0, 1), (1, 0), (1, 1), (2, 0), (3, 0), (3, 1), (4, 0), (4, 1), (5, 0), (5, 1), (6, 0)]
        return table[pc]
    }

    /// Delar en takt på mitten tills varje del får plats på en rad.
    private static func split(_ chords: [[Chord]], from start: Double, to end: Double, endsBar: Bool = true) -> [Bar] {
        let count = columns(of: chords).count
        guard count > maxChordsPerBar, end - start > 0.001 else {
            return count == 0 ? [] : [Bar(chords: chords, endsBar: endsBar)]
        }
        let middle = (start + end) / 2
        let first = chords.map { $0.filter { $0.start < middle } }
        let second = chords.map { $0.filter { $0.start >= middle } }
        return split(first, from: start, to: middle, endsBar: false)
            + split(second, from: middle, to: end, endsBar: endsBar)
    }
}
