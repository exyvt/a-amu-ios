//
//  Theme.swift
//  a-amusement
//

import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case blue
    case purple
    case green
    case orange
    case pink
    case teal
    case red
    case yellow
    case indigo
    case mint
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .custom: return "Custom"
        default: return rawValue.capitalized
        }
    }

    var color: Color {
        switch self {
        case .blue: return .blue
        case .purple: return .purple
        case .green: return .green
        case .orange: return .orange
        case .pink: return .pink
        case .teal: return .teal
        case .red: return .red
        case .yellow: return .yellow
        case .indigo: return .indigo
        case .mint: return .mint
        case .custom:
            let r = UserDefaults.standard.double(forKey: "accentR")
            let g = UserDefaults.standard.double(forKey: "accentG")
            let b = UserDefaults.standard.double(forKey: "accentB")
            if r == 0 && g == 0 && b == 0 {
                return .blue
            }
            return Color(red: r, green: g, blue: b)
        }
    }
}

enum AppAppearance: Int, CaseIterable, Identifiable {
    case system = 0
    case light = 1
    case dark = 2

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AppBackgroundStyle: Int, CaseIterable, Identifiable {
    case gradient = 0
    case subtle = 1
    case solid = 2
    case glow = 3

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .gradient: return "Gradient"
        case .subtle: return "Subtle"
        case .solid: return "Solid"
        case .glow: return "Glow"
        }
    }
}

enum AppFontOption: String, CaseIterable, Identifiable {
    case system
    case rounded
    case serif
    case monospaced
    case avenirNext = "AvenirNext-Regular"
    case avenirNextCondensed = "AvenirNextCondensed-Regular"
    case georgia = "Georgia"
    case palatino = "Palatino-Roman"
    case timesNewRoman = "TimesNewRomanPSMT"
    case didot = "Didot"
    case optima = "Optima-Regular"
    case futura = "Futura-Medium"
    case gillSans = "GillSans"
    case helveticaNeue = "HelveticaNeue"
    case verdana = "Verdana"
    case trebuchet = "TrebuchetMS"
    case courierNew = "CourierNewPSMT"
    case menlo = "Menlo-Regular"
    case americanTypewriter = "AmericanTypewriter"
    case copperplate = "Copperplate"
    case chalkboard = "ChalkboardSE-Regular"
    case markerFelt = "MarkerFelt-Wide"
    case noteworthy = "Noteworthy-Bold"
    case bradleyHand = "BradleyHandITCTT-Bold"
    case snellRoundhand = "SnellRoundhand"
    case papyrus = "Papyrus"
    case zapfino = "Zapfino"
    case baskerville = "Baskerville"
    case bodoni = "BodoniSvtyTwoITCTT-Book"
    case rockwell = "Rockwell"
    case helvetica = "Helvetica"
    case arial = "ArialMT"
    case courier = "Courier"
    case times = "Times-Roman"
    case chalkduster = "Chalkduster"
    case partyLet = "PartyLetPlain"
    case savoye = "SavoyeLetPlain"
    case appleSDGothic = "AppleSDGothicNeo-Regular"
    case pingFang = "PingFangTC-Regular"
    case zapfDingbats = "ZapfDingbatsITC"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .rounded: return "System Rounded"
        case .serif: return "System Serif"
        case .monospaced: return "System Monospaced"
        case .avenirNext: return "Avenir Next"
        case .avenirNextCondensed: return "Avenir Next Condensed"
        case .georgia: return "Georgia"
        case .palatino: return "Palatino"
        case .timesNewRoman: return "Times New Roman"
        case .didot: return "Didot"
        case .optima: return "Optima"
        case .futura: return "Futura"
        case .gillSans: return "Gill Sans"
        case .helveticaNeue: return "Helvetica Neue"
        case .verdana: return "Verdana"
        case .trebuchet: return "Trebuchet MS"
        case .courierNew: return "Courier New"
        case .menlo: return "Menlo"
        case .americanTypewriter: return "American Typewriter"
        case .copperplate: return "Copperplate"
        case .chalkboard: return "Chalkboard"
        case .markerFelt: return "Marker Felt"
        case .noteworthy: return "Noteworthy"
        case .bradleyHand: return "Bradley Hand"
        case .snellRoundhand: return "Snell Roundhand"
        case .papyrus: return "Papyrus"
        case .zapfino: return "Zapfino"
        case .baskerville: return "Baskerville"
        case .bodoni: return "Bodoni 72"
        case .rockwell: return "Rockwell"
        case .helvetica: return "Helvetica"
        case .arial: return "Arial"
        case .courier: return "Courier"
        case .times: return "Times"
        case .chalkduster: return "Chalkduster"
        case .partyLet: return "Party LET"
        case .savoye: return "Savoye LET"
        case .appleSDGothic: return "Apple SD Gothic Neo"
        case .pingFang: return "PingFang TC"
        case .zapfDingbats: return "Zapf Dingbats"
        }
    }

    func font(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch self {
        case .system:
            return .system(size: size, weight: weight)
        case .rounded:
            return .system(size: size, weight: weight, design: .rounded)
        case .serif:
            return .system(size: size, weight: weight, design: .serif)
        case .monospaced:
            return .system(size: size, weight: weight, design: .monospaced)
        default:
            return .custom(rawValue, size: size).weight(weight)
        }
    }

    /// Preview name shown in pickers.
    var previewName: String { displayName }
}

struct AccentGradientBackground: View {
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("backgroundStyle") private var style: AppBackgroundStyle = .gradient
    @AppStorage("gradientIntensity") private var intensity: Double = 0.7
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let accent = theme.color
        let k = max(0, min(1, intensity))
        Group {
            switch style {
            case .solid:
                (scheme == .dark
                    ? Color(red: 0.04, green: 0.04, blue: 0.07)
                    : Color(red: 0.97, green: 0.98, blue: 1.0))
                    .ignoresSafeArea()
            case .subtle:
                LinearGradient(
                    colors: scheme == .dark
                        ? [Color(red: 0.05, green: 0.05, blue: 0.08), accent.opacity(0.22 * k), Color(red: 0.03, green: 0.03, blue: 0.06)]
                        : [Color.white, accent.opacity(0.12 * k), Color(red: 0.96, green: 0.97, blue: 1.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            case .gradient:
                LinearGradient(
                    colors: scheme == .dark
                        ? [Color(red: 0.05, green: 0.05, blue: 0.08), accent.opacity(0.5 * k), Color(red: 0.02, green: 0.02, blue: 0.05)]
                        : [Color.white, accent.opacity(0.28 * k), Color(red: 0.96, green: 0.97, blue: 1.0)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            case .glow:
                ZStack {
                    (scheme == .dark
                        ? Color(red: 0.04, green: 0.04, blue: 0.07)
                        : Color(red: 0.97, green: 0.98, blue: 1.0))
                    RadialGradient(
                        colors: [accent.opacity(0.55 * k), accent.opacity(0.16 * k), .clear],
                        center: .top,
                        startRadius: 10,
                        endRadius: 520
                    )
                }
                .ignoresSafeArea()
            }
        }
    }
}

// MARK: - Adaptive layout helpers for iPad / iPhone Duo

extension View {
    /// Constrain content to a readable width on large screens (iPad / Duo open).
    func readableWidth(_ max: CGFloat = 760) -> some View {
        self
            .frame(maxWidth: max)
            .frame(maxWidth: .infinity)
    }

    /// Returns true-ish adaptation: use horizontal size class via environment.
}
