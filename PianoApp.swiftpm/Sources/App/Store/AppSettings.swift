import Foundation
import Observation

/// Var appens egna toner (komp, Lyssna-läget) ska låta.
enum SoundOutput: String, CaseIterable, Identifiable {
    case automatic  // pianot om det är anslutet, annars iPaden
    case piano
    case device
    case both

    var id: String { rawValue }

    var label: String {
        switch self {
        case .automatic: return String(localized: "Automatiskt")
        case .piano: return String(localized: "Pianot")
        case .device: return String(localized: "iPaden")
        case .both: return String(localized: "Båda")
        }
    }

    /// Ska appens toner skickas till pianot?
    func playsOnPiano(connected: Bool) -> Bool {
        connected && self != .device
    }

    /// Ska appens toner spelas i enheten?
    func playsOnDevice(pianoConnected: Bool) -> Bool {
        switch self {
        case .automatic, .piano: return !pianoConnected
        case .device, .both: return true
        }
    }
}

/// Vad övningsskärmen visar ovanför klaviaturen.
enum ScoreDisplay: String, CaseIterable, Identifiable {
    case both       // noter och fallande noter
    case notes      // bara noter: träna på att läsa
    case falling    // bara fallande noter

    var id: String { rawValue }

    var label: String {
        switch self {
        case .both: return String(localized: "Noter och fallande")
        case .notes: return String(localized: "Bara noter")
        case .falling: return String(localized: "Bara fallande")
        }
    }

    var systemImage: String {
        switch self {
        case .both: return "square.split.1x2"
        case .notes: return "music.quarternote.3"
        case .falling: return "arrow.down.to.line"
        }
    }
}

@MainActor
@Observable
final class AppSettings {
    var soundOutput: SoundOutput { didSet { save("soundOutput", soundOutput.rawValue) } }
    var noteNaming: NoteNaming { didSet { save("noteNaming", noteNaming.rawValue) } }
    var showNoteNames: Bool { didSet { save("showNoteNames", showNoteNames) } }
    var showKeyLabels: Bool { didSet { save("showKeyLabels", showKeyLabels) } }
    var scoreDisplay: ScoreDisplay { didSet { save("scoreDisplay", scoreDisplay.rawValue) } }
    /// Pixlar per sekund som noterna faller.
    var fallSpeed: Double { didSet { save("fallSpeed", fallSpeed) } }
    var hitWindow: Double { didSet { save("hitWindow", hitWindow) } }
    var volume: Double { didSet { save("volume", volume) } }
    var playerName: String { didSet { save("playerName", playerName) } }

    init() {
        let d = UserDefaults.standard
        soundOutput = SoundOutput(rawValue: d.string(forKey: "soundOutput") ?? "") ?? .automatic
        noteNaming = NoteNaming(rawValue: d.string(forKey: "noteNaming") ?? "") ?? Self.defaultNoteNaming
        showNoteNames = d.object(forKey: "showNoteNames") as? Bool ?? true
        showKeyLabels = d.object(forKey: "showKeyLabels") as? Bool ?? true
        scoreDisplay = ScoreDisplay(rawValue: d.string(forKey: "scoreDisplay") ?? "") ?? .both
        fallSpeed = d.object(forKey: "fallSpeed") as? Double ?? 160
        hitWindow = d.object(forKey: "hitWindow") as? Double ?? 0.18
        volume = d.object(forKey: "volume") as? Double ?? 0.8
        playerName = d.string(forKey: "playerName") ?? ""
    }

    /// Svenska och tyska säger H där engelska och kinesiska säger B, och franska säger do ré mi.
    private static var defaultNoteNaming: NoteNaming {
        let language = Bundle.main.preferredLocalizations.first ?? "sv"
        if language.hasPrefix("fr") { return .solfege }
        return language.hasPrefix("sv") || language.hasPrefix("de") ? .swedish : .english
    }

    private func save(_ key: String, _ value: Any) {
        UserDefaults.standard.set(value, forKey: key)
    }
}
