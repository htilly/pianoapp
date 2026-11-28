import SwiftUI

/// Visas ovanpå övningsskärmen när låten är slut.
struct ResultView: View {
    let score: Score
    let title: String
    let speed: Double
    var onAgain: () -> Void
    var onSlower: () -> Void
    var onDone: () -> Void

    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealedStars = 0
    @State private var ringProgress = 0.0

    private var short: Bool { vSize == .compact }
    private var narrow: Bool { hSize == .compact }

    var body: some View {
        ZStack {
            Theme.inkDeep.opacity(0.82).ignoresSafeArea()
            ScrollView {
                Group {
                    if short {
                        HStack(alignment: .center, spacing: 28) {
                            summary.frame(maxWidth: .infinity)
                            VStack(spacing: 14) {
                                details
                                buttons
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        VStack(spacing: 22) {
                            summary
                            details
                            buttons
                        }
                    }
                }
                .padding(short ? 18 : (narrow ? 22 : 34))
                .frame(maxWidth: short ? 760 : 560)
                .background(Theme.ink, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
                .padding(14)
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center)
            .scrollBounceBehavior(.basedOnSize)
        }
        .task { await reveal() }
    }

    // MARK: - Delar

    private var summary: some View {
        VStack(spacing: short ? 8 : 14) {
            if score.mode != .listen {
                bigStars
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Theme.gold)
            }
            Text(headline)
                .font(.system(short ? .title : .largeTitle, design: .rounded, weight: .heavy))
                .foregroundStyle(Theme.ivory)
                .multilineTextAlignment(.center)
            Text(title)
                .font(.system(.headline, design: .rounded, weight: .medium))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
    }

    private var bigStars: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                let lit = i < revealedStars
                Image(systemName: "star.fill")
                    .font(.system(size: (short ? 40 : 58) * (i == 1 ? 1.2 : 1)))
                    .foregroundStyle(lit ? Theme.gold : Color.white.opacity(0.12))
                    .scaleEffect(lit ? 1 : 0.8)
                    .offset(y: i == 1 ? -6 : 0)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(score.stars) av 3 stjärnor")
    }

    @ViewBuilder
    private var details: some View {
        if score.mode != .listen {
            HStack(spacing: 16) {
                accuracyRing
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: score.mode == .playAlong ? 2 : 3), spacing: 10) {
                    stat("\(score.hits)", "Rätt", Palette.correct)
                    if score.mode == .playAlong { stat("\(score.misses)", "Missade", Theme.muted) }
                    stat("\(score.wrong)", "Fel tangent", Palette.wrong)
                    stat("\(score.bestStreak)", "Bästa svit", Theme.gold)
                }
            }
            Text(tip)
                .font(.system(.callout, design: .rounded))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var accuracyRing: some View {
        let size: CGFloat = short ? 78 : 104
        return ZStack {
            Circle().stroke(Theme.surfaceRaised, lineWidth: 9)
            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(Theme.gold, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: -2) {
                Text("\(Int((score.accuracy * 100).rounded())) %")
                    .font(.system(short ? .headline : .title3, design: .rounded, weight: .heavy).monospacedDigit())
                    .foregroundStyle(Theme.ivory)
                Text("träffsäkert")
                    .font(.system(size: short ? 9 : 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel("Träffsäkerhet \(Int((score.accuracy * 100).rounded())) procent")
    }

    private func stat(_ value: String, _ label: LocalizedStringKey, _ color: Color) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .heavy).monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.system(.caption, design: .rounded, weight: .medium))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var showSlower: Bool {
        score.mode != .listen && score.stars < 3 && speed > 0.3
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            Button(action: onAgain) {
                Label("Spela igen", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(GoldButtonStyle(large: !short))
            .keyboardShortcut(.defaultAction)

            HStack(spacing: 10) {
                if showSlower {
                    Button(action: onSlower) {
                        Label("Långsammare", systemImage: "tortoise.fill")
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(QuietButtonStyle())
                }
                Button(action: onDone) {
                    Label("Välj ny låt", systemImage: "music.note.list")
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(QuietButtonStyle())
            }
        }
    }

    // MARK: - Texter

    private var headline: LocalizedStringKey {
        if score.mode == .listen { return "Låten är slut" }
        switch score.stars {
        case 3: return "Fantastiskt!"
        case 2: return "Riktigt bra!"
        case 1: return "Bra kämpat!"
        default: return "Bra försök!"
        }
    }

    private var tip: LocalizedStringKey {
        switch score.stars {
        case 3:
            return speed < 1 ? "Prova att höja tempot en bit nästa gång!" : "Du kan den här! Prova Spela med-läget eller en ny låt."
        case 2:
            return "Nästan perfekt. Loopa det svåra stället några gånger."
        default:
            return "Sänk tempot och öva en hand i taget, det är så proffsen gör."
        }
    }

    // MARK: - Animering

    private func reveal() async {
        if reduceMotion {
            revealedStars = score.stars
            ringProgress = score.accuracy
            return
        }
        withAnimation(.easeOut(duration: 0.9)) { ringProgress = score.accuracy }
        for i in 0..<score.stars {
            try? await Task.sleep(nanoseconds: 260_000_000)
            withAnimation(.spring(duration: 0.4, bounce: 0.55)) { revealedStars = i + 1 }
        }
    }
}
