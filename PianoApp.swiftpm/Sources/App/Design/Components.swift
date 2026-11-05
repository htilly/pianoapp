import SwiftUI

// MARK: - Knappar

/// Den viktigaste knappen på en skärm.
struct GoldButtonStyle: ButtonStyle {
    var large = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(large ? .title3 : .headline, design: .rounded, weight: .bold))
            .foregroundStyle(Theme.onGold)
            .padding(.horizontal, large ? 26 : 18)
            .frame(minHeight: large ? 54 : 44)
            .background(Theme.goldGradient, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
            .contentShape(Capsule())
            .hoverEffect(.lift)
    }
}

/// Knappar som inte är huvudvalet.
struct QuietButtonStyle: ButtonStyle {
    var large = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(large ? .title3 : .headline, design: .rounded, weight: .semibold))
            .foregroundStyle(Theme.ivory)
            .padding(.horizontal, large ? 24 : 16)
            .frame(minHeight: large ? 54 : 44)
            .background(configuration.isPressed ? Theme.surface : Theme.surfaceRaised, in: Capsule())
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
            .contentShape(Capsule())
            .hoverEffect(.highlight)
    }
}

/// Rund knapp med en symbol.
struct RoundButtonStyle: ButtonStyle {
    var diameter: CGFloat = 44
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: diameter * 0.4, weight: .bold, design: .rounded))
            .foregroundStyle(prominent ? Theme.onGold : Theme.ivory)
            .frame(width: diameter, height: diameter)
            .background {
                if prominent {
                    Circle().fill(Theme.goldGradient)
                } else {
                    Circle().fill(configuration.isPressed ? Theme.surface : Theme.surfaceRaised)
                }
            }
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
            .contentShape(Circle())
            .hoverEffect(.lift)
    }
}

/// Av/på-knapp, t.ex. metronom. Lyser guld när den är på.
struct ToggleChip: View {
    let title: LocalizedStringKey
    let systemImage: String
    @Binding var isOn: Bool
    /// Bara symbolen syns; titeln läses upp av VoiceOver.
    var iconOnly = false
    var height: CGFloat = 44

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            ChipLabel(title: iconOnly ? nil : title, systemImage: systemImage, active: isOn, height: height)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? [.isSelected, .isToggle] : .isToggle)
    }
}

/// Utseendet på små val: symbol och eventuell text i en kapsel.
struct ChipLabel: View {
    var title: LocalizedStringKey?
    let systemImage: String
    var active = false
    var height: CGFloat = 44

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
            if let title {
                Text(title).lineLimit(1)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .foregroundStyle(active ? Theme.onGold : Theme.ivory)
        .padding(.horizontal, title == nil ? 0 : 14)
        .frame(minWidth: height, minHeight: height)
        .background {
            if active {
                Capsule().fill(Theme.goldGradient)
            } else {
                Capsule().fill(Theme.surfaceRaised)
            }
        }
        .contentShape(Capsule())
    }
}

// MARK: - Segmentväljare

/// Egen segmentväljare där markeringen glider till det valda alternativet.
struct PillPicker<Value: Hashable>: View {
    struct Item {
        let value: Value
        let title: String
        var systemImage: String?
        /// Färgad prick, används för händerna.
        var dot: Color?
    }

    let label: LocalizedStringKey
    let items: [Item]
    @Binding var selection: Value

