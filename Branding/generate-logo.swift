#!/usr/bin/env swift
// Ritar Pianoskolas logga och skriver alla filer som hör till den.
// Geometrin finns bara här, så ändra loggan här och kör om skriptet:
//
//     swift Branding/generate-logo.swift
//
// Skriptet körs från repots rot. Regler för hur loggan används finns i DESIGN.md.

import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Färger (samma värden som Theme.swift)

struct RGB {
    let hex: UInt32
    init(_ hex: UInt32) { self.hex = hex }
    var r: CGFloat { CGFloat((hex >> 16) & 0xFF) / 255 }
    var g: CGFloat { CGFloat((hex >> 8) & 0xFF) / 255 }
    var b: CGFloat { CGFloat(hex & 0xFF) / 255 }
    var cg: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
    var svg: String { String(format: "#%06X", hex) }
}

struct LogoPalette {
    var backgroundTop = RGB(0x332E5A)
    var backgroundBottom = RGB(0x0E0C20)
    var keyTop = RGB(0xE2DCCB)
    var keyBottom = RGB(0xF7F2E6)
    var blackKeyTop = RGB(0x14122A)
    var blackKeyBottom = RGB(0x2D2A47)
    var leftTop = RGB(0xFFA566)
    var leftBottom = RGB(0xFF8A3D)
    var rightTop = RGB(0x7DB6FF)
    var rightBottom = RGB(0x4C9BFF)
    var starTop = RGB(0xFFC93C)
    var starBottom = RGB(0xF7A823)
}

/// Gråskala för iOS tonade ikoner: systemet färgar den själv.
let tintedPalette = LogoPalette(
    backgroundTop: RGB(0x000000), backgroundBottom: RGB(0x000000),
    keyTop: RGB(0xC8C8C8), keyBottom: RGB(0xF0F0F0),
    blackKeyTop: RGB(0x000000), blackKeyBottom: RGB(0x1A1A1A),
    leftTop: RGB(0x8C8C8C), leftBottom: RGB(0xA6A6A6),
    rightTop: RGB(0xBDBDBD), rightBottom: RGB(0xD6D6D6),
    starTop: RGB(0xFFFFFF), starBottom: RGB(0xF0F0F0)
)

// MARK: - Geometri på ett rutnät om 1024 × 1024

let keysTop: CGFloat = 660
let whiteKeyWidth: CGFloat = 1024 / 3
let keyGap: CGFloat = 14
let blackKeyWidth: CGFloat = 148
let blackKeyBottom: CGFloat = 880

let barWidth: CGFloat = 150
let barRadius: CGFloat = 44
let hitGap: CGFloat = 26
/// x-mitt för noterna: mitt på den synliga delen av yttertangenterna.
let leftBarCenter: CGFloat = 164
let rightBarCenter: CGFloat = 1024 - 164
let leftBar = CGRect(x: leftBarCenter - barWidth / 2, y: 366, width: barWidth, height: keysTop - hitGap - 366)
let rightBar = CGRect(x: rightBarCenter - barWidth / 2, y: 196, width: barWidth, height: keysTop - hitGap - 196)

let starCenter = CGPoint(x: 512, y: 330)
let starOuter: CGFloat = 158
let starInner: CGFloat = 76

func starPoints() -> [CGPoint] {
    (0..<10).map { i in
        let radius = i % 2 == 0 ? starOuter : starInner
        let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5
        return CGPoint(x: starCenter.x + cos(angle) * radius, y: starCenter.y + sin(angle) * radius)
    }
}

func whiteKeys() -> [CGRect] {
    (0..<3).map { i in
        CGRect(x: CGFloat(i) * whiteKeyWidth + (i == 0 ? 0 : keyGap / 2),
               y: keysTop,
               width: whiteKeyWidth - (i == 1 ? keyGap : keyGap / 2),
               height: 1024 - keysTop)
    }
}

func blackKeys() -> [CGRect] {
    [whiteKeyWidth, whiteKeyWidth * 2].map {
        CGRect(x: $0 - blackKeyWidth / 2, y: keysTop, width: blackKeyWidth, height: blackKeyBottom - keysTop)
    }
}

// MARK: - Rita

func makeContext(width: Int, height: Int, opaque: Bool) -> CGContext {
    let info = opaque ? CGImageAlphaInfo.noneSkipLast.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)!
    // Samma riktning som SVG: y växer nedåt.
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func fill(_ ctx: CGContext, _ path: CGPath, from top: RGB, to bottom: RGB, y0: CGFloat, y1: CGFloat) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                              colors: [top.cg, bottom.cg] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: y0), end: CGPoint(x: 0, y: y1),
                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.restoreGState()
}

