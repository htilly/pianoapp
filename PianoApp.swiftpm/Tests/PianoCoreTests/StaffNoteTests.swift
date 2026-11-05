import XCTest
@testable import PianoCore

final class StaffNoteTests: XCTestCase {

    func testMiddleCHasOneLedgerLineBelowTrebleStaff() {
        let note = StaffNote(pitch: 60, naming: .swedish)
        XCTAssertEqual(note.clef, .treble)
        XCTAssertEqual(note.position, -2)
        XCTAssertEqual(note.ledgerPositions, [-2])
        XCTAssertEqual(note.accidental, .none)
        XCTAssertTrue(note.stemUp)
    }

    func testTrebleLinesAreEGHDF() {
        for (pitch, position) in [(64, 0), (67, 2), (71, 4), (74, 6), (77, 8)] {
            let note = StaffNote(pitch: pitch, naming: .swedish)
            XCTAssertEqual(note.clef, .treble)
            XCTAssertEqual(note.position, position)
            XCTAssertEqual(note.ledgerPositions, [])
        }
    }

    func testBassLinesAreGHDFA() {
        for (pitch, position) in [(43, 0), (47, 2), (50, 4), (53, 6), (57, 8)] {
            let note = StaffNote(pitch: pitch, naming: .swedish)
            XCTAssertEqual(note.clef, .bass)
            XCTAssertEqual(note.position, position)
        }
    }

    func testNotesBelowMiddleCUseBassClef() {
        let note = StaffNote(pitch: 59, naming: .swedish)
        XCTAssertEqual(note.clef, .bass)
        XCTAssertEqual(note.position, 9)
        XCTAssertEqual(note.ledgerPositions, [], "Mellanrummet ovanför översta linjen behöver ingen hjälplinje")
    }

    func testLedgerLinesFarFromTheStaff() {
        XCTAssertEqual(StaffNote(pitch: 84, naming: .swedish).ledgerPositions, [10, 12]) // C6
        XCTAssertEqual(StaffNote(pitch: 36, naming: .swedish).ledgerPositions, [-2, -4]) // C2
    }

    func testBlackKeysAreSharpsExceptSwedishB() {
        let cSharp = StaffNote(pitch: 61, naming: .swedish)
        XCTAssertEqual(cSharp.accidental, .sharp)
        XCTAssertEqual(cSharp.position, -2)

        let swedishB = StaffNote(pitch: 70, naming: .swedish)
        XCTAssertEqual(swedishB.accidental, .flat)
        XCTAssertEqual(swedishB.position, 4, "B skrivs som ett sänkt H")

        let englishASharp = StaffNote(pitch: 70, naming: .english)
        XCTAssertEqual(englishASharp.accidental, .sharp)
        XCTAssertEqual(englishASharp.position, 3)
    }

    func testStemDirectionFollowsMiddleLine() {
        XCTAssertTrue(StaffNote(pitch: 69, naming: .swedish).stemUp)  // A4 under mittlinjen
        XCTAssertFalse(StaffNote(pitch: 71, naming: .swedish).stemUp) // H4 på mittlinjen
    }

    func testSolfegeNames() {
        let names = (60...71).map { NoteNaming.solfege.name(for: $0) }
        XCTAssertEqual(names, ["Do", "Do#", "Ré", "Ré#", "Mi", "Fa", "Fa#", "Sol", "Sol#", "La", "La#", "Si"])
    }

    func testSolfegeCountsOctavesFromDo3() {
        XCTAssertEqual(NoteNaming.solfege.name(for: 60, withOctave: true), "Do3")
        XCTAssertEqual(NoteNaming.english.name(for: 60, withOctave: true), "C4")
    }

    func testSolfegeDrawsTheNoteLikeEnglish() {
        for pitch in 21...108 {
            XCTAssertEqual(StaffNote(pitch: pitch, naming: .solfege).position,
                           StaffNote(pitch: pitch, naming: .english).position)
        }
    }
}
