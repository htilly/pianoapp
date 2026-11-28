import SwiftUI

/// Geometri för en klaviatur med ett visst omfång.
struct KeyboardLayout {
    let lowest: Int
    let highest: Int
    let width: CGFloat
    private let whiteIndex: [Int: Int]
    let whiteCount: Int

    init(lowest: Int, highest: Int, width: CGFloat) {
        var lo = max(21, lowest)
        var hi = min(108, highest)
        if lo.isBlackKey { lo -= 1 }
        if hi.isBlackKey { hi += 1 }
        if hi < lo + 12 { lo = min(lo, 96); hi = lo + 12 } // skydd mot konstiga omfång
        self.lowest = lo
        self.highest = hi
        self.width = width
        var map: [Int: Int] = [:]
        var n = 0
        for p in lo...hi where !p.isBlackKey {
            map[p] = n
            n += 1
        }
        whiteIndex = map
        whiteCount = max(1, n)
    }

    /// Omfång som passar en låt: hela oktaver, minst två.
    /// Omfång som passar en låt och skärmbredden (vita tangenter minst ~16 pt breda).
    static func range(for song: Song, width: CGFloat) -> (Int, Int) {
        let maxWhite = max(8, Int(width / 16))
        let focus = song.notes.isEmpty ? 60 : song.notes.map(\.pitch).reduce(0, +) / song.notes.count
        return KeyboardRange.fit(lowest: song.lowestPitch, highest: song.highestPitch, focus: focus, maxWhiteKeys: maxWhite)
    }

    var whiteWidth: CGFloat { width / CGFloat(whiteCount) }
    var blackWidth: CGFloat { whiteWidth * 0.62 }

    /// x-position och bredd för en tangent.
    func keyFrame(_ pitch: Int) -> (x: CGFloat, width: CGFloat)? {
        guard pitch >= lowest && pitch <= highest else { return nil }
        if pitch.isBlackKey {
            guard let left = whiteIndex[pitch - 1] else { return nil }
            let x = CGFloat(left + 1) * whiteWidth - blackWidth / 2
            return (x, blackWidth)
        }
        guard let i = whiteIndex[pitch] else { return nil }
        return (CGFloat(i) * whiteWidth, whiteWidth)
    }

    /// Vilken tangent som finns under en punkt.
    func pitch(at point: CGPoint, height: CGFloat) -> Int? {
        if point.y < height * 0.62 {
            for p in lowest...highest where p.isBlackKey {
                if let f = keyFrame(p), point.x >= f.x && point.x <= f.x + f.width { return p }
            }
        }
        let i = Int(point.x / whiteWidth)
        return whiteIndex.first { $0.value == i }?.key
    }
}

/// Pianoklaviatur. Lyser i handens färg där man ska spela, grönt/rött när man trycker.
struct KeyboardView: View {
    let layout: KeyboardLayout
    /// tonhöjd -> färg för tangenter som ska spelas
    let highlights: [Int: Color]
    /// tonhöjd -> rätt?
    let held: [Int: Bool]
    let naming: NoteNaming
    let showLabels: Bool
    /// 0...1, får tangenterna som ska spelas att pulsera.
    let pulse: Double
    var onDown: (Int) -> Void
    var onUp: (Int) -> Void

    @State private var touching: Int?

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            Canvas { ctx, size in
                let ww = layout.whiteWidth
                let blackHeight = size.height * 0.62
                // Vita tangenter
                for p in layout.lowest...layout.highest where !p.isBlackKey {
                    guard let f = layout.keyFrame(p) else { continue }
                    let rect = CGRect(x: f.x + 0.75, y: 0, width: f.width - 1.5, height: size.height - 2)
                    let radius = min(8, ww * 0.22)
                    let path = Path(roundedRect: rect, cornerRadii: .init(bottomLeading: radius, bottomTrailing: radius))
                    ctx.fill(path, with: .linearGradient(
                        Gradient(colors: [Color(hex: 0xE2DCCB), Theme.ivory, .white]),
                        startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                    if let c = fill(for: p) {
                        ctx.fill(path, with: .linearGradient(
                            Gradient(colors: [c.opacity(0.75), c]),
                            startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                    }
                    if showLabels {
                        let isC = p % 12 == 0
                        let lit = fill(for: p) != nil
                        let label = naming.name(for: p, withOctave: isC && ww > 26)
                        let text = Text(label)
                            .font(.system(size: min(16, ww * 0.42), weight: isC || lit ? .heavy : .medium, design: .rounded))
                            .foregroundColor(lit || isC ? Theme.ink : Theme.ink.opacity(0.45))
                        ctx.draw(text, at: CGPoint(x: rect.midX, y: rect.maxY - min(16, ww * 0.42)))
                    }
                }
                // Svarta tangenter
                for p in layout.lowest...layout.highest where p.isBlackKey {
                    guard let f = layout.keyFrame(p) else { continue }
                    // Skugga på de vita tangenterna.
                    let shadow = CGRect(x: f.x - 1, y: 0, width: f.width + 3.5, height: blackHeight + 4)
                    ctx.fill(Path(roundedRect: shadow, cornerRadii: .init(bottomLeading: 5, bottomTrailing: 5)),
                             with: .color(.black.opacity(0.22)))
                    let rect = CGRect(x: f.x, y: 0, width: f.width, height: blackHeight)
                    let path = Path(roundedRect: rect, cornerRadii: .init(bottomLeading: 4, bottomTrailing: 4))
                    if let c = fill(for: p) {
                        ctx.fill(path, with: .color(.black))
                        ctx.fill(path, with: .linearGradient(
                            Gradient(colors: [c.opacity(0.8), c]),
                            startPoint: .zero, endPoint: CGPoint(x: 0, y: blackHeight)))
                    } else {
                        ctx.fill(path, with: .linearGradient(
                            Gradient(colors: [Color(hex: 0x14122A), Color(hex: 0x2D2A47)]),
                            startPoint: .zero, endPoint: CGPoint(x: 0, y: blackHeight)))
                        // Ljus kant där tangenten böjer av.
                        let lip = CGRect(x: rect.minX + 1.5, y: rect.maxY - max(4, blackHeight * 0.07),
                                         width: rect.width - 3, height: max(2, blackHeight * 0.04))
                        ctx.fill(Path(roundedRect: lip, cornerRadius: 1), with: .color(.white.opacity(0.14)))
                    }
                }
                // Skugga från noternas scen ner på tangenterna.
                ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: 7)),
                         with: .linearGradient(Gradient(colors: [.black.opacity(0.4), .clear]),
                                               startPoint: .zero, endPoint: CGPoint(x: 0, y: 7)))
            }
            .background(Theme.inkDeep)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let p = layout.pitch(at: value.location, height: h)
                        if p != touching {
                            if let old = touching { onUp(old) }
                            touching = p
                            if let p { onDown(p) }
                        }
                    }
                    .onEnded { _ in
                        if let old = touching { onUp(old) }
                        touching = nil
                    }
            )
        }
    }

    private func fill(for pitch: Int) -> Color? {
        if let ok = held[pitch] {
            return (ok ? Palette.correct : Palette.wrong).opacity(0.9)
        }
        if let c = highlights[pitch] {
            return c.opacity(0.72 + 0.26 * pulse)
        }
        return nil
    }
}
