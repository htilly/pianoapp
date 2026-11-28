#!/usr/bin/env swift
// Lägger rubrik och bakgrund på råa skärmbilder och skriver färdiga bilder till App Store.
//
//   swift AppStore/Screenshots/tools/compose.swift
//
// Läser raw/<språk>/<enhet>/<namn>.png och skriver <språk>/<enhet>/<nn>-<namn>.png.
// Färgerna kommer från DESIGN.md. Bilderna blir ogenomskinliga, eftersom App Store nekar alfakanal.

import AppKit
import CoreText

struct Caption { let name: String; let en: (String, String); let sv: (String, String) }

let captions = [
    Caption(name: "import",
            en: ("Play the songs you love", "Import your own MIDI files. No per-song fees."),
            sv: ("Spela låtarna du älskar", "Importera egna MIDI-filer. Ingen kostnad per låt.")),
    Caption(name: "practice",
            en: ("Real notes and falling notes", "Learn to read music while you play."),
            sv: ("Riktiga noter och fallande", "Lär dig läsa noter medan du spelar.")),
    Caption(name: "wait",
            en: ("The song waits for you", "It moves on when you hit the right key."),
            sv: ("Låten väntar på dig", "Den går vidare när du träffar rätt.")),
    Caption(name: "library",
            en: ("Your own song library", "Examples included. Add as many songs as you like."),
            sv: ("Ditt eget låtbibliotek", "Exempellåtar ingår. Lägg till hur många du vill.")),
    Caption(name: "print",
            en: ("Print songs as letters", "Letters on paper, with the note above each one."),
            sv: ("Skriv ut låtar som bokstäver", "På papper, med noten ovanför varje bokstav.")),
    Caption(name: "connect",
            en: ("Connect your piano", "MIDI over USB or Bluetooth."),
            sv: ("Anslut ditt piano", "MIDI via USB eller Bluetooth.")),
]

struct Device { let name: String; let size: CGSize; let title: CGFloat; let body: CGFloat; let top: CGFloat; let side: CGFloat; let corner: CGFloat; var source: String? = nil }

let devices = [
    Device(name: "iphone-6.9", size: CGSize(width: 1320, height: 2868), title: 96, body: 50, top: 150, side: 90, corner: 70),
    Device(name: "iphone-6.3", size: CGSize(width: 1206, height: 2622), title: 88, body: 46, top: 137, side: 82, corner: 64, source: "iphone-6.9"),
    Device(name: "ipad-13", size: CGSize(width: 2752, height: 2064), title: 104, body: 54, top: 90, side: 300, corner: 44),
]

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func rounded(_ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    return base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
}

/// Ritar centrerad text och ger tillbaka y-värdet under den. Koordinaterna räknas uppifrån.
func draw(_ string: String, font: NSFont, color: CGColor, top: CGFloat, ctx: CGContext, size: CGSize) -> CGFloat {
    // Långa rubriker krymper så att de får plats med marginal.
    func measure(_ font: NSFont) -> (CTLine, CGFloat, CGFloat, CGFloat) {
        let text = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: NSColor(cgColor: color)!])
        let line = CTLineCreateWithAttributedString(text)
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        return (line, width, ascent, descent)
    }
    var (line, width, ascent, descent) = measure(font)
    let room = size.width - 120
    if width > room {
        let weight: NSFont.Weight = font.fontDescriptor.symbolicTraits.contains(.bold) ? .heavy : .semibold
        (line, width, ascent, descent) = measure(rounded(font.pointSize * room / width, weight))
    }
    ctx.textPosition = CGPoint(x: (size.width - width) / 2, y: size.height - top - ascent)
    CTLineDraw(line, ctx)
    return top + ascent + descent
}

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
var written = 0

for lang in ["en", "sv"] {
    for device in devices {
        var number = 0
        for caption in captions {
            let raw = root.appendingPathComponent("raw/\(lang)/\(device.source ?? device.name)/\(caption.name).png")
            guard let source = NSImage(contentsOf: raw)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            number += 1
            let text = lang == "en" ? caption.en : caption.sv
            let size = device.size
            let ctx = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

            // Sidans bakgrund: Theme.ink högst upp, Theme.inkDeep längst ner.
            let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(0x17142F), color(0x0E0C20)] as CFArray, locations: [0, 1])!
            ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size.height), end: .zero, options: [])

            var y = draw(text.0, font: rounded(device.title, .heavy), color: color(0xF7F2E6), top: device.top, ctx: ctx, size: size)
            y = draw(text.1, font: rounded(device.body, .semibold), color: color(0xFFC93C), top: y + 18, ctx: ctx, size: size)

            // Skärmbilden, skalad till det utrymme som är kvar. Den får sticka ut nertill på iPhone.
            let area = CGRect(x: device.side, y: 0, width: size.width - device.side * 2, height: size.height - y - 70)
            let scale = min(area.width / CGFloat(source.width), area.height / CGFloat(source.height))
            let w = CGFloat(source.width) * scale, h = CGFloat(source.height) * scale
            let rect = CGRect(x: (size.width - w) / 2, y: size.height - y - 60 - h, width: w, height: h)
            let path = CGPath(roundedRect: rect, cornerWidth: device.corner, cornerHeight: device.corner, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 60, color: color(0x000000, 0.55))
            ctx.addPath(path); ctx.setFillColor(color(0x0E0C20)); ctx.fillPath()
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(path); ctx.clip()
            ctx.interpolationQuality = .high
            ctx.draw(source, in: rect)
            ctx.restoreGState()
            ctx.addPath(path); ctx.setStrokeColor(color(0xFFFFFF, 0.14)); ctx.setLineWidth(3); ctx.strokePath()

            let dir = root.appendingPathComponent("\(lang)/\(device.name)")
            try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let out = dir.appendingPathComponent(String(format: "%02d-%@.png", number, caption.name))
            let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
            try! rep.representation(using: .png, properties: [:])!.write(to: out)
            print("skrev \(lang)/\(device.name)/\(out.lastPathComponent)")
            written += 1
        }
    }
}
print("\(written) bilder")