func bottomRounded(_ r: CGRect, radius: CGFloat) -> CGPath {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: r.minX, y: r.minY))
    p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
    p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: radius)
    p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.minY), radius: radius)
    p.closeSubpath()
    return p
}

/// Ritar märket på 1024-rutnätet i det aktuella koordinatsystemet.
func drawMark(_ ctx: CGContext, palette p: LogoPalette, background: Bool) {
    if background {
        fill(ctx, CGPath(rect: CGRect(x: 0, y: 0, width: 1024, height: 1024), transform: nil),
             from: p.backgroundTop, to: p.backgroundBottom, y0: 0, y1: 760)
    }
    for key in whiteKeys() {
        fill(ctx, CGPath(rect: key, transform: nil), from: p.keyTop, to: p.keyBottom, y0: keysTop, y1: 1024)
    }
    for key in blackKeys() {
        fill(ctx, bottomRounded(key, radius: 28), from: p.blackKeyTop, to: p.blackKeyBottom, y0: keysTop, y1: blackKeyBottom)
    }
    fill(ctx, CGPath(roundedRect: leftBar, cornerWidth: barRadius, cornerHeight: barRadius, transform: nil),
         from: p.leftTop, to: p.leftBottom, y0: leftBar.minY, y1: leftBar.maxY)
    fill(ctx, CGPath(roundedRect: rightBar, cornerWidth: barRadius, cornerHeight: barRadius, transform: nil),
         from: p.rightTop, to: p.rightBottom, y0: rightBar.minY, y1: rightBar.maxY)
    let star = CGMutablePath()
    star.addLines(between: starPoints())
    star.closeSubpath()
    // Runda spetsar på stjärnan, som övriga appen.
    let rounded = star.copy(strokingWithWidth: 28, lineCap: .round, lineJoin: .round, miterLimit: 1)
    fill(ctx, star, from: p.starTop, to: p.starBottom, y0: starCenter.y - starOuter, y1: starCenter.y + starOuter)
    fill(ctx, rounded, from: p.starTop, to: p.starBottom, y0: starCenter.y - starOuter, y1: starCenter.y + starOuter)
}

func writePNG(_ ctx: CGContext, to path: String) {
    let url = URL(fileURLWithPath: path)
    try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("Kunde inte skriva \(path)") }
    print("skrev \(path)")
}

/// Märket med rundade hörn, utan bakgrund runt om (för appen och launch screen).
func renderRounded(size: Int, to path: String) {
    let ctx = makeContext(width: size, height: size, opaque: false)
    let s = CGFloat(size) / 1024
    ctx.scaleBy(x: s, y: s)
    // Samma mått som iOS ikonform ungefär har.
    ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1024, height: 1024),
                       cornerWidth: 230, cornerHeight: 230, transform: nil))
    ctx.clip()
    drawMark(ctx, palette: LogoPalette(), background: true)
    writePNG(ctx, to: path)
}

func renderIcon(palette: LogoPalette, to path: String) {
    let ctx = makeContext(width: 1024, height: 1024, opaque: true)
    drawMark(ctx, palette: palette, background: true)
    writePNG(ctx, to: path)
}

/// Startskärmens märke i vektor, 160 pt.
func renderLaunchPDF(to path: String) {
    let url = URL(fileURLWithPath: path)
    try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    var box = CGRect(x: 0, y: 0, width: 160, height: 160)
    let ctx = CGContext(url as CFURL, mediaBox: &box, nil)!
    ctx.beginPDFPage(nil)
    ctx.translateBy(x: 0, y: 160)
    ctx.scaleBy(x: 160.0 / 1024, y: -160.0 / 1024)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1024, height: 1024),
                       cornerWidth: 230, cornerHeight: 230, transform: nil))
    ctx.clip()
    drawMark(ctx, palette: LogoPalette(), background: true)
    ctx.endPDFPage()
    ctx.closePDF()
    print("skrev \(path)")
}

