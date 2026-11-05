import SwiftUI

/// Låtens omslag: de första takterna faller ner mot en liten klaviatur,
/// ritade från låtens riktiga noter, så att varje låt får sitt eget utseende.
struct PianoRollCover: View {
    let song: Song?
    /// Hur många sekunder av låten som syns.
    var window: Double = 10

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [Theme.surface, Theme.inkDeep]),
                                           startPoint: .zero,
                                           endPoint: CGPoint(x: 0, y: size.height)))
            guard let song, !song.notes.isEmpty else { return }

            let keysHeight = min(26, size.height * 0.16)
            let rollHeight = size.height - keysHeight
            let layout = KeyboardLayout(lowest: song.lowestPitch - 2, highest: song.highestPitch + 2, width: size.width)
            let first = song.notes[0].start
            let pps = rollHeight / window

            for note in song.notes {
                let start = note.start - first
                if start > window { break }
                guard let f = layout.keyFrame(note.pitch) else { continue }
                let height = max(4, CGFloat(note.duration) * pps - 1.5)
                let rect = CGRect(x: f.x + 0.75,
                                  y: rollHeight - CGFloat(start) * pps - height,
                                  width: max(2, f.width - 1.5),
                                  height: height)
                let color = Palette.color(for: note.part)
                ctx.fill(Path(roundedRect: rect, cornerRadius: min(3, rect.width / 2)),
                         with: .linearGradient(Gradient(colors: [color.opacity(0.7), color]),
                                               startPoint: CGPoint(x: 0, y: rect.minY),
                                               endPoint: CGPoint(x: 0, y: rect.maxY)))
            }

            // Liten klaviatur längst ner.
            let keysTop = rollHeight
            ctx.fill(Path(CGRect(x: 0, y: keysTop, width: size.width, height: keysHeight)),
                     with: .color(Theme.inkDeep))
            for p in layout.lowest...layout.highest where !p.isBlackKey {
                guard let f = layout.keyFrame(p) else { continue }
                ctx.fill(Path(CGRect(x: f.x + 0.5, y: keysTop + 1, width: max(1, f.width - 1), height: keysHeight)),
                         with: .color(Theme.ivory.opacity(0.92)))
            }
            for p in layout.lowest...layout.highest where p.isBlackKey {
                guard let f = layout.keyFrame(p) else { continue }
                ctx.fill(Path(CGRect(x: f.x, y: keysTop + 1, width: f.width, height: keysHeight * 0.6)),
                         with: .color(Theme.inkDeep))
            }
        }
        .accessibilityHidden(true)
    }
}
