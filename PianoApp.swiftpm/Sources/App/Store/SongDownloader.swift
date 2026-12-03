import Foundation

/// Hämtar en låt från en länk som man själv klistrat in.
/// Det här är det enda stället där appen använder nätverket.
enum SongDownloader {

    /// En MIDI- eller ABC-fil är liten. Större än så är det något annat.
    static let maxBytes = 5_000_000

    enum Failure: LocalizedError {
        case unreachable
        case status(Int)
        case tooLarge

        var errorDescription: String? {
            switch self {
            case .unreachable:
                return String(localized: "Det gick inte att hämta låten. Kontrollera länken och att \(DeviceName.definite) har internet.")
            case .status(let code):
                return String(localized: "Det finns ingen fil på den länken (fel \(code)). Kontrollera att länken är rätt.")
            case .tooLarge:
                return String(localized: "Filen är för stor för att vara en låt. Använd en länk till en MIDI- eller ABC-fil.")
            }
        }
    }

    /// Inga kakor och ingen cache: appen lämnar inga spår efter sig och skickar inget utöver själva frågan.
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 60
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        return URLSession(configuration: config)
    }()

    static func download(_ url: URL) async throws -> [ImportedSong] {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch {
            if Task.isCancelled { throw CancellationError() }
            throw Failure.unreachable
        }
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw Failure.status(http.statusCode)
        }
        guard data.count <= maxBytes else { throw Failure.tooLarge }
        let fileName = response.suggestedFilename ?? url.lastPathComponent
        return try SongImporter.importDownload(data: data, fileName: fileName)
    }
}