/// Märke och ordbild bredvid varandra, på genomskinlig botten. Texten är ljus: bara för mörka ytor.
func renderLockup(to path: String) {
    let height = 400, width = 1500
    let ctx = makeContext(width: width, height: height, opaque: false)
    ctx.saveGState()
    let s: CGFloat = 400 / 1024
    ctx.scaleBy(x: s, y: s)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1024, height: 1024),
                       cornerWidth: 230, cornerHeight: 230, transform: nil))
    ctx.clip()
    drawMark(ctx, palette: LogoPalette(), background: true)
    ctx.restoreGState()

    let base = NSFont.systemFont(ofSize: 190, weight: .heavy)
    let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 190) } ?? base
    let text = NSAttributedString(string: "Pianoskola", attributes: [
        .font: font, .foregroundColor: NSColor(srgbRed: 0xF7 / 255, green: 0xF2 / 255, blue: 0xE6 / 255, alpha: 1),
    ])
    let line = CTLineCreateWithAttributedString(text)
    var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
    _ = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
    ctx.saveGState()
    // Text ritas med y uppåt: vänd tillbaka lokalt.
    ctx.translateBy(x: 460, y: 200 + (ascent - descent) / 2)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
    writePNG(ctx, to: path)
}

// MARK: - SVG

func writeSVG(to path: String) {
    let p = LogoPalette()
    func grad(_ id: String, _ a: RGB, _ b: RGB, _ y0: CGFloat, _ y1: CGFloat) -> String {
        """
            <linearGradient id="\(id)" gradientUnits="userSpaceOnUse" x1="0" y1="\(y0)" x2="0" y2="\(y1)">
              <stop offset="0" stop-color="\(a.svg)"/><stop offset="1" stop-color="\(b.svg)"/>
            </linearGradient>
        """
    }
    func num(_ v: CGFloat) -> String { String(format: "%.1f", v) }
    let starPath = starPoints().map { "\(num($0.x)),\(num($0.y))" }.joined(separator: " ")
    let whites = whiteKeys().map {
        "<rect x=\"\(num($0.minX))\" y=\"\(num($0.minY))\" width=\"\(num($0.width))\" height=\"\(num($0.height))\" fill=\"url(#key)\"/>"
    }.joined(separator: "\n    ")
    let blacks = blackKeys().map {
        "<path d=\"M\(num($0.minX)) \(num($0.minY))H\(num($0.maxX))V\(num($0.maxY - 28))a28 28 0 0 1-28 28H\(num($0.minX + 28))a28 28 0 0 1-28-28Z\" fill=\"url(#black)\"/>"
    }.joined(separator: "\n    ")
    let svg = """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="Pianoskola">
      <defs>
    \(grad("bg", p.backgroundTop, p.backgroundBottom, 0, 760))
    \(grad("key", p.keyTop, p.keyBottom, keysTop, 1024))
    \(grad("black", p.blackKeyTop, p.blackKeyBottom, keysTop, blackKeyBottom))
    \(grad("left", p.leftTop, p.leftBottom, leftBar.minY, leftBar.maxY))
    \(grad("right", p.rightTop, p.rightBottom, rightBar.minY, rightBar.maxY))
    \(grad("star", p.starTop, p.starBottom, starCenter.y - starOuter, starCenter.y + starOuter))
        <clipPath id="shape"><rect width="1024" height="1024" rx="230"/></clipPath>
      </defs>
      <g clip-path="url(#shape)">
        <rect width="1024" height="1024" fill="url(#bg)"/>
        \(whites)
        \(blacks)
        <rect x="\(num(leftBar.minX))" y="\(num(leftBar.minY))" width="\(num(leftBar.width))" height="\(num(leftBar.height))" rx="\(num(barRadius))" fill="url(#left)"/>
        <rect x="\(num(rightBar.minX))" y="\(num(rightBar.minY))" width="\(num(rightBar.width))" height="\(num(rightBar.height))" rx="\(num(barRadius))" fill="url(#right)"/>
        <polygon points="\(starPath)" fill="url(#star)" stroke="url(#star)" stroke-width="28" stroke-linejoin="round"/>
      </g>
    </svg>

    """
    try! svg.write(toFile: path, atomically: true, encoding: .utf8)
    print("skrev \(path)")
}

// MARK: - Skriv filer

let assets = "PianoApp.swiftpm/Sources/App/Assets.xcassets"
renderIcon(palette: LogoPalette(), to: "\(assets)/AppIcon.appiconset/icon-1024.png")
renderIcon(palette: tintedPalette, to: "\(assets)/AppIcon.appiconset/icon-1024-tinted.png")
renderRounded(size: 512, to: "\(assets)/LogoMark.imageset/logo-mark.png")
renderLaunchPDF(to: "\(assets)/LaunchLogo.imageset/launch-logo.pdf")
renderRounded(size: 1024, to: "Branding/logo-mark.png")
renderIcon(palette: LogoPalette(), to: "Branding/logo-icon-1024.png")
renderLockup(to: "Branding/logo-lockup.png")
writeSVG(to: "Branding/logo-mark.svg")
