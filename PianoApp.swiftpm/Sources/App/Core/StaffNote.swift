import Foundation

/// Var en enskild ton hamnar i ett notsystem, så att den kan ritas som en riktig not.
public struct StaffNote: Equatable, Sendable {
    public enum Clef: Sendable { case treble, bass }
    public enum Accidental: Sendable { case none, sharp, flat }

    /// Diskant från mitt-C och uppåt, annars bas.
    public let clef: Clef
    /// Steg från nedersta linjen: 0 är nedersta linjen, 1 mellanrummet ovanför, 8 översta linjen.
    public let position: Int
    public let accidental: Accidental

    /// Följer appens notnamn: svarta tangenter är höjda toner, utom B som är ett sänkt H.
    public init(pitch: Int, naming: NoteNaming) {
        // Stamton (0 = C … 6 = H) och förtecken för varje halvton.
        let sharps: [(letter: Int, accidental: Accidental)] = [
            (0, .none), (0, .sharp), (1, .none), (1, .sharp), (2, .none), (3, .none),
            (3, .sharp), (4, .none), (4, .sharp), (5, .none), (5, .sharp), (6, .none),
        ]
        let pitchClass = ((pitch % 12) + 12) % 12
        var spelled = sharps[pitchClass]
        if pitchClass == 10 && naming == .swedish { spelled = (6, .flat) }

        let octave = Int((Double(pitch) / 12).rounded(.down)) - 1
        let step = octave * 7 + spelled.letter
        clef = pitch >= 60 ? .treble : .bass
        // Nedersta linjen är E4 i diskant och G2 i bas.
        position = step - (clef == .treble ? 4 * 7 + 2 : 2 * 7 + 4)
        accidental = spelled.accidental
    }

    /// Hjälplinjerna som behövs utanför de fem linjerna.
    public var ledgerPositions: [Int] {
        if position <= -2 { return Array(stride(from: -2, through: position, by: -2)) }
        if position >= 10 { return Array(stride(from: 10, through: position, by: 2)) }
        return []
    }

    /// Noter under mittlinjen har skaftet uppåt.
    public var stemUp: Bool { position < 4 }
}
