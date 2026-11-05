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
}

@MainActor
@Observable
final class AppSettings {
    var soundOutput: SoundOutput { didSet { save("soundOutput", soundOutput.rawValue) } }
    var noteNaming: NoteNaming { didSet { save("noteNaming", noteNaming.rawValue) } }
    var showNoteNames: Bool { didSet { save("showNoteNames", showNoteNames) } }
    var showKeyLabels: Bool { didSet { save("showKeyLabels", showKeyLabels) } }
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