    @Namespace private var namespace
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.value) { item in
                let selected = item.value == selection
                Button {
                    withAnimation(.spring(duration: 0.28, bounce: 0.2)) { selection = item.value }
                } label: {
                    HStack(spacing: 6) {
                        if let dot = item.dot {
                            Circle().fill(dot).frame(width: 9, height: 9)
                        }
                        if let icon = item.systemImage {
                            Image(systemName: icon).font(.system(size: 13, weight: .bold))
                        }
                        Text(item.title).lineLimit(1).fixedSize()
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(selected ? Theme.ink : Theme.muted)
                    .padding(.horizontal, 13)
                    .frame(minHeight: 38)
                    .background {
                        if selected {
                            Capsule()
                                .fill(Theme.ivory)
                                .matchedGeometryEffect(id: "selected", in: namespace)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Theme.surface, in: Capsule())
        .opacity(isEnabled ? 1 : 0.55)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

// MARK: - Reglage

/// Reglage i appens stil. Hela höjden går att trycka på, så det är lätt att träffa.
struct PianoSlider: View {
    let label: LocalizedStringKey
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 0.05
    var valueText: LocalizedStringKey?

    @GestureState private var dragging = false

    var body: some View {
        GeometryReader { geo in
            let knob: CGFloat = dragging ? 26 : 22
            let usable = max(1, geo.size.width - knob)
            let fraction = CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
            let x = usable * min(1, max(0, fraction))
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.surfaceRaised).frame(height: 8)
                Capsule().fill(Theme.goldGradient).frame(width: x + knob / 2, height: 8)
                Circle()
                    .fill(Theme.ivory)
                    .frame(width: knob, height: knob)
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                    .offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .animation(.spring(duration: 0.2), value: dragging)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($dragging) { _, state, _ in state = true }
                    .onChanged { drag in
                        let f = Double(min(1, max(0, (drag.location.x - knob / 2) / usable)))
                        let raw = range.lowerBound + f * (range.upperBound - range.lowerBound)
                        value = min(range.upperBound, max(range.lowerBound, (raw / step).rounded() * step))
                    }
            )
        }
        .frame(height: 36)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(valueText ?? "\(Int(value))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }
}

// MARK: - Grupper i inställningar och import

/// En grupp rader med rubrik och förklarande text.
struct PanelGroup<Content: View>: View {
    var title: LocalizedStringKey?
    var footer: LocalizedStringKey?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.ivory)
                    .padding(.horizontal, 4)
            }
            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            if let footer {
                Text(footer)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// En rad i en `PanelGroup`.
struct PanelRow<Content: View>: View {
    var divider = true
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            if divider {
                Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 16)
            }
        }
    }
}

/// Lägger ut sidans innehåll på en läsbar bredd.
struct PanelPage<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                content
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.ink)
    }
}

// MARK: - Stjärnor och status

struct StarsView: View {
    let stars: Int
    var size: CGFloat = 24

    var body: some View {
        HStack(spacing: size * 0.12) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: "star.fill")
                    .foregroundStyle(i < stars ? Theme.gold : Color.white.opacity(0.16))
            }
        }
        .font(.system(size: size))
        .accessibilityElement()
        .accessibilityLabel("\(stars) av 3 stjärnor")
    }
}

/// Visar om pianot är anslutet.
struct MIDIStatusBadge: View {
    @Environment(MIDIManager.self) private var midi
    /// Bara symbol och prick (för smala skärmar).
    var compact = false

    private var name: String {
        midi.isConnected ? (midi.sources.first?.name ?? String(localized: "Piano")) : String(localized: "Inget piano")
    }

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(midi.isConnected ? Palette.correct : Theme.muted.opacity(0.5))
                .frame(width: 9, height: 9)
            if compact {
                Image(systemName: "pianokeys")
            } else {
                Text(name).lineLimit(1)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .foregroundStyle(midi.isConnected ? Theme.ivory : Theme.muted)
        .padding(.horizontal, 13)
        .frame(minHeight: 44)
        .background(Theme.surface, in: Capsule())
        .accessibilityElement()
        .accessibilityLabel(midi.isConnected ? "Piano anslutet: \(name)" : "Inget piano anslutet")
    }
}

// MARK: - Logga

/// Appens märke. Se DESIGN.md för hur det får användas.
struct LogoMark: View {
    var size: CGFloat = 44

    var body: some View {
        Image("LogoMark")
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

// MARK: - Enhetsnamn

enum DeviceName {
    /// "iPaden" eller "iPhonen", för texter om ljud och anslutning.
    /// På andra språk är det bara enhetens namn, och artikeln står i den översatta meningen.
    static var definite: String {
        UIDevice.current.userInterfaceIdiom == .pad ? String(localized: "iPaden") : String(localized: "iPhonen")
    }
    static var genitive: String {
        UIDevice.current.userInterfaceIdiom == .pad ? String(localized: "iPadens") : String(localized: "iPhonens")
    }
}
