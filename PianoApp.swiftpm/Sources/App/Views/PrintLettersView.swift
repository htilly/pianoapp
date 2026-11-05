import PDFKit
import SwiftUI
import UIKit

/// Förhandsvisning av bokstavsbladet, med knapp för att skriva ut.
@MainActor
struct PrintLettersView: View {
    let stored: StoredSong

    @Environment(SongStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var pdf: Data?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Group {
                if let pdf {
                    PDFPreview(data: pdf).ignoresSafeArea(edges: .bottom)
                } else if failed {
                    ContentUnavailableView("Kunde inte läsa noterna", systemImage: "exclamationmark.triangle")
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(stored.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Stäng") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { printPDF() } label: { Label("Skriv ut", systemImage: "printer") }
                        .disabled(pdf == nil)
                }
            }
        }
        .task {
            guard let song = try? store.song(for: stored) else { failed = true; return }
            pdf = LetterSheetPDF.render(LetterSheet(song: song, naming: settings.noteNaming))
        }
    }

    private func printPDF() {
        guard let pdf else { return }
        let info = UIPrintInfo.printInfo()
        info.jobName = stored.title
        info.outputType = .general

        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.printingItem = pdf

        // På iPad måste utskriftsrutan ankras i en vy.
        if UIDevice.current.userInterfaceIdiom == .pad, let view = Self.topView() {
            let anchor = CGRect(x: view.bounds.maxX - 60, y: view.safeAreaInsets.top, width: 44, height: 44)
            controller.present(from: anchor, in: view, animated: true)
        } else {
            controller.present(animated: true)
        }
    }

    private static func topView() -> UIView? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top?.view
    }
}

private struct PDFPreview: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = .secondarySystemBackground
        view.document = PDFDocument(data: data)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {}
}
