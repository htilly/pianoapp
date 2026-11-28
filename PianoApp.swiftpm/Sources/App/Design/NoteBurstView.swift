import SwiftUI

/// En rätt spelad ton som syns ovanför sin tangent en kort stund.
struct NoteBurst: Identifiable, Equatable {
    /// Hur länge noten stiger innan den exploderar.
    static let riseDuration: TimeInterval = 0.72
    /// Hela effektens längd.
    static let lifetime: TimeInterval = 1.15
    /// Toner som börjar så här nära varandra räknas som ett ackord och sprids isär.
    static let chordWindow: TimeInterval = 0.1

    let id: Int
    let pitch: Int
    let start: TimeInterval
}

/// Bekräftar rätt tangent: noten i ett notsystem stiger genomskinligt mot barnet och exploderar.
/// Ligger ovanpå de fallande noterna och tar inte emot tryck.
struct NoteBurstView: View {
    let bursts: [NoteBurst]
    let layout: KeyboardLayout
    let naming: NoteNaming

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: bursts.isEmpty)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let diameter = min(130, max(72, size.height * 0.36))
                for burst in bursts {
                    let age = now - burst.start
                    guard age >= 0, age < NoteBurst.lifetime,
                          let frame = layout.keyFrame(burst.pitch) else { continue }
                    // Sprid ett ackord så att alla noter går att läsa.
                    let chord = bursts.filter { abs($0.start - burst.start) < NoteBurst.chordWindow }
                        .map(\.pitch).sorted()
                    let place = CGFloat(chord.firstIndex(of: burst.pitch) ?? 0) - CGFloat(chord.count - 1) / 2
                    let keyX = frame.x + frame.width / 2
                    let spread = place * diameter * 1.55

                    if reduceMotion {
                        drawStill(burst, age: age, x: keyX + spread, diameter: diameter, in: &ctx, size: size)
                    } else {
                        drawMoving(burst, age: age, x: keyX, spread: spread, diameter: diameter, in: &ctx, size: size)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Med rörelse

    private func drawMoving(_ burst: NoteBurst, age: TimeInterval, x keyX: CGFloat, spread: CGFloat,
                            diameter: CGFloat, in ctx: inout GraphicsContext, size: CGSize) {
        let rise = min(1, age / NoteBurst.riseDuration)
        let eased = CGFloat(1 - pow(1 - rise, 3))
        let pop = max(0, (age - NoteBurst.riseDuration) / (NoteBurst.lifetime - NoteBurst.riseDuration))

        let topY = max(diameter * 0.75, size.height * 0.42)
        let y = size.height + (topY - size.height) * eased
        let sway = CGFloat(sin(age * 6 + Double(burst.id))) * 4 * eased
        let center = CGPoint(x: clampedX(keyX + spread * eased + sway, diameter: diameter, width: size.width), y: y)

        // Noten kommer närmare: liten vid tangenten, stor högst upp, och sväller när den brister.
        let scale = 0.3 + 0.7 * eased + 0.45 * CGFloat(pop)
        let fadeIn = min(1, age / 0.08)
        let opacity = fadeIn * max(0, 1 - pop * 1.7)
        drawNote(burst, at: center, diameter: diameter, scale: scale, opacity: opacity, in: &ctx)

        guard pop > 0 else { return }
        let burstOut = CGFloat(1 - pow(1 - pop, 2.5))
        let fade = 1 - pop

        // Tryckvåg.
        let ringRadius = diameter * 0.75 * (1 + 0.9 * burstOut)
        let ring = Path(ellipseIn: CGRect(x: center.x - ringRadius, y: center.y - ringRadius,
                                          width: ringRadius * 2, height: ringRadius * 2))
        ctx.stroke(ring, with: .color(Palette.correct.opacity(0.75 * fade)), lineWidth: 1 + 5 * CGFloat(fade))

        // Gnistor.
        for i in 0..<18 {
            let angle = Double(i) * 2.399963 + Double(burst.id) * 0.7
            let reach = diameter * (0.7 + 0.8 * CGFloat(Double((i * 7) % 18) / 18))
            let fall = CGFloat(pop * pop) * diameter * 0.3
            let px = center.x + CGFloat(cos(angle)) * reach * burstOut
            let py = center.y + CGFloat(sin(angle)) * reach * burstOut + fall
            let r = (i % 3 == 0 ? 4.5 : 3) * CGFloat(fade)
            let color = i % 3 == 0 ? Theme.ivory : Palette.correct
            ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)),
                     with: .color(color.opacity(fade)))
        }
    }

    // MARK: - Utan rörelse

    /// Med minskad rörelse visas noten stilla ovanför tangenten och tonas bort.
    private func drawStill(_ burst: NoteBurst, age: TimeInterval, x: CGFloat, diameter: CGFloat,
                           in ctx: inout GraphicsContext, size: CGSize) {
        let fadeOut = min(1, (NoteBurst.lifetime - age) / 0.3)
        let center = CGPoint(x: clampedX(x, diameter: diameter, width: size.width),
                             y: size.height - diameter * 0.7)
        drawNote(burst, at: center, diameter: diameter, scale: 0.85, opacity: min(1, age / 0.08) * fadeOut, in: &ctx)
    }

    // MARK: - Noten

    /// Ett litet notsystem med klav och noten på sin rätta plats.
    private func drawNote(_ burst: NoteBurst, at center: CGPoint, diameter: CGFloat, scale: CGFloat,
                          opacity: Double, in ctx: inout GraphicsContext) {
        guard opacity > 0 else { return }
        var layer = ctx
        layer.opacity = opacity
        layer.translateBy(x: center.x, y: center.y)
        layer.scaleBy(x: scale, y: scale)

        let note = StaffNote(pitch: burst.pitch, naming: naming)
        let sp = diameter / 6
        let halfWidth = sp * 4.5
        // Mittlinjen ligger i mitten, och varje steg är en halv linjeavstånd.
        func y(_ position: Int) -> CGFloat { CGFloat(4 - position) * sp / 2 }

        // Genomskinlig botten, mörk nog för att noten ska synas ovanpå fallande noter.
        let card = Path(roundedRect: CGRect(x: -halfWidth, y: -sp * 4, width: halfWidth * 2, height: sp * 8),
                        cornerRadius: 18, style: .continuous)
        layer.fill(card, with: .color(Theme.inkDeep.opacity(0.4)))
        layer.fill(card, with: .color(Palette.correct.opacity(0.14)))
        layer.stroke(card, with: .color(Palette.correct.opacity(0.7)), lineWidth: 2)

        let thin = StrokeStyle(lineWidth: max(1, sp * 0.08))
        var lines = Path()
        for position in stride(from: 0, through: 8, by: 2) {
            lines.move(to: CGPoint(x: -halfWidth + sp * 0.5, y: y(position)))
            lines.addLine(to: CGPoint(x: halfWidth - sp * 0.5, y: y(position)))
        }
        layer.stroke(lines, with: .color(Theme.ivory.opacity(0.75)), style: thin)

        let clefX = -sp * 2.8
        switch note.clef {
        case .treble:
            layer.draw(Text("\u{1D11E}").font(.custom("Apple Symbols", size: sp * 9.2)).foregroundColor(Theme.ivory),
                       at: CGPoint(x: clefX, y: y(4)))
        case .bass:
            layer.draw(Text("\u{1D122}").font(.custom("Apple Symbols", size: sp * 5.4)).foregroundColor(Theme.ivory),
                       at: CGPoint(x: clefX, y: y(4) + sp * 0.1))
        }

        let headX = sp * 1.4
        let headY = y(note.position)

        var ledgers = Path()
        for position in note.ledgerPositions {
            ledgers.move(to: CGPoint(x: headX - sp * 1.05, y: y(position)))
            ledgers.addLine(to: CGPoint(x: headX + sp * 1.05, y: y(position)))
        }
        layer.stroke(ledgers, with: .color(Theme.ivory), style: StrokeStyle(lineWidth: max(1.2, sp * 0.1)))

        // Skaftet når minst till mittlinjen, även när noten ligger långt utanför systemet.
        let headWidth = sp * 1.32
        let stemX = headX + (note.stemUp ? headWidth / 2 - sp * 0.05 : -headWidth / 2 + sp * 0.05)
        let stemEnd = note.stemUp ? min(y(4), headY - sp * 3.4) : max(y(4), headY + sp * 3.4)
        var stem = Path()
        stem.move(to: CGPoint(x: stemX, y: headY))
        stem.addLine(to: CGPoint(x: stemX, y: stemEnd))
        layer.stroke(stem, with: .color(Palette.correct), style: StrokeStyle(lineWidth: max(1.2, sp * 0.13)))

        let oval = CGRect(x: -headWidth / 2, y: -sp * 0.475, width: headWidth, height: sp * 0.95)
        let tilt = CGAffineTransform(translationX: headX, y: headY).rotated(by: -.pi / 9)
        layer.fill(Path(ellipseIn: oval).applying(tilt), with: .color(Palette.correct))

        drawAccidental(note.accidental, at: CGPoint(x: headX - sp * 1.6, y: headY), sp: sp, in: &layer)
    }

    private func drawAccidental(_ accidental: StaffNote.Accidental, at c: CGPoint, sp: CGFloat,
                                in ctx: inout GraphicsContext) {
        let shading = GraphicsContext.Shading.color(Palette.correct)
        switch accidental {
        case .none:
            break
        case .sharp:
            var verticals = Path()
            for dx in [-sp * 0.2, sp * 0.2] {
                verticals.move(to: CGPoint(x: c.x + dx, y: c.y - sp * 1.2))
                verticals.addLine(to: CGPoint(x: c.x + dx, y: c.y + sp * 1.2))
            }
            ctx.stroke(verticals, with: shading, style: StrokeStyle(lineWidth: max(1, sp * 0.11)))
            var bars = Path()
            for dy in [-sp * 0.42, sp * 0.42] {
                bars.move(to: CGPoint(x: c.x - sp * 0.42, y: c.y + dy + sp * 0.12))
                bars.addLine(to: CGPoint(x: c.x + sp * 0.42, y: c.y + dy - sp * 0.12))
            }
            ctx.stroke(bars, with: shading, style: StrokeStyle(lineWidth: max(1.5, sp * 0.3)))
        case .flat:
            var stem = Path()
            stem.move(to: CGPoint(x: c.x - sp * 0.3, y: c.y - sp * 1.5))
            stem.addLine(to: CGPoint(x: c.x - sp * 0.3, y: c.y + sp * 0.5))
            ctx.stroke(stem, with: shading, style: StrokeStyle(lineWidth: max(1, sp * 0.13)))
            var bowl = Path()
            bowl.move(to: CGPoint(x: c.x - sp * 0.3, y: c.y - sp * 0.2))
            bowl.addCurve(to: CGPoint(x: c.x - sp * 0.3, y: c.y + sp * 0.5),
                          control1: CGPoint(x: c.x + sp * 0.2, y: c.y - sp * 0.65),
                          control2: CGPoint(x: c.x + sp * 0.75, y: c.y - sp * 0.05))
            ctx.stroke(bowl, with: shading, style: StrokeStyle(lineWidth: max(1.2, sp * 0.2), lineCap: .round))
        }
    }

    private func clampedX(_ x: CGFloat, diameter: CGFloat, width: CGFloat) -> CGFloat {
        let margin = diameter * 0.75 + 4
        guard width > margin * 2 else { return width / 2 }
        return min(width - margin, max(margin, x))
    }
}
