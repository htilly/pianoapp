import XCTest
@testable import PianoCore

final class LetterSheetTests: XCTestCase {

    private func sheet(_ body: String, naming: NoteNaming = .swedish) throws -> LetterSheet {
        let song = try ABCParser.parse("""
        X:1
        T:Test
        M:4/4
        L:1/4
        Q:1/4=60
        K:C
        \(body)
        """)
        return LetterSheet(song: song, naming: naming)
    }

    func testLettersUseSwedishNamesAndSharpSign() throws {
        let s = try sheet("e ^d e ^d | e B d c | A4 |]")
        XCTAssertEqual(s.letters(for: .right), "E–D♯–E–D♯–E–H–D–C–A")
        XCTAssertEqual(s.bars.count, 3)
    }

    func testEnglishNamesAndSpelling() throws {
        let s = try sheet("_B =B |]", naming: .english)
        XCTAssertEqual(s.letters(for: .right), "A♯–B")
        XCTAssertEqual(s.bars[0].chords[0][0].pitches[0].accidental, .sharp)
        XCTAssertEqual(s.bars[0].chords[0][0].pitches[0].step, 33) // A4
    }

    func testSwedishBIsDrawnAsFlatH() throws {
        let s = try sheet("_B |]")
        let pitch = s.bars[0].chords[0][0].pitches[0]
        XCTAssertEqual(pitch.name, "B")
        XCTAssertEqual(pitch.accidental, .flat)
        XCTAssertEqual(pitch.step, 34) // H4
    }

    func testAccidentalLastsForTheBarThenNaturalCancelsIt() throws {
        let s = try sheet("^F ^F =F ^F | ^F |]")
        let marks = s.bars.flatMap { $0.chords[0] }.map { $0.pitches[0].accidental }
        XCTAssertEqual(marks, [.sharp, nil, .natural, .sharp, .sharp])
    }

    func testChordsAreGroupedAndNamedHighestFirst() throws {
        let s = try sheet("[CEG] D |]")
        XCTAssertEqual(s.letters(for: .right), "G+E+C–D")
    }

    func testNoteValuesFollowLength() throws {
        let s = try sheet("C4 | D2 E F/2 G/2 |]")
        let values = s.bars.flatMap { $0.chords[0] }.map(\.value)
        XCTAssertEqual(values, [.whole, .half, .quarter, .eighth, .eighth])
    }

    func testBothHandsGetOwnStaffWithClef() throws {
        let song = try ABCParser.parse("""
        X:1
        T:Test
        M:4/4
        L:1/4
        Q:1/4=60
        K:C
        V:1
        V:2 clef=bass
        [V:1] C D E F |]
        [V:2] C,4 |]
        """)
        let assigned = HandAssigner.apply(HandAssigner.automatic(for: song), to: song)
        let s = LetterSheet(song: assigned, naming: .swedish)
        XCTAssertEqual(s.staves.map(\.clef), [.treble, .bass])
        XCTAssertEqual(s.bars[0].chords.map(\.count), [4, 1])
        XCTAssertEqual(s.letters(for: .left), "C")
    }

    func testVeryLongBarIsSplitWithoutLosingNotes() {
        let notes = (0..<40).map { Note(pitch: 60, start: Double($0) * 0.1, duration: 0.1) }
        let song = Song(title: "T", notes: notes, tracks: [], tempoMap: TempoMap(bpm: 60), beatsPerBar: 4, beatTimes: [0, 1, 2, 3])
        let s = LetterSheet(song: song, naming: .swedish)
        XCTAssertEqual(s.bars.flatMap { $0.chords[0] }.count, 40)
        XCTAssertTrue(s.bars.allSatisfy { $0.width <= LetterSheet.maxChordsPerBar })
        XCTAssertEqual(s.bars.filter(\.endsBar).count, 1)
    }

    func testHandsLineUpWhenPlayedTogether() {
        let notes = [0.0, 1, 2, 3].map { Note(pitch: 72, start: $0, duration: 1, part: .right) }
            + [Note(pitch: 48, start: 2.01, duration: 1, part: .left)]
        let song = Song(title: "T", notes: notes, tracks: [], tempoMap: TempoMap(bpm: 60), beatsPerBar: 4, beatTimes: [0, 1, 2, 3])
        let bar = LetterSheet(song: song, naming: .swedish).bars[0]
        let columns = bar.columns
        XCTAssertEqual(bar.width, 4)
        XCTAssertEqual(bar.column(of: bar.chords[1][0], in: columns), 2)
        XCTAssertEqual(bar.column(of: bar.chords[0][2], in: columns), 2)
    }

    func testAccompanimentIsNotPrinted() {
        let notes = [
            Note(pitch: 60, start: 0, duration: 1, part: .right),
            Note(pitch: 40, start: 0, duration: 1, part: .accompaniment)
        ]
        let song = Song(title: "T", notes: notes, tracks: [], tempoMap: TempoMap(bpm: 60), beatsPerBar: 4, beatTimes: [0])
        let s = LetterSheet(song: song, naming: .swedish)
        XCTAssertEqual(s.staves.count, 1)
        XCTAssertEqual(s.letters(for: .right), "C")
    }

    func testBeatAtSecondsInvertsTempoMap() {
        let map = TempoMap(events: [.init(beat: 0, bpm: 60), .init(beat: 4, bpm: 120)])
        for beat in [0.0, 2, 4, 6.5] {
            XCTAssertEqual(map.beat(atSeconds: map.seconds(atBeat: beat)), beat, accuracy: 1e-9)
        }
    }
}
