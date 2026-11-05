import UIKit

/// Ritar ett `LetterSheet` som en PDF i A4-format.
enum LetterSheetPDF {

    private static let page = CGRect(x: 0, y: 0, width: 595, height: 842)
    private static let margin: CGFloat = 40
    /// Avstånd mellan två notlinjer.
    private static let space: CGFloat = 7
    private static var step: CGFloat { space / 2 }
    private static let stemSteps = 7
    private static let clefWidth: CGFloat = 30
    private static let cellWidth: CGFloat = 28
    private static let letterHeight: CGFloat = 15

    private struct Line {
        var bars: [LetterSheet.Bar] = []
        var cells: Int { bars.reduce(0) { $0 + $1.width } }
    }

    static func render(_ sheet: LetterSheet) -> Data {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: sheet.title, kCGPDFContextCreator as String: "Follow The Tune"]
        let renderer = UIGraphicsPDFRenderer(bounds: page, format: format)
        return renderer.pdfData { context in
            var pageNumber = 1
            context.beginPage()
            var y = drawTitle(sheet.title)
            let lines = breakIntoLines(sheet.bars)
            for (index, line) in lines.enumerated() {
                let showNames = index == 0 && sheet.staves.count > 1
                let height = lineHeight(line, sheet: sheet, showNames: showNames)
                if y + height > page.height - margin - 16 {
                    drawPageNumber(pageNumber)
                    pageNumber += 1
                    context.beginPage()
                    y = margin
                }
                draw(line, sheet: sheet, top: y, isLast: index == lines.count - 1, showNames: showNames)
                y += height + 18
            }
            drawPageNumber(pageNumber)
        }
    }

    // MARK: - Sidan

    private static func breakIntoLines(_ bars: [LetterSheet.Bar]) -> [Line] {
        let maxCells = Int((page.width - margin * 2 - clefWidth) / cellWidth)
        var lines: [Line] = []
        var current = Line()
        for bar in bars {
            if !current.bars.isEmpty && current.cells + bar.width > maxCells {
                lines.append(current)
                current = Line()
            }
            current.bars.append(bar)
        }
        if !current.bars.isEmpty { lines.append(current) }
        return lines
    }

    private static func drawTitle(_ title: String) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let text = NSAttributedString(string: title, attributes: [
            .font: UIFont.systemFont(ofSize: 22, weight: .bold),
            .foregroundColor: UIColor.black,
            .paragraphStyle: paragraph
        ])
        let width = page.width - margin * 2
        let height = ceil(text.boundingRect(with: CGSize(width: width, height: 200), options: .usesLineFragmentOrigin, context: nil).height)
        text.draw(with: CGRect(x: margin, y: margin, width: width, height: height), options: .usesLineFragmentOrigin, context: nil)
        return margin + height + 18
    }

    private static func drawPageNumber(_ number: Int) {
        let text = NSAttributedString(string: "\(number)", attributes: [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.darkGray
        ])
        text.draw(at: CGPoint(x: (page.width - text.size().width) / 2, y: page.height - margin + 8))
    }

    // MARK: - Mått

    /// Hur mycket ett notsystem sticker ut över översta och under understa linjen.
    private static func extent(staffIndex: Int, line: Line, sheet: LetterSheet) -> (above: CGFloat, below: CGFloat, maxLetters: Int) {
        let bottom = sheet.staves[staffIndex].clef.bottomLineStep
        let top = bottom + 8
        var above: CGFloat = 0
        var below: CGFloat = 0
        var maxLetters = 1
        for chord in line.bars.flatMap({ $0.chords[staffIndex] }) {
            let steps = chord.pitches.map(\.step)
            guard let low = steps.min(), let high = steps.max() else { continue }
            let up = stemsUp(chord, bottom: bottom)
            let stem = chord.value.hasStem ? stemSteps : 0
            above = max(above, CGFloat(high + (up ? stem : 0) - top) * step)
            below = max(below, CGFloat(bottom - (low - (up ? 0 : stem))) * step)
            maxLetters = max(maxLetters, chord.pitches.count)
        }
        return (above, below, maxLetters)
    }

    private static func staffHeight(staffIndex: Int, line: Line, sheet: LetterSheet, showNames: Bool) -> CGFloat {
        let e = extent(staffIndex: staffIndex, line: line, sheet: sheet)
        return (showNames ? 14 : 0) + e.above + 8 * step + e.below + 10 + CGFloat(e.maxLetters) * letterHeight
    }

    private static func lineHeight(_ line: Line, sheet: LetterSheet, showNames: Bool) -> CGFloat {
        sheet.staves.indices.reduce(0) { $0 + staffHeight(staffIndex: $1, line: line, sheet: sheet, showNames: showNames) + 10 }
    }

    private static func stemsUp(_ chord: LetterSheet.Chord, bottom: Int) -> Bool {
        let steps = chord.pitches.map(\.step)
        let mean = Double(steps.reduce(0, +)) / Double(max(1, steps.count))
        return mean < Double(bottom + 4)
    }

    // MARK: - En rad

    private static func draw(_ line: Line, sheet: LetterSheet, top: CGFloat, isLast: Bool, showNames: Bool) {
        let left = margin
        let available = page.width - margin * 2 - clefWidth
        let natural = CGFloat(line.cells) * cellWidth
        // Sista raden får vara kort, men annars fyller noterna hela raden.
        let scale = (isLast && natural < available * 0.6) ? 1 : available / max(natural, 1)
        let right = left + clefWidth + natural * scale

        var y = top
        var staffTops: [CGFloat] = []
        var staffBottoms: [CGFloat] = []
        for (index, staff) in sheet.staves.enumerated() {
            let e = extent(staffIndex: index, line: line, sheet: sheet)
            if showNames {
                let name = NSAttributedString(string: staff.name, attributes: [
                    .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
                    .foregroundColor: UIColor.darkGray
                ])
                name.draw(at: CGPoint(x: left, y: y))
                y += 14
            }
            let topLine = y + e.above
            let bottomLine = topLine + 8 * step
            staffTops.append(topLine)
            staffBottoms.append(bottomLine)

            for i in 0..<5 {
                strokeLine(from: CGPoint(x: left, y: topLine + CGFloat(i) * space),
                           to: CGPoint(x: right, y: topLine + CGFloat(i) * space), width: 0.6)
            }
            strokeLine(from: CGPoint(x: left, y: topLine), to: CGPoint(x: left, y: bottomLine), width: 0.8)
            drawClef(staff.clef, x: left + 14, topLine: topLine)

            // Noter och bokstäver: det som spelas samtidigt står rakt under varandra.
            let letterTop = bottomLine + e.below + 10
            var x = left + clefWidth
            var previousX: CGFloat?
            for bar in line.bars {
                let width = CGFloat(bar.width) * cellWidth * scale
                let chords = bar.chords[index]
                let columns = bar.columns
                if chords.isEmpty { previousX = nil } // inget streck över en tom takt
                for chord in chords {
                    let column = bar.column(of: chord, in: columns)
                    let chordX = x + (CGFloat(column) + 0.5) * width / CGFloat(columns.count)
                    draw(chord, x: chordX, clef: staff.clef, bottomLine: bottomLine, topLine: topLine)
                    drawLetters(chord, x: chordX, top: letterTop)
                    if let previousX {
                        drawDash(x: (previousX + chordX) / 2, top: letterTop)
                    }
                    previousX = chordX
                }
                x += width
                if bar.endsBar {
                    strokeLine(from: CGPoint(x: x, y: topLine), to: CGPoint(x: x, y: bottomLine), width: 0.8)
                }
            }
            y = letterTop + CGFloat(e.maxLetters) * letterHeight + 10
        }
    }

    private static func strokeLine(from a: CGPoint, to b: CGPoint, width: CGFloat) {
        let path = UIBezierPath()
        path.move(to: a)
        path.addLine(to: b)
        path.lineWidth = width
        UIColor.black.setStroke()
        path.stroke()
    }

    // MARK: - Tecken

    /// Ritar ett musiktecken så att dess synliga form får given höjd och centreras i punkten.
    private static func drawGlyph(_ glyph: String, height: CGFloat, center: CGPoint) {
        func attributed(_ size: CGFloat) -> NSAttributedString {
            NSAttributedString(string: glyph, attributes: [
                .font: UIFont.systemFont(ofSize: size),
                .foregroundColor: UIColor.black
            ])
        }
        let options: NSStringDrawingOptions = [.usesLineFragmentOrigin, .usesDeviceMetrics]
        let unbounded = CGSize(width: 1000, height: 1000)
        let reference = attributed(100).boundingRect(with: unbounded, options: options, context: nil)
        guard reference.height > 0 else { return }
        let text = attributed(100 * height / reference.height)
        let bounds = text.boundingRect(with: unbounded, options: options, context: nil)
        let origin = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
        text.draw(with: CGRect(origin: origin, size: unbounded), options: .usesLineFragmentOrigin, context: nil)
    }

    private static func drawClef(_ clef: LetterSheet.Clef, x: CGFloat, topLine: CGFloat) {
        switch clef {
        case .treble:
            drawGlyph("\u{1D11E}", height: space * 6.6, center: CGPoint(x: x, y: topLine + space * 2.1))
        case .bass:
            drawGlyph("\u{1D122}", height: space * 3.1, center: CGPoint(x: x, y: topLine + space * 1.5))
        }
    }

    private static func draw(_ chord: LetterSheet.Chord, x: CGFloat, clef: LetterSheet.Clef, bottomLine: CGFloat, topLine: CGFloat) {
        let bottomStep = clef.bottomLineStep
        func yFor(_ s: Int) -> CGFloat { bottomLine - CGFloat(s - bottomStep) * step }
        let up = stemsUp(chord, bottom: bottomStep)
        let headWidth: CGFloat = 9
        let pitches = chord.pitches.sorted { $0.step < $1.step }

        // Toner bredvid varandra (sekunder) läggs på var sin sida om skaftet.
        var offsets = [CGFloat](repeating: 0, count: pitches.count)
        if up {
            for i in pitches.indices.dropFirst() where pitches[i].step - pitches[i - 1].step == 1 && offsets[i - 1] == 0 {
                offsets[i] = headWidth - 1
            }
        } else {
            for i in pitches.indices.reversed().dropFirst() where pitches[i + 1].step - pitches[i].step == 1 && offsets[i + 1] == 0 {
                offsets[i] = -(headWidth - 1)
            }
        }

        // Hjälplinjer.
        let top = bottomStep + 8
        for (i, pitch) in pitches.enumerated() {
            let cx = x + offsets[i]
            var ledger = pitch.step > top ? top + 2 : bottomStep - 2
            while pitch.step > top ? ledger <= pitch.step : ledger >= pitch.step {
                if pitch.step <= top && pitch.step >= bottomStep { break }
                strokeLine(from: CGPoint(x: cx - headWidth * 0.85, y: yFor(ledger)),
                           to: CGPoint(x: cx + headWidth * 0.85, y: yFor(ledger)), width: 0.6)
                ledger += pitch.step > top ? 2 : -2
            }
        }

        // Nothuvuden, punkter och förtecken.
        for (i, pitch) in pitches.enumerated() {
            let center = CGPoint(x: x + offsets[i], y: yFor(pitch.step))
            drawHead(center: center, width: headWidth, hollow: chord.value.isHollow)
            if chord.value.isDotted {
                let dotY = pitch.step % 2 == bottomStep % 2 ? center.y - step : center.y
                UIColor.black.setFill()
                UIBezierPath(ovalIn: CGRect(x: center.x + headWidth / 2 + 1.5, y: dotY - 1.2, width: 2.4, height: 2.4)).fill()
            }
            if let accidental = pitch.accidental {
                let leftEdge = x + (offsets.min() ?? 0) - headWidth / 2
                let glyph: String
                let height: CGFloat
                switch accidental {
                case .sharp: (glyph, height) = ("♯", space * 2.2)
                case .flat: (glyph, height) = ("♭", space * 2.1)
                case .natural: (glyph, height) = ("♮", space * 2.2)
                }
                let shift: CGFloat = accidental == .flat ? -step * 0.4 : 0
                drawGlyph(glyph, height: height, center: CGPoint(x: leftEdge - 4.5, y: center.y + shift))
            }
        }

        // Skaft och flaggor.
        guard chord.value.hasStem, let low = pitches.first, let high = pitches.last else { return }
        let stemX = up ? x + headWidth / 2 - 0.4 : x - headWidth / 2 + 0.4
        let startY = yFor(up ? low.step : high.step)
        let endY = yFor(up ? high.step + stemSteps : low.step - stemSteps)
        strokeLine(from: CGPoint(x: stemX, y: startY), to: CGPoint(x: stemX, y: endY), width: 1)

        UIColor.black.setFill()
        for flag in 0..<chord.value.flags {
            let dir: CGFloat = up ? 1 : -1
            let y0 = endY + dir * CGFloat(flag) * 5
            let flagPath = UIBezierPath()
            flagPath.move(to: CGPoint(x: stemX, y: y0))
            flagPath.addCurve(to: CGPoint(x: stemX + 5.5, y: y0 + dir * 10),
                              controlPoint1: CGPoint(x: stemX + 0.5, y: y0 + dir * 3.5),
                              controlPoint2: CGPoint(x: stemX + 6.5, y: y0 + dir * 5))
            flagPath.addCurve(to: CGPoint(x: stemX, y: y0 + dir * 2.8),
                              controlPoint1: CGPoint(x: stemX + 5, y: y0 + dir * 6.5),
                              controlPoint2: CGPoint(x: stemX + 1, y: y0 + dir * 5))
            flagPath.close()
            flagPath.fill()
        }
    }

    private static func drawHead(center: CGPoint, width: CGFloat, hollow: Bool) {
        let height = space * 0.92
        let path = UIBezierPath(ovalIn: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        path.apply(CGAffineTransform(rotationAngle: -.pi / 9))
        path.apply(CGAffineTransform(translationX: center.x, y: center.y))
        if hollow {
            path.lineWidth = 1.3
            UIColor.black.setStroke()
            path.stroke()
        } else {
            UIColor.black.setFill()
            path.fill()
        }
    }

    private static func drawLetters(_ chord: LetterSheet.Chord, x: CGFloat, top: CGFloat) {
        for (i, pitch) in chord.pitches.reversed().enumerated() {
            let text = NSAttributedString(string: pitch.name, attributes: [
                // Långa namn som Sol♯ blir mindre, så att de inte krockar med grannen.
                .font: UIFont.systemFont(ofSize: pitch.name.count > 3 ? 11 : 13, weight: .bold),
                .foregroundColor: UIColor.black
            ])
            text.draw(at: CGPoint(x: x - text.size().width / 2, y: top + CGFloat(i) * letterHeight))
        }
    }

    private static func drawDash(x: CGFloat, top: CGFloat) {
        let text = NSAttributedString(string: "–", attributes: [
            .font: UIFont.systemFont(ofSize: 11),
            .foregroundColor: UIColor.darkGray
        ])
        text.draw(at: CGPoint(x: x - text.size().width / 2, y: top + 1.5))
    }
}
