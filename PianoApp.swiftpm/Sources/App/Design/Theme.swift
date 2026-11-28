import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Appens utseende: en konsertscen på natten. Guld betyder "gör det här",
/// blått och orange är alltid händerna, och grönt/rosa är alltid rätt/fel.
enum Theme {
    static let inkDeep = Color(hex: 0x0E0C20)
    static let ink = Color(hex: 0x17142F)
    static let surface = Color(hex: 0x231F42)
    static let surfaceRaised = Color(hex: 0x332E5A)
    static let line = Color.white.opacity(0.09)
    /// Linjerna i notsystemet: elfenben dämpad mot `ink`, utan genomskinlighet.
    static let staffLine = Color(hex: 0x8A8690)

    static let ivory = Color(hex: 0xF7F2E6)
    static let muted = Color(hex: 0xF7F2E6).opacity(0.64)

    static let gold = Color(hex: 0xFFC93C)
    static let goldDeep = Color(hex: 0xF7A823)
    static let onGold = Color(hex: 0x2B1F00)

    static let goldGradient = LinearGradient(colors: [gold, goldDeep], startPoint: .top, endPoint: .bottom)
    static let page = LinearGradient(colors: [ink, inkDeep], startPoint: .top, endPoint: .bottom)
}

/// Färger för noter och tangenter.
enum Palette {
    static let right = Color(hex: 0x4C9BFF)         // höger hand: blå
    static let left = Color(hex: 0xFF8A3D)          // vänster hand: orange
    static let accompaniment = Color(hex: 0x8D8AA8)
    static let correct = Color(hex: 0x3DDC97)
    static let wrong = Color(hex: 0xFF5470)
    static let background = Theme.inkDeep

    static func color(for part: Part) -> Color {
        switch part {
        case .right: return right
        case .left: return left
        case .accompaniment: return accompaniment
        }
    }
}

extension View {
    /// Gemensamt utseende för skärmar som visas som ark.
    func pianoSheet() -> some View {
        self
            .fontDesign(.rounded)
            .tint(Theme.gold)
            .preferredColorScheme(.dark)
            .presentationBackground(Theme.ink)
    }

    /// Mörk navigeringsrad i ark.
    func pianoNavigationBar() -> some View {
        self
            .toolbarBackground(Theme.ink, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}
