import Foundation

public enum SongFormat: String, Codable, Sendable {
    case abc
    case midi
}

/// Ett importerat stycke som ännu inte sparats.
public struct ImportedSong: Sendable {
    public var format: SongFormat
    /// ABC-text, eller MIDI-data som base64.
    public var source: String
    public var song: Song
}

public enum SongImporter {

    /// Tolkar inklistrad text: ABC-noter, eller MIDI som base64 / hex.
    /// En text med flera ABC-låtar (X:) ger flera resultat.
    public static func importText(_ text: String) throws -> [ImportedSong] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw SongImportError.unrecognizedFormat }

        if let data = decodeBinaryText(trimmed), isMIDI(data) {
            return [try importMIDI(data)]
        }
        if ABCParser.looksLikeABC(trimmed) {
            let tunes = ABCParser.splitTunes(trimmed)
            var result: [ImportedSong] = []
            var firstError: Error?
            for (i, tune) in tunes.enumerated() {
                do {
                    let song = try ABCParser.parse(tune, fallbackTitle: tunes.count > 1
                        ? String.localizedStringWithFormat(NSLocalizedString("ABC-låt %d", comment: ""), i + 1)
                        : NSLocalizedString("ABC-låt", comment: ""))
                    result.append(ImportedSong(format: .abc, source: tune, song: song))
                } catch {
                    if firstError == nil { firstError = error }
                }
            }
            if result.isEmpty { throw firstError ?? SongImportError.noNotes }
            return result
        }
        throw SongImportError.unrecognizedFormat
    }

    /// Importerar en fil (.mid, .midi, .abc, .txt).
    public static func importFile(data: Data, fileName: String) throws -> [ImportedSong] {
        let baseName = (fileName as NSString).deletingPathExtension
        if isMIDI(data) {
            return [baseName.isEmpty ? try importMIDI(data) : try importMIDI(data, title: baseName)]
        }
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw SongImportError.unrecognizedFormat
        }
        return try importText(text)
    }

    /// Länken i texten, om texten är en enda länk (http eller https) till en fil att hämta.
    public static func downloadURL(in text: String) -> URL? {
        guard text.utf8.count < 2_000 else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.contains(where: \.isWhitespace) else { return nil }
        let lower = trimmed.lowercased()
        guard lower.hasPrefix("http://") || lower.hasPrefix("https://") else { return nil }
        guard let url = URL(string: trimmed), let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    /// Tolkar en fil som hämtats från en länk. En webbsida är ingen låt, och får ett eget fel
    /// som säger vad man ska göra i stället.
    public static func importDownload(data: Data, fileName: String) throws -> [ImportedSong] {
        if !isMIDI(data) && looksLikeWebPage(data) { throw SongImportError.webPage }
        return try importFile(data: data, fileName: fileName)
    }

    static func looksLikeWebPage(_ data: Data) -> Bool {
        let start = String(decoding: data.prefix(1_024), as: UTF8.self).lowercased()
        return ["<!doctype html", "<html", "<head", "<body"].contains { start.contains($0) }
    }

    public static func importMIDI(_ data: Data, title: String = NSLocalizedString("MIDI-låt", comment: "")) throws -> ImportedSong {
        let song = try MIDIFileParser.parse(data, fallbackTitle: title)
        return ImportedSong(format: .midi, source: data.base64EncodedString(), song: song)
    }

    /// Tolkar sparad källa igen.
    public static func parse(format: SongFormat, source: String, title: String) throws -> Song {
        switch format {
        case .abc:
            return try ABCParser.parse(source, fallbackTitle: title)
        case .midi:
            guard let data = Data(base64Encoded: source, options: .ignoreUnknownCharacters) else {
                throw SongImportError.invalidMIDI(NSLocalizedString("felaktig base64", comment: ""))
            }
            return try MIDIFileParser.parse(data, fallbackTitle: title)
        }
    }

    static func isMIDI(_ data: Data) -> Bool {
        data.count >= 14 && data.prefix(4) == Data("MThd".utf8)
    }

    /// Avkodar base64 (även data:-URL) eller hex ("4D 54 68 64 …").
    static func decodeBinaryText(_ text: String) -> Data? {
        var t = text
        if let comma = t.firstIndex(of: ","), t.hasPrefix("data:") {
            t = String(t[t.index(after: comma)...])
        }
        let compact = t.filter { !$0.isWhitespace }
        if compact.hasPrefix("TVRoZ"), let d = Data(base64Encoded: compact) ?? Data(base64Encoded: padded(compact)) {
            return d
        }
        // Hex
        let hex = compact.replacingOccurrences(of: "0x", with: "").replacingOccurrences(of: ",", with: "")
        if hex.lowercased().hasPrefix("4d546864"), hex.count % 2 == 0, hex.allSatisfy(\.isHexDigit) {
            var bytes: [UInt8] = []
            bytes.reserveCapacity(hex.count / 2)
            var idx = hex.startIndex
            while idx < hex.endIndex {
                let next = hex.index(idx, offsetBy: 2)
                guard let b = UInt8(hex[idx..<next], radix: 16) else { return nil }
                bytes.append(b)
                idx = next
            }
            return Data(bytes)
        }
        return nil
    }

    private static func padded(_ s: String) -> String {
        let rem = s.count % 4
        return rem == 0 ? s : s + String(repeating: "=", count: 4 - rem)
    }
}
