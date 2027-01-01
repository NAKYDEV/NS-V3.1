import SwiftUI
import UIKit
import ImageIO
import AVFoundation
import PhotosUI

enum NSV3Tab: Int, CaseIterable, Identifiable {
    case home
    case functions
    case community
    case compatibility
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home: return "Inicio"
        case .functions: return "Funciones"
        case .community: return NSV3CommunityText.s("Comunidad", "Community")
        case .compatibility: return "Compatibilidad"
        case .settings: return "Ajustes"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .functions: return "sparkles"
        case .community: return "person.2.fill"
        case .compatibility: return "checkmark.shield"
        case .settings: return "gearshape"
        }
    }
}

enum NSV3HoloPreviewKind: String, Equatable {
    case armas
    case personaje

    var title: String {
        switch self {
        case .armas: return "Holo armas"
        case .personaje: return "Holo personaje"
        }
    }

    var subtitle: String {
        switch self {
        case .armas:
            return "Arma con animación de colores generada"
        case .personaje:
            return "Personaje completo apuntando · acabado verde"
        }
    }

    var warning: String? {
        switch self {
        case .armas:
            return "BAJO REVISIÓN · USAR BAJO TU PROPIO RIESGO"
        case .personaje:
            return nil
        }
    }

    var accent: Color {
        switch self {
        case .armas:
            return Color(red: 0.48, green: 0.82, blue: 1.0)
        case .personaje:
            return NSV3Theme.activeGreen
        }
    }
}

enum NSV3HoloPalette {
    static let armas: [Color] = [
        Color(red: 0.25, green: 0.95, blue: 1.0),
        Color(red: 0.58, green: 0.45, blue: 1.0),
        Color(red: 1.0, green: 0.35, blue: 0.78),
        Color(red: 1.0, green: 0.80, blue: 0.28),
        Color(red: 0.32, green: 1.0, blue: 0.62),
        Color(red: 0.25, green: 0.95, blue: 1.0)
    ]

    static let personaje: [Color] = [
        Color(red: 0.25, green: 1.0, blue: 0.55),
        Color(red: 0.64, green: 1.0, blue: 0.82),
        Color(red: 0.10, green: 0.72, blue: 0.42),
        Color(red: 0.72, green: 1.0, blue: 0.82)
    ]
}

struct NSV3HoloSheetContext: Identifiable {
    let id = UUID()
    let kind: NSV3HoloPreviewKind
    let patch: NSV3PatchInfo?
    let isActive: Bool
}

struct NSV3HoloInlinePreview: View {
    let kind: NSV3HoloPreviewKind
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title.uppercased())
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.4)
                        .foregroundStyle(kind.accent)
                    Text(kind.subtitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Button(action: onOpen) {
                    Label("Vista previa", systemImage: "eye")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(kind.accent.opacity(0.22)))
                        .overlay(
                            Capsule()
                                .strokeBorder(kind.accent.opacity(0.45), lineWidth: 0.7)
                        )
                }
                .buttonStyle(NSV3PressStyle())
            }
            NSV3HoloArtwork(kind: kind)
                .frame(maxWidth: .infinity)
                .frame(height: kind == .armas ? 96 : 156)
            if kind == .armas {
                HStack(spacing: 5) {
                    ForEach(0..<NSV3HoloPalette.armas.count, id: \.self) { index in
                        Circle()
                            .fill(NSV3HoloPalette.armas[index])
                            .frame(width: 5, height: 5)
                    }
                    Text("Animación de colores generada")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
            } else {
                Text("Vista previa ilustrativa: silueta completa con brazo apuntando.")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(12)
        .nsv3Glass(radius: 22)
    }
}

struct NSV3HoloPreviewPanel: View {
    let kind: NSV3HoloPreviewKind

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                Text(kind.title.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(kind.accent)
                Spacer(minLength: 4)
                Text("VISTA PREVIA ILUSTRATIVA")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.42))
            }
            NSV3HoloArtwork(kind: kind)
                .frame(maxWidth: .infinity)
                .frame(height: kind == .armas ? 150 : 260)
            if kind == .armas {
                HStack(spacing: 5) {
                    ForEach(0..<NSV3HoloPalette.armas.count, id: \.self) { index in
                        Circle()
                            .fill(NSV3HoloPalette.armas[index])
                            .frame(width: 5, height: 5)
                    }
                    Text("Animación de colores aplicada sobre el arma")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
            } else {
                Text("Personaje completo apuntando · acabado verde")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Text("Vista previa ilustrativa; el resultado final dentro de Free Fire puede variar.")
                .font(.system(size: 9.5))
                .foregroundStyle(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .nsv3Glass(radius: 22)
    }
}

struct NSV3HoloPreviewSheet: View {
    let context: NSV3HoloSheetContext
    var onApply: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var submitted = false

    private var canApply: Bool {
        context.patch != nil && onApply != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("VISTA PREVIA · HOLO")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(context.kind.accent)
                    Text(context.kind.title)
                        .font(.system(size: 27, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(context.kind.subtitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                }
                NSV3HoloArtwork(kind: context.kind)
                    .frame(maxWidth: .infinity)
                    .frame(height: context.kind == .armas ? 210 : 300)
                if let warning = context.kind.warning {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 13, weight: .bold))
                        Text(warning)
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(0.4)
                    }
                    .foregroundStyle(NSV3Theme.warm)
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(NSV3Theme.warm.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(NSV3Theme.warm.opacity(0.38), lineWidth: 1)
                            )
                    )
                }
                Text("Vista previa ilustrativa: es un ejemplo de cómo se vería el efecto antes de aplicarlo. El resultado final dentro de Free Fire puede variar.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
                if let patch = context.patch {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PARCHE")
                            .font(.system(size: 9.5, weight: .semibold))
                            .tracking(1.2)
                            .foregroundStyle(.white.opacity(0.45))
                        Text(patch.displayTitle)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                        Text(context.isActive
                             ? "Actualmente activo. Al desactivarlo se restauran los archivos originales."
                             : "Se aplicará a Free Fire Normal.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.58))
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .nsv3Glass(radius: 18)
                }
                if canApply {
                    Button {
                        guard !submitted else { return }
                        submitted = true
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onApply?()
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: context.isActive ? "arrow.uturn.backward.circle.fill" : "bolt.fill")
                            Text(context.isActive ? "Desactivar parche" : "Aplicar parche")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.84))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(context.kind.accent)
                        )
                    }
                    .buttonStyle(NSV3PressStyle())
                }
                Button(context.patch == nil ? "Cerrar" : "Cancelar") {
                    dismiss()
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
            }
            .padding(20)
        }
        .background(Color(red: 0.035, green: 0.04, blue: 0.085).ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}

struct NSV3HoloArtwork: View {
    let kind: NSV3HoloPreviewKind

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
            let seconds = context.date.timeIntervalSinceReferenceDate
            let phase = seconds.truncatingRemainder(dividingBy: 6) / 6
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.02, green: 0.04, blue: 0.10),
                                kind == .armas
                                    ? Color(red: 0.06, green: 0.11, blue: 0.22)
                                    : Color(red: 0.02, green: 0.12, blue: 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                NSV3HoloGridBackground(accent: kind.accent)
                if kind == .armas {
                    NSV3HoloRifleArtwork(phase: phase)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                } else {
                    NSV3HoloCharacterArtwork(phase: phase)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                }
                NSV3HoloScanlinesOverlay()
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(kind.accent.opacity(0.35), lineWidth: 1)
            )
        }
    }
}

struct NSV3HoloGridBackground: View {
    let accent: Color

    var body: some View {
        Canvas { context, size in
            var path = Path()
            var x: CGFloat = 0
            while x <= size.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                x += 24
            }
            var y: CGFloat = 0
            while y <= size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += 24
            }
            context.stroke(path, with: .color(accent.opacity(0.09)), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }
}

struct NSV3HoloScanlinesOverlay: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            var y: CGFloat = 0
            while y <= size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += 4
            }
            context.stroke(path, with: .color(Color.white.opacity(0.035)), lineWidth: 0.6)
        }
        .allowsHitTesting(false)
    }
}

struct NSV3HoloRifleArtwork: View {
    let phase: Double

    var body: some View {
        let colors = NSV3HoloPalette.armas
        ZStack {
            Ellipse()
                .fill(colors[1].opacity(0.22))
                .blur(radius: 24)
                .padding(.horizontal, 26)
                .padding(.vertical, 18)
            Rectangle()
                .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                .hueRotation(.degrees(phase * 360))
                .mask { NSV3HoloRifleMask() }
                .blur(radius: 11)
                .opacity(0.65)
            Rectangle()
                .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                .hueRotation(.degrees(phase * 360))
                .mask { NSV3HoloRifleMask() }
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.80),
                            Color.white.opacity(0.0),
                            Color.white.opacity(0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .mask { NSV3HoloRifleMask() }
                .opacity(0.55)
            ZStack {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.0),
                                Color.white.opacity(0.72),
                                Color.white.opacity(0.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 70)
                    .offset(x: (phase - 0.5) * 300)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .mask { NSV3HoloRifleMask() }
        }
    }
}

struct NSV3HoloCharacterArtwork: View {
    let phase: Double

    var body: some View {
        let colors = NSV3HoloPalette.personaje
        let pulse = 0.84 + 0.16 * sin(phase * 2 * Double.pi)
        ZStack {
            Ellipse()
                .fill(colors[0].opacity(0.22))
                .blur(radius: 26)
                .padding(.horizontal, 34)
                .padding(.vertical, 28)
            Rectangle()
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .hueRotation(.degrees(sin(phase * 2 * Double.pi) * 16))
                .mask { NSV3HoloPointingCharacterMask() }
                .blur(radius: 12)
                .opacity(0.55 * pulse)
            Rectangle()
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .hueRotation(.degrees(sin(phase * 2 * Double.pi) * 16))
                .mask { NSV3HoloPointingCharacterMask() }
                .opacity(pulse)
        }
    }
}

struct NSV3HoloRifleMask: View {
    var body: some View {
        GeometryReader { proxy in
            let s = min(proxy.size.width / 320, proxy.size.height / 140)
            let ox = (proxy.size.width - 320 * s) / 2
            let oy = (proxy.size.height - 140 * s) / 2
            ZStack(alignment: .topLeading) {
                NSV3HoloStockShape()
                    .fill(Color.white)
                    .frame(width: 58 * s, height: 52 * s)
                    .offset(x: ox + 6 * s, y: oy + 36 * s)
                RoundedRectangle(cornerRadius: 4 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 104 * s, height: 40 * s)
                    .offset(x: ox + 52 * s, y: oy + 46 * s)
                Capsule()
                    .fill(Color.white)
                    .frame(width: 140 * s, height: 10 * s)
                    .offset(x: ox + 150 * s, y: oy + 53 * s)
                RoundedRectangle(cornerRadius: 3 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 24 * s, height: 24 * s)
                    .offset(x: ox + 284 * s, y: oy + 46 * s)
                RoundedRectangle(cornerRadius: 4 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 86 * s, height: 20 * s)
                    .offset(x: ox + 150 * s, y: oy + 44 * s)
                RoundedRectangle(cornerRadius: 3 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 52 * s, height: 14 * s)
                    .offset(x: ox + 100 * s, y: oy + 30 * s)
                Capsule()
                    .fill(Color.white)
                    .frame(width: 30 * s, height: 8 * s)
                    .offset(x: ox + 109 * s, y: oy + 23 * s)
                RoundedRectangle(cornerRadius: 5 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 28 * s, height: 46 * s)
                    .rotationEffect(.degrees(-14))
                    .offset(x: ox + 145 * s, y: oy + 82 * s)
                RoundedRectangle(cornerRadius: 5 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 22 * s, height: 42 * s)
                    .rotationEffect(.degrees(16))
                    .offset(x: ox + 82 * s, y: oy + 82 * s)
                Capsule()
                    .stroke(Color.white, lineWidth: max(1.5 * s, 0.7))
                    .frame(width: 28 * s, height: 19 * s)
                    .offset(x: ox + 108 * s, y: oy + 84 * s)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }
}

struct NSV3HoloPointingCharacterMask: View {
    var body: some View {
        GeometryReader { proxy in
            let s = min(proxy.size.width / 250, proxy.size.height / 340)
            let ox = (proxy.size.width - 250 * s) / 2
            let oy = (proxy.size.height - 340 * s) / 2
            ZStack(alignment: .topLeading) {
                Circle()
                    .fill(Color.white)
                    .frame(width: 48 * s, height: 48 * s)
                    .offset(x: ox + 86 * s, y: oy + 12 * s)
                RoundedRectangle(cornerRadius: 7 * s, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 22 * s, height: 20 * s)
                    .offset(x: ox + 99 * s, y: oy + 56 * s)
                NSV3HoloTorsoShape()
                    .fill(Color.white)
                    .frame(width: 84 * s, height: 104 * s)
                    .offset(x: ox + 68 * s, y: oy + 68 * s)
                NSV3HoloPointingArmShape()
                    .fill(Color.white)
                    .frame(width: 88 * s, height: 30 * s)
                    .offset(x: ox + 126 * s, y: oy + 64 * s)
                Circle()
                    .fill(Color.white)
                    .frame(width: 18 * s, height: 18 * s)
                    .offset(x: ox + 200 * s, y: oy + 56 * s)
                Capsule()
                    .fill(Color.white)
                    .frame(width: 32 * s, height: 6 * s)
                    .offset(x: ox + 210 * s, y: oy + 55 * s)
                Capsule()
                    .fill(Color.white)
                    .frame(width: 17 * s, height: 80 * s)
                    .rotationEffect(.degrees(18))
                    .offset(x: ox + 35 * s, y: oy + 78 * s)
                Capsule()
                    .fill(Color.white)
                    .frame(width: 24 * s, height: 152 * s)
                    .rotationEffect(.degrees(7))
                    .offset(x: ox + 70 * s, y: oy + 160 * s)
                Capsule()
                    .fill(Color.white)
                    .frame(width: 24 * s, height: 152 * s)
                    .rotationEffect(.degrees(-7))
                    .offset(x: ox + 123 * s, y: oy + 160 * s)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }
}

struct NSV3HoloStockShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(
                x: rect.minX + x * rect.width,
                y: rect.minY + y * rect.height
            )
        }
        path.move(to: point(0.06, 0.24))
        path.addLine(to: point(0.44, 0.05))
        path.addLine(to: point(0.62, 0.10))
        path.addLine(to: point(0.60, 0.72))
        path.addLine(to: point(0.47, 0.95))
        path.addLine(to: point(0.27, 0.80))
        path.addLine(to: point(0.06, 0.70))
        path.closeSubpath()
        return path
    }
}

struct NSV3HoloTorsoShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(
                x: rect.minX + x * rect.width,
                y: rect.minY + y * rect.height
            )
        }
        path.move(to: point(0.20, 0.03))
        path.addLine(to: point(0.80, 0.03))
        path.addLine(to: point(0.94, 0.55))
        path.addLine(to: point(0.76, 0.75))
        path.addLine(to: point(0.63, 0.95))
        path.addLine(to: point(0.37, 0.95))
        path.addLine(to: point(0.24, 0.75))
        path.addLine(to: point(0.06, 0.55))
        path.closeSubpath()
        return path
    }
}

struct NSV3HoloPointingArmShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(
                x: rect.minX + x * rect.width,
                y: rect.minY + y * rect.height
            )
        }
        path.move(to: point(0.00, 0.30))
        path.addLine(to: point(0.68, 0.04))
        path.addLine(to: point(0.92, 0.30))
        path.addLine(to: point(0.88, 0.52))
        path.addLine(to: point(0.60, 0.72))
        path.addLine(to: point(0.00, 0.96))
        path.closeSubpath()
        return path
    }
}

enum NSV3Theme {
    static let accents: [Color] = [
        Color(red: 0.62, green: 0.34, blue: 1.00),
        Color(red: 0.28, green: 0.82, blue: 1.00),
        Color(red: 0.98, green: 0.37, blue: 0.63),
        Color(red: 0.30, green: 0.92, blue: 0.65),
        Color(red: 0.98, green: 0.72, blue: 0.28)
    ]

    static let accentNames = ["Violeta", "Cian", "Rosa", "Esmeralda", "Dorado"]
    static let activeGreen = Color(red: 0.24, green: 0.95, blue: 0.56)
    static let alertRed = Color(red: 1.00, green: 0.31, blue: 0.37)
    static let mint = Color(red: 0.63, green: 1.00, blue: 0.84)
    static let warm = Color(red: 1.00, green: 0.80, blue: 0.60)

    static func accent(_ index: Int, customHex: String = "") -> Color {
        if let custom = color(hex: customHex) { return custom }
        let clamped = min(max(index, 0), accents.count - 1)
        return accents[clamped]
    }

    static func color(hex: String) -> Color? {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let number = UInt64(value, radix: 16) else { return nil }
        return Color(
            red: Double((number >> 16) & 0xFF) / 255.0,
            green: Double((number >> 8) & 0xFF) / 255.0,
            blue: Double(number & 0xFF) / 255.0
        )
    }

    static func hexString(from color: Color) -> String? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
        return String(
            format: "#%02X%02X%02X",
            Int(round(min(max(red, 0), 1) * 255)),
            Int(round(min(max(green, 0), 1) * 255)),
            Int(round(min(max(blue, 0), 1) * 255))
        )
    }
}

struct NSV3AmbientBackground: View {
    let accent: Color
    let animated: Bool
    @State private var drift = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.06, blue: 0.14),
                        Color(red: 0.12, green: 0.05, blue: 0.14),
                        Color(red: 0.03, green: 0.05, blue: 0.09)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(accent.opacity(0.56))
                    .frame(width: proxy.size.width * 1.1, height: proxy.size.width * 1.1)
                    .blur(radius: 65)
                    .offset(
                        x: drift ? proxy.size.width * 0.30 : -proxy.size.width * 0.35,
                        y: drift ? -proxy.size.height * 0.28 : -proxy.size.height * 0.40
                    )
                Circle()
                    .fill(accent.opacity(0.30))
                    .frame(width: proxy.size.width * 1.0, height: proxy.size.width * 1.0)
                    .blur(radius: 70)
                    .offset(
                        x: drift ? -proxy.size.width * 0.30 : proxy.size.width * 0.30,
                        y: drift ? proxy.size.height * 0.20 : -proxy.size.height * 0.20
                    )
                Circle()
                    .fill(accent.opacity(0.24))
                    .frame(width: proxy.size.width * 0.9, height: proxy.size.width * 0.9)
                    .blur(radius: 80)
                    .offset(
                        x: drift ? -proxy.size.width * 0.25 : proxy.size.width * 0.25,
                        y: drift ? proxy.size.height * 0.36 : proxy.size.height * 0.18
                    )
                NSV3ParticleField(accent: accent, animated: animated)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .ignoresSafeArea()
        .onAppear { drift = true }
        .animation(
            animated ? .easeInOut(duration: 9).repeatForever(autoreverses: true) : nil,
            value: drift
        )
    }
}

/// Fondo global de la app: ambiente NS V3, red de átomos o un GIF animado
/// descargado desde Zyron. La selección se guarda en `nsv3.background`.
struct NSV3AppBackground: View {
    let accent: Color
    let animations: Bool
    @AppStorage("nsv3.background") private var selectedBackground = ""
    @AppStorage("nsv3.backgroundCatalogRevision") private var backgroundCatalogRevision = 0.0

    private var selectedURL: URL? {
        _ = backgroundCatalogRevision
        guard !selectedBackground.isEmpty,
              selectedBackground != "atoms",
              let info = NSV3AppBackgrounds.entries.first(where: { $0.id == selectedBackground }),
              let url = NSV3Backgrounds.fileURL(for: info),
              FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        return url
    }

    var body: some View {
        ZStack {
            if selectedBackground == "atoms" {
                LinearGradient(
                    colors: [
                        Color(red: 0.025, green: 0.045, blue: 0.11),
                        Color(red: 0.085, green: 0.035, blue: 0.14),
                        Color(red: 0.02, green: 0.04, blue: 0.075)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                NSV3AtomNetworkBackground(accent: accent, animated: animations)
            } else if let url = selectedURL {
                Color.black
                NSV3GIFBackgroundView(url: url, animated: animations)
                    .ignoresSafeArea()
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.24),
                        Color.black.opacity(0.10),
                        Color.black.opacity(0.42)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            } else {
                NSV3AmbientBackground(accent: accent, animated: animations)
                    .id(animations)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }
}

struct NSV3AtomNetworkBackground: View {
    let accent: Color
    let animated: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !animated)) { context in
            Canvas { graphics, size in
                let time = animated ? context.date.timeIntervalSinceReferenceDate : 14.0
                let nodeCount = 28
                let limit = min(size.width, size.height) * 0.19
                var nodes: [CGPoint] = []
                nodes.reserveCapacity(nodeCount)

                for index in 0..<nodeCount {
                    let seed = Double(index)
                    let speed = 0.035 + (seed.truncatingRemainder(dividingBy: 6.0) * 0.0035)
                    let xPhase = time * speed + seed * 2.37
                    let yPhase = time * speed * 0.83 + seed * 1.73
                    let x = CGFloat(0.5 + 0.41 * sin(xPhase) + 0.055 * cos(yPhase * 1.3)) * size.width
                    let y = CGFloat(0.5 + 0.42 * cos(yPhase) + 0.050 * sin(xPhase * 1.2)) * size.height
                    nodes.append(CGPoint(x: x, y: y))
                }

                var links = Path()
                for first in 0..<nodeCount {
                    for second in (first + 1)..<nodeCount {
                        let a = nodes[first]
                        let b = nodes[second]
                        let distance = hypot(a.x - b.x, a.y - b.y)
                        guard distance < limit else { continue }
                        links.move(to: a)
                        links.addLine(to: b)
                    }
                }
                graphics.stroke(
                    links,
                    with: .color(accent.opacity(0.24)),
                    lineWidth: 0.85
                )

                for index in 0..<nodeCount {
                    let point = nodes[index]
                    let pulse = 0.5 + 0.5 * sin(time * 0.9 + Double(index) * 1.7)
                    let coreRadius = CGFloat(1.5 + Double(index % 4) * 0.42)
                    let haloRadius = coreRadius + CGFloat(3.0 + pulse * 3.6)
                    let halo = CGRect(
                        x: point.x - haloRadius,
                        y: point.y - haloRadius,
                        width: haloRadius * 2,
                        height: haloRadius * 2
                    )
                    graphics.fill(
                        Path(ellipseIn: halo),
                        with: .color(accent.opacity(0.06 + pulse * 0.08))
                    )
                    let core = CGRect(
                        x: point.x - coreRadius,
                        y: point.y - coreRadius,
                        width: coreRadius * 2,
                        height: coreRadius * 2
                    )
                    graphics.fill(
                        Path(ellipseIn: core),
                        with: .color(Color.white.opacity(0.56 + pulse * 0.28))
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct NSV3ParticleField: View {
    let accent: Color
    let animated: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !animated)) { context in
            Canvas { graphics, size in
                let time = context.date.timeIntervalSinceReferenceDate
                for index in 0..<22 {
                    let seed = Double(index)
                    let speed = 0.035 + (seed.truncatingRemainder(dividingBy: 5.0) * 0.005)
                    let phaseX = time * speed + seed * 2.7
                    let phaseY = time * speed * 0.82 + seed * 1.9
                    let waveX = 0.5 + 0.5 * sin(phaseX)
                    let waveY = 0.5 + 0.5 * cos(phaseY)
                    let x = CGFloat(waveX) * size.width
                    let y = CGFloat(waveY) * size.height
                    let radius = CGFloat(1.0 + Double(index % 4) * 0.55)
                    let glowPhase = time * 0.31 + seed
                    let glow = 0.10 + 0.14 * abs(sin(glowPhase))
                    let diameter = radius * 2.0
                    let originX = x - radius
                    let originY = y - radius
                    let rect = CGRect(x: originX, y: originY, width: diameter, height: diameter)
                    let shading = GraphicsContext.Shading.color(accent.opacity(glow))
                    graphics.fill(Path(ellipseIn: rect), with: shading)
                }
            }
        }
        .allowsHitTesting(false)
        .blendMode(.screen)
        .accessibilityHidden(true)
    }
}

@MainActor
final class NSV3SyncCenter: ObservableObject {
    @Published var online: Bool? = nil
    @Published var isSyncing = false
    @Published var installed: Int
    @Published var lastSyncError: String?
    let total = NSV3Patches.entries.count

    init() {
        installed = NSV3Patches.installedCount()
    }

    var cloudReady: Bool { installed >= total && lastSyncError == nil }

    func autoSync(session: NSV3Session?) async {
        guard let session else { return }
        await ping(session: session)
        guard online == true else {
            installed = NSV3Patches.installedCount()
            return
        }
        await syncAll(session: session)
        await ensureBackground(session: session)
    }

    func retrySync(session: NSV3Session?) async {
        guard let session else { return }
        await ping(session: session)
        guard online == true else {
            installed = NSV3Patches.installedCount()
            return
        }
        await syncAll(session: session)
        await ensureBackground(session: session)
    }

    func syncAll(session: NSV3Session?) async {
        guard let session, !isSyncing else { return }
        isSyncing = true
        lastSyncError = nil
        let count = await NSV3Patches.sync(session)
        installed = count
        if count < total {
            lastSyncError = "Faltan \(total - count) archivos"
        }
        isSyncing = false
    }

    func ping(session: NSV3Session?) async {
        guard let session else { online = false; return }
        online = await NSV3Online.ping(session: session)
    }

    func refreshInstalled() {
        installed = NSV3Patches.installedCount()
    }

    private func ensureBackground(session: NSV3Session) async {
        if let selected = UserDefaults.standard.string(forKey: "nsv3.background"),
           selected != "atoms",
           let info = NSV3AppBackgrounds.entries.first(where: { $0.id == selected }),
           (try? await NSV3Backgrounds.download(info, session: session)) != nil {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.backgroundCatalogRevision")
        }
        if let cover = UserDefaults.standard.string(forKey: "nsv3.cover.assetId"),
           !cover.isEmpty,
           let info = NSV3Banners.entries.first(where: { $0.id == cover }),
           (try? await NSV3Backgrounds.download(info, session: session)) != nil {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.bannerCatalogRevision")
        }
        if let profileBanner = UserDefaults.standard.string(forKey: "nsv3.profileBanner.assetId"),
           !profileBanner.isEmpty,
           let info = NSV3Banners.entries.first(where: { $0.id == profileBanner }),
           (try? await NSV3Backgrounds.download(info, session: session)) != nil {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.bannerRevision")
        }
    }
}

struct NSV3PrivacyCover: View {
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.customAccentHex") private var customAccentHex = ""

    private var accent: Color { NSV3Theme.accent(accentIndex, customHex: customAccentHex) }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.035, blue: 0.075),
                    Color(red: 0.085, green: 0.045, blue: 0.125),
                    Color(red: 0.02, green: 0.035, blue: 0.075)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(accent.opacity(0.54))
                .frame(width: 360, height: 360)
                .blur(radius: 74)
                .offset(y: -180)
            Circle()
                .fill(accent.opacity(0.26))
                .frame(width: 320, height: 320)
                .blur(radius: 80)
                .offset(x: 150, y: 260)
            VStack(spacing: 20) {
                Image("NSV3Hero")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 148, height: 148)
                    .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.24), lineWidth: 1)
                    )
                    .shadow(color: accent.opacity(0.62), radius: 34)
                VStack(spacing: 4) {
                    Text("NS V3")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("NS SOFTWARE")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(3.4)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("NS V3")
    }
}

/// SwiftUI proposes the frame size but a UIViewRepresentable returning a
/// UIImageView would otherwise adopt the image's intrinsic pixel size and get
/// center-cropped by the circular clip. Returning the proposed size keeps the
/// frame; contentMode (.scaleAspectFit / .scaleAspectFill) then fits the image.
private func nsv3ImageSize(_ proposal: ProposedViewSize, intrinsic: CGSize) -> CGSize {
    let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? intrinsic.width
    let height = proposal.height.flatMap { $0.isFinite ? $0 : nil } ?? intrinsic.height
    return CGSize(width: width, height: height)
}

struct NSV3GIFBackgroundView: UIViewRepresentable {
    let url: URL
    var animated: Bool = true

    final class Coordinator {
        var url: URL?
        var animated: Bool?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        view.clipsToBounds = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        if context.coordinator.url != url {
            context.coordinator.url = url
            view.image = NSV3GIFLoader.animatedImage(url)
            context.coordinator.animated = nil
        }
        if context.coordinator.animated != animated {
            context.coordinator.animated = animated
            if animated {
                view.startAnimating()
            } else {
                view.stopAnimating()
            }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIImageView, context: Context) -> CGSize? {
        nsv3ImageSize(proposal, intrinsic: uiView.intrinsicContentSize)
    }
}

enum NSV3GIFLoader {
    static func animatedImage(_ url: URL) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 600,
            kCGImageSourceShouldCacheImmediately: true
        ]
        var frames: [UIImage] = []
        var duration = 0.0
        for index in 0..<count {
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary) else { continue }
            frames.append(UIImage(cgImage: cgImage))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double)
                ?? 0.1
            duration += max(delay, 0.04)
        }
        guard !frames.isEmpty else { return nil }
        return UIImage.animatedImage(with: frames, duration: max(duration, 0.1))
    }

    static func animatedImage(data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        if count <= 1 { return UIImage(data: data) }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 600,
            kCGImageSourceShouldCacheImmediately: true
        ]
        var frames: [UIImage] = []
        var duration = 0.0
        for index in 0..<count {
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary) else { continue }
            frames.append(UIImage(cgImage: cgImage))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double)
                ?? 0.1
            duration += max(delay, 0.04)
        }
        guard !frames.isEmpty else { return nil }
        return UIImage.animatedImage(with: frames, duration: max(duration, 0.1))
    }

    /// True when the data holds more than one frame (GIF/APNG-style image).
    static func isAnimated(data: Data) -> Bool {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }
        return CGImageSourceGetCount(source) > 1
    }

}

enum NSV3ProfileStore {
    static let discordAvatarSourceKey = "nsv3.profileMedia.avatarSource"
    static let discordBannerSourceKey = "nsv3.profileMedia.bannerSource"
    static let discordAvatarAppliedKey = "nsv3.discord.avatar.applied"
    static let discordBannerAppliedKey = "nsv3.discord.banner.applied"

    /// A manual choice stops automatic Discord replacements until the person
    /// asks to use their Discord image again.
    static func markAvatarManual() {
        UserDefaults.standard.set("manual", forKey: discordAvatarSourceKey)
        UserDefaults.standard.removeObject(forKey: discordAvatarAppliedKey)
    }

    static func markBannerManual() {
        UserDefaults.standard.set("manual", forKey: discordBannerSourceKey)
        UserDefaults.standard.removeObject(forKey: discordBannerAppliedKey)
    }

    static func markAvatarFromDiscord(tag: String) {
        UserDefaults.standard.set("discord", forKey: discordAvatarSourceKey)
        UserDefaults.standard.set(tag, forKey: discordAvatarAppliedKey)
    }

    static func markBannerFromDiscord(tag: String) {
        UserDefaults.standard.set("discord", forKey: discordBannerSourceKey)
        UserDefaults.standard.set(tag, forKey: discordBannerAppliedKey)
    }

    static var directoryURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("NSV3Profile", isDirectory: true)
    }

    static var avatarURL: URL? {
        directoryURL?.appendingPathComponent("avatar.data")
    }

    static var avatarSourceURL: URL? {
        directoryURL?.appendingPathComponent("avatar-source.data")
    }

    static var bannerURL: URL? {
        directoryURL?.appendingPathComponent("banner.data")
    }

    static var bannerAnimatedURL: URL? {
        directoryURL?.appendingPathComponent("banner.gif")
    }

    static func avatarData() -> Data? {
        guard let url = avatarURL else { return nil }
        return try? Data(contentsOf: url)
    }

    static func avatarSourceData() -> Data? {
        guard let url = avatarSourceURL else { return nil }
        return try? Data(contentsOf: url)
    }

    static func bannerData() -> Data? {
        guard let url = bannerURL else { return nil }
        return try? Data(contentsOf: url)
    }

    static func bannerAnimatedData() -> Data? {
        guard let url = bannerAnimatedURL else { return nil }
        return try? Data(contentsOf: url)
    }

    static func hasBanner() -> Bool {
        bannerData() != nil || bannerAnimatedData() != nil
    }

    private static func writeAvatarFile(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    static func saveAvatar(_ data: Data) throws {
        guard let url = avatarURL, let sourceURL = avatarSourceURL else { throw CocoaError(.fileNoSuchFile) }
        try writeAvatarFile(data, to: url)
        try writeAvatarFile(data, to: sourceURL)
        UserDefaults.standard.set(1.0, forKey: "nsv3.avatar.zoom")
        UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetX")
        UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetY")
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.avatarRevision")
    }

    /// Saves only the selected circular crop as the displayed avatar. The
    /// untouched source is kept so a later edit never starts from an already
    /// cropped and degraded copy.
    static func saveCroppedAvatar(_ cropped: Data, original: Data? = nil) throws {
        guard let url = avatarURL else { throw CocoaError(.fileNoSuchFile) }
        if let original, let sourceURL = avatarSourceURL {
            try writeAvatarFile(original, to: sourceURL)
        }
        try writeAvatarFile(cropped, to: url)
        UserDefaults.standard.set(1.0, forKey: "nsv3.avatar.zoom")
        UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetX")
        UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetY")
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.avatarRevision")
    }

    static func saveBanner(_ data: Data) throws {
        guard let url = bannerURL,
              let source = UIImage(data: data) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        UserDefaults.standard.removeObject(forKey: "nsv3.profileBanner.assetId")
        UserDefaults.standard.removeObject(forKey: "nsv3.profileBanner.userCleared")
        if NSV3GIFLoader.isAnimated(data: data), let animatedURL = bannerAnimatedURL {
            if let staticURL = bannerURL { try? FileManager.default.removeItem(at: staticURL) }
            try writeAvatarFile(data, to: animatedURL)
            UserDefaults.standard.set(1.0, forKey: "nsv3.profileBanner.zoom")
            UserDefaults.standard.set(0.0, forKey: "nsv3.profileBanner.offsetX")
            UserDefaults.standard.set(0.0, forKey: "nsv3.profileBanner.offsetY")
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.bannerRevision")
            return
        }
        // Keep a crisp but bounded local banner: 1400 px wide JPEG.
        let targetWidth = min(source.size.width, 1400)
        let scale = targetWidth / max(source.size.width, 1)
        let targetSize = CGSize(
            width: max(1, targetWidth),
            height: max(1, source.size.height * scale)
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let rendered = renderer.image { _ in
            source.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        guard let jpeg = rendered.jpegData(compressionQuality: 0.82) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try writeAvatarFile(jpeg, to: url)
        if let animatedURL = bannerAnimatedURL {
            try? FileManager.default.removeItem(at: animatedURL)
        }
        UserDefaults.standard.set(1.0, forKey: "nsv3.profileBanner.zoom")
        UserDefaults.standard.set(0.0, forKey: "nsv3.profileBanner.offsetX")
        UserDefaults.standard.set(0.0, forKey: "nsv3.profileBanner.offsetY")
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.bannerRevision")
    }

    static func resetBanner() {
        if let url = bannerURL { try? FileManager.default.removeItem(at: url) }
        if let animatedURL = bannerAnimatedURL { try? FileManager.default.removeItem(at: animatedURL) }
        UserDefaults.standard.removeObject(forKey: "nsv3.profileBanner.assetId")
        UserDefaults.standard.set(true, forKey: "nsv3.profileBanner.userCleared")
        UserDefaults.standard.set(1.0, forKey: "nsv3.profileBanner.zoom")
        UserDefaults.standard.set(0.0, forKey: "nsv3.profileBanner.offsetX")
        UserDefaults.standard.set(0.0, forKey: "nsv3.profileBanner.offsetY")
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.bannerRevision")
    }

    static func resetAvatar() {
        if let url = avatarURL { try? FileManager.default.removeItem(at: url) }
        if let sourceURL = avatarSourceURL { try? FileManager.default.removeItem(at: sourceURL) }
        UserDefaults.standard.set(1.0, forKey: "nsv3.avatar.zoom")
        UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetX")
        UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetY")
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.avatarRevision")
    }

    static func image(for data: Data?) -> UIImage? {
        if let data, let image = NSV3GIFLoader.animatedImage(data: data) { return image }
        if let asset = NSDataAsset(name: "NSV3AvatarGIF")?.data,
           let image = NSV3GIFLoader.animatedImage(data: asset) { return image }
        return UIImage(named: "NSV3Avatar")
    }

    /// Returns an upright, static copy of an image for the crop selector. GIF
    /// frames are read as still images here; the original file stays untouched
    /// until the user applies a crop.
    static func normalizedCropImage(_ image: UIImage) -> UIImage {
        let base = image.images?.first ?? image
        if base.imageOrientation == .up { return base }
        let format = UIGraphicsImageRendererFormat()
        format.scale = base.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: base.size, format: format)
        return renderer.image { _ in
            base.draw(in: CGRect(origin: .zero, size: base.size))
        }
    }
}

struct NSV3ProfileImageView: UIViewRepresentable {
    var data: Data? = nil

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        view.clipsToBounds = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        view.image = NSV3ProfileStore.image(for: data)
        view.transform = .identity
        view.startAnimating()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIImageView, context: Context) -> CGSize? {
        nsv3ImageSize(proposal, intrinsic: uiView.intrinsicContentSize)
    }
}

struct NSV3ProfileAvatar: View {
    let size: CGFloat
    @AppStorage("nsv3.avatarRevision") private var revision = 0

    var body: some View {
        NSV3ProfileImageView(data: NSV3ProfileStore.avatarData())
            .frame(width: size, height: size)
            .clipShape(Circle())
            .id(revision)
    }
}

struct NSV3DiscordAvatarView: UIViewRepresentable {
    var url: URL? = nil

    final class Coordinator {
        var loadedURL: URL?
        var task: URLSessionDataTask?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        view.clipsToBounds = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        let coordinator = context.coordinator
        if let url {
            if coordinator.loadedURL == url { return }
            coordinator.loadedURL = url
            coordinator.task?.cancel()
            loadBundledImage(into: view)
            let task = URLSession.shared.dataTask(with: url) { data, response, _ in
                guard let data,
                      (response as? HTTPURLResponse)?.statusCode == 200,
                      let image = NSV3GIFLoader.animatedImage(data: data) else { return }
                DispatchQueue.main.async {
                    guard coordinator.loadedURL == url else { return }
                    view.image = image
                    view.startAnimating()
                }
            }
            coordinator.task = task
            task.resume()
        } else {
            coordinator.loadedURL = nil
            coordinator.task?.cancel()
            loadBundledImage(into: view)
        }
    }

    static func dismantleUIView(_ view: UIImageView, coordinator: Coordinator) {
        coordinator.task?.cancel()
    }

    private func loadBundledImage(into view: UIImageView) {
        if let data = NSDataAsset(name: "NSV3DiscordAvatar")?.data {
            view.image = NSV3GIFLoader.animatedImage(data: data)
        } else if let fallback = UIImage(named: "NSV3DiscordDev") {
            view.image = fallback
        } else {
            view.image = UIImage(systemName: "person.crop.circle.fill")
        }
        view.startAnimating()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIImageView, context: Context) -> CGSize? {
        nsv3ImageSize(proposal, intrinsic: uiView.intrinsicContentSize)
    }
}

enum NSV3MediaStore {
    static var directoryURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("NSV3Media", isDirectory: true)
    }

    static func url(for key: String) -> URL? {
        directoryURL?.appendingPathComponent("\(key).data")
    }

    static func data(for key: String) -> Data? {
        guard let url = url(for: key) else { return nil }
        return try? Data(contentsOf: url)
    }

    static func save(_ data: Data, for key: String) throws {
        guard let url = url(for: key) else { throw CocoaError(.fileNoSuchFile) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.mediaRevision")
    }

    static func reset(_ key: String) {
        if let url = url(for: key) { try? FileManager.default.removeItem(at: url) }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.mediaRevision")
    }
}

struct NSV3StoredMediaImageView: UIViewRepresentable {
    let data: Data?
    let fallbackName: String
    var fit: Bool = false

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = fit ? .scaleAspectFit : .scaleAspectFill
        view.clipsToBounds = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        if let data, let image = NSV3GIFLoader.animatedImage(data: data) {
            view.image = image
        } else {
            view.image = UIImage(named: fallbackName)
        }
        view.startAnimating()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIImageView, context: Context) -> CGSize? {
        nsv3ImageSize(proposal, intrinsic: uiView.intrinsicContentSize)
    }
}

struct NSV3StoredMediaView: View {
    let key: String
    let fallbackName: String
    var fit: Bool = false
    @AppStorage("nsv3.mediaRevision") private var revision = 0

    var body: some View {
        NSV3StoredMediaImageView(data: NSV3MediaStore.data(for: key), fallbackName: fallbackName, fit: fit)
            .id(revision)
    }
}

struct NSV3TopBanner: View {
    let accent: Color
    @AppStorage("nsv3.cover.assetId") private var coverAssetID = ""
    @AppStorage("nsv3.bannerCatalogRevision") private var bannerCatalogRevision = 0.0

    private var selectedURL: URL? {
        _ = bannerCatalogRevision
        guard !coverAssetID.isEmpty,
              let info = NSV3Banners.entries.first(where: { $0.id == coverAssetID }),
              let url = NSV3Backgrounds.fileURL(for: info),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    private var coverAspectRatio: CGFloat {
        if let url = selectedURL,
           let image = UIImage(contentsOfFile: url.path),
           image.size.height > 0 {
            return image.size.width / image.size.height
        }
        return 16.0 / 9.0
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = width / coverAspectRatio
            ZStack {
                if let url = selectedURL {
                    NSV3GIFBackgroundView(url: url)
                        .frame(width: width, height: height)
                        .clipped()
                } else {
                    Image("NSV3BannerDefault")
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                }
            }
            .frame(width: width, height: height)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.24), radius: 16, x: 0, y: 8)
        }
        .aspectRatio(coverAspectRatio, contentMode: .fit)
        .accessibilityLabel("NS V3")
    }
}

struct NSV3GlassModifier: ViewModifier {
    @AppStorage("nsv3.glass") private var glassLevel = 0.70
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.customAccentHex") private var customAccentHex = ""
    let radius: CGFloat

    func body(content: Content) -> some View {
        let amount = min(max(glassLevel, 0.0), 1.0)
        let accent = NSV3Theme.accent(accentIndex, customHex: customAccentHex)
        let shade = max(0.06, 0.26 - amount * 0.18)
        return content
            .background {
                let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
                ZStack {
                    // No opaque material layer: the animated background must
                    // remain visible through the glass. The dark tint is kept
                    // light and decreases with the glass-intensity slider.
                    shape.fill(Color(red: 0.025, green: 0.025, blue: 0.060).opacity(shade))
                    shape.fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.10 + amount * 0.13),
                                Color.clear,
                                accent.opacity(0.04 + amount * 0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    shape.fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.09 + amount * 0.09), Color.clear],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: radius * 3.4
                        )
                    )
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.50 + amount * 0.26),
                                accent.opacity(0.36),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                }
                .compositingGroup()
                .shadow(color: Color.black.opacity(0.18), radius: 15, x: 0, y: 8)
                .shadow(color: accent.opacity(0.06 + amount * 0.08), radius: 18, x: 0, y: 0)
            }
    }
}

extension View {
    func nsv3Glass(radius: CGFloat = 22) -> some View {
        modifier(NSV3GlassModifier(radius: radius))
    }
}

struct NSV3PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .brightness(configuration.isPressed ? 0.09 : 0)
            .saturation(configuration.isPressed ? 1.12 : 1)
            .shadow(color: Color.white.opacity(configuration.isPressed ? 0.22 : 0), radius: 16)
            .animation(.spring(response: 0.30, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

enum NSV3Haptics {
    @MainActor static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @MainActor static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    @MainActor static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

struct NSV3GlassSpinner: View {
    var size: CGFloat = 18
    var lineWidth: CGFloat = 2
    var tint: Color = .white
    @State private var spinning = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0.08, to: 0.78)
                .stroke(
                    AngularGradient(
                        colors: [tint.opacity(0.20), tint, Color.white.opacity(0.95), tint.opacity(0.20)],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(spinning ? 360 : 0))
                .shadow(color: tint.opacity(0.55), radius: 4)
        }
        .frame(width: size, height: size)
        .onAppear {
            spinning = false
            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                spinning = true
            }
        }
        .accessibilityHidden(true)
    }
}

struct NSV3Switch: View {
    let isOn: Bool
    let tint: Color

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: isOn
                            ? [NSV3Theme.activeGreen.opacity(0.98), NSV3Theme.activeGreen.opacity(0.68)]
                            : [Color.white.opacity(0.10), Color.white.opacity(0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    Capsule().strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(isOn ? 0.50 : 0.20), Color.white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                )
                .shadow(color: isOn ? NSV3Theme.activeGreen.opacity(0.42) : .clear, radius: isOn ? 7 : 0)
                .frame(width: 36, height: 21)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white, Color.white.opacity(0.82)],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: 12
                    )
                )
                .frame(width: 15, height: 15)
                .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
                .padding(3)
        }
        .frame(width: 36, height: 21)
        .animation(.spring(response: 0.22, dampingFraction: 0.78), value: isOn)
    }
}

struct NSV3IconBadge: View {
    let text: String
    let accent: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white.opacity(0.92))
            .frame(width: 30, height: 30)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(accent.opacity(0.25))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
    }
}

struct NSV3Header: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    var titleSize: CGFloat = 44
    var badgeTitle: String? = nil
    var badgeAction: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 8) {
                Text(eyebrow)
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2.4)
                    .foregroundStyle(.white.opacity(0.55))
                Spacer(minLength: 4)
                NSV3StatusBadges()
            }
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text(title)
                    .font(.system(size: titleSize, weight: .bold))
                    .foregroundStyle(.white)
                if let badgeTitle {
                    Button {
                        badgeAction?()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "gamecontroller.fill")
                                .font(.system(size: 9, weight: .semibold))
                            Text(badgeTitle)
                                .font(.system(size: 10.5, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.white.opacity(0.86))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.10), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.26), lineWidth: 0.7))
                        .shadow(color: .black.opacity(0.16), radius: 6, y: 3)
                    }
                    .buttonStyle(NSV3PressStyle())
                }
            }
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.60))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NSV3StatusBadges: View {
    @EnvironmentObject private var syncCenter: NSV3SyncCenter
    @EnvironmentObject private var auth: NSV3AuthSession

    private var onlineTitle: String {
        switch syncCenter.online {
        case .some(true): return "Sistema en línea"
        case .some(false): return "Sin conexión"
        case .none: return "Sistema..."
        }
    }

    private var cloudTitle: String {
        if syncCenter.isSyncing { return "Cloud ..." }
        return syncCenter.cloudReady ? "Cloud OK" : "Cloud OFF"
    }

    var body: some View {
        HStack(spacing: 5) {
            badge(title: onlineTitle, active: syncCenter.online == true, busy: false) {
                Task { await syncCenter.ping(session: auth.session) }
            }
            badge(title: cloudTitle, active: syncCenter.cloudReady, busy: syncCenter.isSyncing) {
                Task { await syncCenter.retrySync(session: auth.session) }
            }
        }
    }

    private func badge(
        title: String,
        active: Bool,
        busy: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if busy {
                    NSV3GlassSpinner(
                        size: 8,
                        lineWidth: 1.3,
                        tint: active ? NSV3Theme.activeGreen : NSV3Theme.alertRed
                    )
                } else {
                    Circle()
                        .fill(active ? NSV3Theme.activeGreen : NSV3Theme.alertRed)
                        .frame(width: 6, height: 6)
                        .shadow(color: (active ? NSV3Theme.activeGreen : NSV3Theme.alertRed).opacity(0.75), radius: 3)
                }
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
            }
            .foregroundStyle(active ? NSV3Theme.activeGreen : NSV3Theme.alertRed)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                Capsule().fill((active ? NSV3Theme.activeGreen : NSV3Theme.alertRed).opacity(0.12))
            )
            .overlay(
                Capsule().strokeBorder((active ? NSV3Theme.activeGreen : NSV3Theme.alertRed).opacity(0.34), lineWidth: 0.6)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(NSV3PressStyle())
        .accessibilityLabel(title)
    }
}

struct NSV3RootView: View {
    @EnvironmentObject private var patchStore: PatchProjectStore
    @EnvironmentObject private var auth: NSV3AuthSession
    @EnvironmentObject private var appState: AppState
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.customAccentHex") private var customAccentHex = ""
    @AppStorage("nsv3.animations") private var animations = true
    @AppStorage("nsv3.profileName") private var communityProfileName = ""
    @AppStorage("nsv3.background") private var selectedAppBackground = ""
    @AppStorage("nsv3.avatarRevision") private var avatarRevision = 0.0
    @AppStorage("nsv3.bannerRevision") private var bannerRevision = 0.0
    @AppStorage("nsv3.profileBanner.assetId") private var profileBannerAssetID = ""
    @AppStorage("nsv3.profileBanner.height") private var profileBannerHeight = 152.0
    @AppStorage("nsv3.profileBanner.zoom") private var profileBannerZoom = 1.0
    @AppStorage("nsv3.profileBanner.offsetX") private var profileBannerOffsetX = 0.0
    @AppStorage("nsv3.profileBanner.offsetY") private var profileBannerOffsetY = 0.0
    @AppStorage("nsv3.community.bubbleTheme") private var bubbleTheme = "mint"
    @AppStorage("nsv3.community.bubbleGlass") private var bubbleGlass = 0.56
    @AppStorage("nsv3.community.bubbleGlow") private var bubbleGlow = true
    @AppStorage("nsv3.community.bubbleStyle") private var bubbleStyle = "glass"
    @StateObject private var syncCenter = NSV3SyncCenter()
    @StateObject private var musicPlayer = NSV3MusicPlayer()
    @StateObject private var updateCenter = NSV3UpdateCenter()
    @StateObject private var notifications = NSV3NotificationPresenter()
    @StateObject private var communityModel = NSV3CommunityModel()
    @State private var selectedTab: NSV3Tab = .home
    @State private var communitySection: NSV3CommunitySection = .summary
    @State private var selectedGame: Int?
    @State private var showGamePicker = false
    @State private var showUnlock = false
    @State private var autoUnlockAttempted = false

    private var accent: Color { NSV3Theme.accent(accentIndex, customHex: customAccentHex) }
    private var communityDisplayName: String {
        let value = communityProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return String((value.isEmpty ? "YourName" : value).prefix(40))
    }
    private var unlockFailed: Bool {
        if case .failed = appState.exploitStatus { return true }
        return false
    }

    private var backgroundAnimationsEnabled: Bool {
        animations && !reduceMotion
    }

    private var tabAnimation: Animation? {
        guard animations, !reduceMotion else { return nil }
        return .spring(response: 0.48, dampingFraction: 0.86)
    }

    private var tabTransition: AnyTransition {
        guard animations, !reduceMotion else { return .identity }
        return .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }

    private var presentationSyncKey: String {
        [
            auth.session?.token ?? "",
            String(communityModel.isConnected),
            String(avatarRevision),
            String(bannerRevision),
            profileBannerAssetID,
            String(profileBannerHeight),
            String(profileBannerZoom),
            String(profileBannerOffsetX),
            String(profileBannerOffsetY),
            bubbleTheme,
            String(bubbleGlass),
            String(bubbleGlow),
            bubbleStyle
        ].joined(separator: "|")
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            NSV3AppBackground(accent: accent, animations: backgroundAnimationsEnabled)
            VStack(spacing: 0) {
                if appState.needsUnlock {
                    unlockNotice
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 4)
                }
                ZStack {
                    Group {
                        switch selectedTab {
                        case .home:
                            NSV3HomeView(
                                accent: accent,
                                selectedGame: selectedGame,
                                onOpenGamePicker: { showGamePicker = true },
                                showsMiniPlayer: selectedTab == .home && musicPlayer.currentTrack != nil
                            )
                        case .functions:
                            if let game = selectedGame {
                                NSV3FunctionsView(accent: accent, game: game) { showGamePicker = true }
                            } else {
                                NSV3GameRequiredView(accent: accent) { showGamePicker = true }
                            }
                        case .community:
                            NSV3CommunityView(
                                model: communityModel,
                                accent: accent,
                                section: $communitySection
                            )
                        case .compatibility:
                            NSV3CompatibilityView(accent: accent)
                        case .settings:
                        NSV3SettingsView(accent: accent, communityModel: communityModel)
                        }
                    }
                    .id(selectedTab)
                    .transition(tabTransition)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(tabAnimation, value: selectedTab)
            }
            VStack(spacing: 8) {
                if selectedTab == .home, musicPlayer.currentTrack != nil {
                    NSV3HomeMiniPlayer(accent: accent) {
                        communitySection = .music
                        selectedTab = .community
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                NSV3TabBar(
                    selection: $selectedTab,
                    accent: accent,
                    canSelect: { $0 != .functions || selectedGame != nil },
                    onDenied: { _ in
                        notifications.show(
                            title: "Elige tu juego",
                            message: "Ve a Inicio y selecciona FF Normal o FF MAX para desbloquear Funciones.",
                            style: .info
                        )
                    },
                    onSelect: { tab in
                        if tab == .community {
                            communitySection = .summary
                        }
                    }
                )
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 4)
            .animation(.easeInOut(duration: 0.20), value: musicPlayer.currentTrack?.id)
            if let notification = notifications.current {
                NSV3NotificationBanner(item: notification, accent: accent)
                    .frame(maxWidth: 520)
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .gesture(
                        DragGesture(minimumDistance: 12).onEnded { value in
                            if value.translation.height < -12 { notifications.dismiss() }
                        }
                    )
                    .zIndex(99)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            // Los 12 GIF de banners de versiones anteriores nunca deben quedar
            // como fondo de la app. El fondo Normal vuelve a ser el valor base.
            if NSV3Backgrounds.fallbackEntries.contains(where: { $0.id == selectedAppBackground }) {
                selectedAppBackground = ""
            }
            appState.detectSupport()
            patchStore.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                musicPlayer.startIfAutoplay()
            }
            if appState.needsUnlock, !appState.kernelExploitRunning, !autoUnlockAttempted {
                autoUnlockAttempted = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    if appState.needsUnlock, !appState.kernelExploitRunning,
                       case .notStarted = appState.exploitStatus {
                        appState.runKernelExploitIfNeeded()
                    }
                }
            }
        }
        .task(id: auth.session?.token) {
            await communityModel.refresh(
                session: auth.session,
                displayName: communityDisplayName,
                initial: true
            )
        }
        .task {
            await NSV3DiscordAuth.shared.syncDiscordMediaAutomatically()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await NSV3DiscordAuth.shared.syncDiscordMediaAutomatically()
            }
        }
        .task(id: auth.session?.token) {
            Task { @MainActor in await auth.sendTelemetryIfNeeded() }
            await updateCenter.check(session: auth.session)
            if let notice = updateCenter.notice, notifications.current == nil {
                notifications.show(
                    title: notice.title,
                    message: "NS V3 \(notice.version) ya está disponible. Toca para ir a Discord.",
                    style: .update,
                    url: notice.url,
                    duration: 7
                )
            }
            await NSV3AppBackgrounds.refreshCatalog(session: auth.session)
            await NSV3Banners.refreshCatalog(session: auth.session)
            await syncCenter.autoSync(session: auth.session)
            await musicPlayer.loadCloud(session: auth.session)
        }
        .task(id: presentationSyncKey) {
            guard auth.session != nil, communityModel.isConnected else { return }
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            await communityModel.syncLocalPresentation(session: auth.session)
        }
        .task(id: auth.session?.token) {
            while !Task.isCancelled {
                if auth.session != nil, communityModel.isConnected {
                    await communityModel.syncLocalPresentation(session: auth.session)
                }
                try? await Task.sleep(nanoseconds: 30_000_000_000)
            }
        }
        .environmentObject(syncCenter)
        .environmentObject(musicPlayer)
        .environmentObject(updateCenter)
        .environmentObject(notifications)
        .fullScreenCover(isPresented: $showUnlock) {
            NavigationStack {
                UnlockView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(language.text("common.close")) { showUnlock = false }
                        }
                    }
            }
            .environmentObject(appState)
            .environment(\.appLanguage, language)
        }
        .fullScreenCover(isPresented: $showGamePicker) {
            NSV3GameSelectionView(
                accent: accent,
                selectedGame: selectedGame,
                onSelect: { game in
                    selectedGame = game
                    showGamePicker = false
                }
            )
        }
        .onDisappear {
            musicPlayer.pause()
        }
    }

    private var unlockNotice: some View {
        Button {
            if !appState.kernelExploitRunning { showUnlock = true }
        } label: {
            HStack(spacing: 10) {
                if appState.kernelExploitRunning {
                    NSV3GlassSpinner(size: 16, lineWidth: 1.8)
                } else {
                    Image(systemName: "lock.open")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.kernelExploitRunning
                         ? "Preparando acceso..."
                         : (unlockFailed ? "No se pudo preparar el acceso" : "Acceso pendiente"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(appState.kernelExploitRunning
                         ? "No cierres la aplicación."
                         : (unlockFailed ? "Toca para ver el registro y reintentar" : "Toca para ejecutar el desbloqueo"))
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.62))
                }
                Spacer(minLength: 4)
                if !appState.kernelExploitRunning {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.44))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
            .nsv3Glass(radius: 20)
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(appState.kernelExploitRunning)
    }
}

struct NSV3TabBar: View {
    @Binding var selection: NSV3Tab
    let accent: Color
    var canSelect: (NSV3Tab) -> Bool = { _ in true }
    var onDenied: (NSV3Tab) -> Void = { _ in }
    var onSelect: (NSV3Tab) -> Void = { _ in }
    @Namespace private var bubbleNamespace
    @State private var bubbleSelection: NSV3Tab = .home

    var body: some View {
        HStack(spacing: 2) {
            ForEach(NSV3Tab.allCases) { tab in
                Button {
                    guard canSelect(tab) else {
                        onDenied(tab)
                        return
                    }
                    if bubbleSelection != tab { NSV3Haptics.light() }
                    // Only the tab bubble animates. The destination view swaps
                    // immediately instead of re-animating the whole app.
                    bubbleSelection = tab
                    selection = tab
                    onSelect(tab)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 17, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 9, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                    }
                    .foregroundStyle(bubbleSelection == tab ? Color.white : Color.white.opacity(0.52))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if bubbleSelection == tab {
                            ZStack {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [accent.opacity(0.66), accent.opacity(0.22)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                Capsule()
                                    .fill(
                                        RadialGradient(
                                            colors: [Color.white.opacity(0.42), Color.clear],
                                            center: .topLeading,
                                            startRadius: 0,
                                            endRadius: 70
                                        )
                                    )
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.clear, Color.black.opacity(0.22)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                Capsule()
                                    .strokeBorder(
                                        LinearGradient(
                                            colors: [
                                                Color.white.opacity(0.92),
                                                accent.opacity(0.72),
                                                Color.white.opacity(0.14)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1.25
                                    )
                            }
                            .padding(.horizontal, -3)
                            .shadow(color: accent.opacity(0.65), radius: 15, x: 0, y: 0)
                            .shadow(color: .black.opacity(0.32), radius: 8, x: 0, y: 6)
                            .matchedGeometryEffect(id: "nsv3.tab.bubble", in: bubbleNamespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(NSV3PressStyle())
            }
        }
        .padding(6)
        .nsv3Glass(radius: 32)
        .animation(.spring(response: 0.42, dampingFraction: 0.70), value: bubbleSelection)
        .onAppear { bubbleSelection = selection }
        .onChange(of: selection) { newValue in
            if bubbleSelection != newValue { bubbleSelection = newValue }
        }
    }
}

struct NSV3SegmentedPicker: View {
    @Binding var selection: Int
    let accent: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<2, id: \.self) { index in
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        selection = index
                    }
                } label: {
                    Text(index == 0 ? "FF Normal" : "FF MAX")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(selection == index ? Color.white : Color.white.opacity(0.55))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background {
                            if selection == index {
                                RoundedRectangle(cornerRadius: 17, style: .continuous)
                                    .fill(accent.opacity(0.28))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                                    )
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(NSV3PressStyle())
            }
        }
        .padding(4)
        .nsv3Glass(radius: 22)
    }
}

extension NSV3PatchInfo {
    var isWithAntenna: Bool {
        title.lowercased().contains("con antena")
    }

    var isCuelloV2: Bool {
        title == "Cuello V2"
    }

    var isHoloArmas: Bool {
        title.lowercased().hasPrefix("holo arma")
    }

    var isHoloPersonaje: Bool {
        title.lowercased().hasPrefix("holo personaje")
    }

    /// One patch per kind can stay active: one aimbot (with or without
    /// antenna), one Holo armas and one Holo personaje. Two patches of the
    /// same kind remain mutually exclusive.
    func canRunAlongside(_ other: NSV3PatchInfo) -> Bool {
        coexistenceGroup != other.coexistenceGroup
    }

    private var coexistenceGroup: CoexistenceGroup {
        if isHoloArmas { return .holoArmas }
        if isHoloPersonaje { return .holoPersonaje }
        return .aimbot
    }

    private enum CoexistenceGroup: Equatable {
        case aimbot
        case holoArmas
        case holoPersonaje
    }
}

enum NSV3PatchCategory: String, CaseIterable, Identifiable {
    case aimbot
    case aimbotWithAntenna
    case holoArm
    case holoPJ

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aimbot: return "Aimbots"
        case .aimbotWithAntenna: return "Aimbots con antena"
        case .holoArm: return "Holo armas"
        case .holoPJ: return "Holo personajes"
        }
    }

    var icon: String {
        switch self {
        case .aimbot: return "scope"
        case .aimbotWithAntenna: return "antenna.radiowaves.left.and.right"
        case .holoArm: return "sparkles"
        case .holoPJ: return "person.fill"
        }
    }
}

extension NSV3PatchInfo {
    var patchCategory: NSV3PatchCategory {
        if isHoloArmas { return .holoArm }
        if isHoloPersonaje { return .holoPJ }
        return isWithAntenna ? .aimbotWithAntenna : .aimbot
    }

    var displayTitle: String {
        let lowered = title.lowercased()
        for suffix in [" con antena", " sin antena"] where lowered.hasSuffix(suffix) {
            return String(title.dropLast(suffix.count))
        }
        return title
    }
}

struct NSV3PatchCard: View {
    let title: String
    let isOn: Bool
    let isBusy: Bool
    let isDisabled: Bool
    let accent: Color
    let previewAction: (() -> Void)?
    let action: () -> Void

    init(
        title: String,
        isOn: Bool,
        isBusy: Bool,
        isDisabled: Bool,
        accent: Color,
        previewAction: (() -> Void)? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isOn = isOn
        self.isBusy = isBusy
        self.isDisabled = isDisabled
        self.accent = accent
        self.previewAction = previewAction
        self.action = action
    }

    private var titleText: some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white.opacity(0.94))
            .multilineTextAlignment(.leading)
            .lineLimit(2)
            .minimumScaleFactor(0.78)
    }

    var body: some View {
        Group {
            if let previewAction {
                HStack(spacing: 6) {
                    Button(action: previewAction) {
                        titleText
                            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isDisabled)
                    .accessibilityLabel("Mostrar u ocultar vista previa de \(title)")
                    .accessibilityHint("Púlsala de nuevo para ocultarla. Para activar o desactivar el parche usa el interruptor.")
                    if isBusy {
                        NSV3GlassSpinner(size: 18, lineWidth: 2.0)
                    } else {
                        Button(action: action) {
                            NSV3Switch(isOn: isOn, tint: accent)
                                .frame(width: 44, height: 58)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isDisabled)
                        .accessibilityLabel(isOn ? "Desactivar \(title)" : "Activar \(title)")
                    }
                }
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                .nsv3Glass(radius: 20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(isOn ? NSV3Theme.activeGreen.opacity(0.82) : Color.clear, lineWidth: 1.2)
                )
                .shadow(color: isOn ? NSV3Theme.activeGreen.opacity(0.30) : .clear, radius: 12, x: 0, y: 0)
            } else {
                Button(action: action) {
                    HStack(spacing: 6) {
                        titleText
                        Spacer(minLength: 2)
                        if isBusy {
                            NSV3GlassSpinner(size: 18, lineWidth: 2.0)
                        } else {
                            NSV3Switch(isOn: isOn, tint: accent)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                    .contentShape(Rectangle())
                    .nsv3Glass(radius: 20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(isOn ? NSV3Theme.activeGreen.opacity(0.82) : Color.clear, lineWidth: 1.2)
                    )
                    .shadow(color: isOn ? NSV3Theme.activeGreen.opacity(0.30) : .clear, radius: 12, x: 0, y: 0)
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(isDisabled)
            }
        }
        .opacity(isDisabled && !isBusy ? 0.55 : 1)
    }
}

struct NSV3FunctionsView: View {
    @EnvironmentObject private var patchStore: PatchProjectStore
    @EnvironmentObject private var auth: NSV3AuthSession
    @EnvironmentObject private var syncCenter: NSV3SyncCenter
    @EnvironmentObject private var notifications: NSV3NotificationPresenter
    let accent: Color
    let game: Int
    let onOpenGamePicker: () -> Void

    @State private var workingID: String?
    @State private var statusMessage = ""
    @State private var activeIDs: Set<UUID> = []
    @State private var operation: NSV3PatchOperation?
    @State private var category: NSV3PatchCategory = .aimbot
    @State private var failedRestorePatch: NSV3PatchInfo?
    @State private var failedRestoreDetail = ""
    @State private var showRestoreFailure = false
    @State private var showHoloPreview = false
    @State private var showDiagnostics = false
    @State private var diagnosticCopied = false
    @State private var failureDetail: String?

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    NSV3TopBanner(accent: accent)
                        .padding(.horizontal, -4)
                    NSV3Header(
                        eyebrow: "NS SOFTWARE",
                        title: "Funciones",
                        subtitle: "Elige y activa tus parches",
                        badgeTitle: game == 0 ? "FF Normal" : "FF MAX",
                        badgeAction: onOpenGamePicker
                    )
                    categoryPicker
                    if category == .holoArm {
                        holoReviewBanner
                    }
                    if let kind = holoPreviewKind, showHoloPreview {
                        NSV3HoloPreviewPanel(kind: kind)
                            .transition(
                                .asymmetric(
                                    insertion: .move(edge: .top).combined(with: .opacity),
                                    removal: .move(edge: .top).combined(with: .opacity)
                                )
                            )
                    }
                    patchGroup(title: category.title.uppercased(), patches: patches(in: category))
                    statusArea
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
            .scrollIndicators(.hidden)
            .disabled(operation != nil)

            if let operation {
                NSV3PatchOperationOverlay(operation: operation, accent: accent)
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: operation)
        .onAppear {
            patchStore.reload()
            refreshActive()
            if let saved = NSV3PatchCategory(rawValue: UserDefaults.standard.string(forKey: "nsv3.functions.category") ?? "") {
                category = saved
            }
            ensureAvailableCategory()
        }
        .onChange(of: game) { _ in
            showHoloPreview = false
            ensureAvailableCategory()
        }
        .onChange(of: syncCenter.installed) { _ in
            patchStore.reload()
            refreshActive()
        }
        .alert("No se pudo desactivar el parche", isPresented: $showRestoreFailure) {
            Button("Reintentar") {
                guard let patch = failedRestorePatch else { return }
                Task { await toggle(patch) }
            }
            Button("Forzar eliminación", role: .destructive) {
                guard let patch = failedRestorePatch else { return }
                Task { await forceDeleteRecovery(patch) }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text(
                "\(failedRestoreDetail)\n\n"
                + "Si el juego está abierto, ciérralo por completo y pulsa Reintentar.\n\n"
                + "Forzar eliminación borra el recibo y las copias de seguridad de NS V3, "
                + "pero NO restaura los archivos del juego: los cambios del parche pueden seguir aplicados. "
                + "Después, reinstala o actualiza el juego para volver al original. "
                + "No apliques otro parche a ese juego hasta reinstalarlo o actualizarlo."
            )
        }
        .sheet(isPresented: $showDiagnostics) {
            NSV3DiagnosticsSheet(accent: accent)
        }
    }

    private var holoPreviewKind: NSV3HoloPreviewKind? {
        switch category {
        case .holoArm: return .armas
        case .holoPJ: return .personaje
        default: return nil
        }
    }

    private func patchHoloPreviewKind(_ patch: NSV3PatchInfo) -> NSV3HoloPreviewKind? {
        if patch.isHoloArmas { return .armas }
        if patch.isHoloPersonaje { return .personaje }
        return nil
    }

    private func setHoloPreview(_ visible: Bool) {
        guard showHoloPreview != visible else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            showHoloPreview = visible
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private var holoReviewBanner: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(NSV3Theme.warm)
            VStack(alignment: .leading, spacing: 2) {
                Text("HOLO ARMAS · BAJO REVISIÓN")
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(0.6)
                    .foregroundStyle(.white)
                Text("Usar bajo tu propio riesgo.")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(NSV3Theme.warm.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(NSV3Theme.warm.opacity(0.38), lineWidth: 1)
                )
        )
    }

    private var statusArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.7))
            }
            if let failureDetail {
                VStack(alignment: .leading, spacing: 4) {
                    Text("MOTIVO REAL DEL FALLO")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(NSV3Theme.warm)
                    Text(failureDetail)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(NSV3Theme.warm.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(NSV3Theme.warm.opacity(0.28), lineWidth: 0.8)
                )
                HStack(spacing: 8) {
                    Button {
                        showDiagnostics = true
                    } label: {
                        Label("Ver diagnóstico", systemImage: "stethoscope")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.86))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(NSV3PressStyle())
                    .nsv3Glass(radius: 16)

                    Button {
                        copyDiagnostic()
                    } label: {
                        Label(
                            diagnosticCopied ? "Diagnóstico copiado" : "Copiar diagnóstico",
                            systemImage: diagnosticCopied ? "checkmark" : "doc.on.doc"
                        )
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.86))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(NSV3PressStyle())
                    .nsv3Glass(radius: 16)
                }
            }
            if syncCenter.installed < NSV3Patches.entries.count || syncCenter.lastSyncError != nil || statusMessage.contains("no está cargado") {
                Button {
                    Task { await retryDownload() }
                } label: {
                    Label("Volver a descargar parches", systemImage: "arrow.down.circle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(NSV3PressStyle())
                .nsv3Glass(radius: 16)
                .disabled(workingID != nil)
            }
        }
        .padding(.top, 4)
    }

    private var availableCategories: [NSV3PatchCategory] {
        NSV3PatchCategory.allCases.filter { !patches(in: $0).isEmpty }
    }

    /// Holo only exists for FF Normal. If the selected category is not
    /// available for the current game (for example after switching to FF
    /// MAX), fall back to the first category instead of showing an empty list.
    private func ensureAvailableCategory() {
        guard !availableCategories.contains(category), let first = availableCategories.first else { return }
        category = first
        UserDefaults.standard.set(first.rawValue, forKey: "nsv3.functions.category")
    }

    private func patches(in category: NSV3PatchCategory) -> [NSV3PatchInfo] {
        let entries = NSV3Patches.entries.filter { $0.game == game && $0.patchCategory == category }
        guard category == .aimbot,
              let v2 = entries.first(where: { $0.isCuelloV2 }),
              let cuello = entries.firstIndex(where: { $0.title.hasPrefix("Cuello") && !$0.isCuelloV2 }) else {
            return entries
        }
        var ordered = entries
        ordered.removeAll { $0.isCuelloV2 }
        ordered.insert(v2, at: cuello + 1)
        return ordered
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(availableCategories) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.22)) { category = item }
                        showHoloPreview = false
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        UserDefaults.standard.set(item.rawValue, forKey: "nsv3.functions.category")
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: item.icon)
                                .font(.system(size: 11, weight: .semibold))
                            Text(item.title)
                                .font(.system(size: 12.5, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(category == item ? Color.white : Color.white.opacity(0.58))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background {
                            if category == item {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [accent.opacity(0.76), accent.opacity(0.38)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .shadow(color: accent.opacity(0.35), radius: 10)
                            } else {
                                Capsule()
                                    .fill(Color.white.opacity(0.055))
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.11), lineWidth: 0.7))
                            }
                        }
                    }
                    .buttonStyle(NSV3PressStyle())
                }
            }
            .padding(.vertical, 1)
        }
    }

    @ViewBuilder
    private func patchGroup(title: String, patches: [NSV3PatchInfo]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.53))
                Spacer()
                Text("\(patches.count) FUNCIONES")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.40))
            }
            .padding(.horizontal, 3)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(patches, id: \.uuid) { patch in
                    let isOn = patchID(patch).map { activeIDs.contains($0) } ?? false
                    patchCard(patch, isOn: isOn)
                }
            }
        }
    }

    @ViewBuilder
    private func patchCard(_ patch: NSV3PatchInfo, isOn: Bool) -> some View {
        if patchHoloPreviewKind(patch) != nil {
            NSV3PatchCard(
                title: patch.displayTitle,
                isOn: isOn,
                isBusy: workingID == patch.uuid,
                isDisabled: workingID != nil,
                accent: accent,
                previewAction: { setHoloPreview(!showHoloPreview) }
            ) {
                Task { await toggle(patch) }
            }
        } else {
            NSV3PatchCard(
                title: patch.displayTitle,
                isOn: isOn,
                isBusy: workingID == patch.uuid,
                isDisabled: workingID != nil,
                accent: accent
            ) {
                Task { await toggle(patch) }
            }
        }
    }

    private func patchID(_ info: NSV3PatchInfo) -> UUID? {
        UUID(uuidString: info.uuid)
    }

    private func refreshActive() {
        var active = Set<UUID>()
        for patch in NSV3Patches.entries {
            if let id = patchID(patch), DevicePatchService.latestReceipt(projectID: id) != nil {
                active.insert(id)
            }
        }
        activeIDs = active
    }

    private func toggle(_ info: NSV3PatchInfo) async {
        guard workingID == nil, let id = patchID(info) else { return }
        guard let item = patchStore.items.first(where: { $0.id == id }), let project = item.project else {
            statusMessage = "El parche no está cargado. Pulsa “Volver a descargar parches”."
            syncCenter.refreshInstalled()
            return
        }
        let currentReceipt = DevicePatchService.latestReceipt(projectID: id)
        let wasActive = currentReceipt != nil
        failureDetail = nil
        diagnosticCopied = false
        workingID = info.uuid
        withAnimation(.easeInOut(duration: 0.2)) {
            operation = NSV3PatchOperation(
                kind: wasActive ? .restoring : .injecting,
                title: info.title
            )
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        await Task.yield()
        let started = Date()
        do {
            if wasActive {
                guard let receipt = currentReceipt else {
                    throw NSV3PatchActionError.noActiveReceipt
                }
                try await Task.detached(priority: .userInitiated) {
                    // NS V2 restored over game-modified files without stopping
                    // or asking to close the game; keep that behavior in NS V3.
                    try DevicePatchService.restore(receipt: receipt, allowChangedTargets: true)
                }.value
                activeIDs.remove(id)
                statusMessage = "\(info.title): desactivado en \(elapsed(started))."
                notifications.show(
                    title: "Parche desactivado",
                    message: "\(info.title) · \(elapsed(started))",
                    style: .success
                )
            } else {
                let previous = NSV3Patches.entries.filter { other in
                    guard other.game == info.game, other.uuid != info.uuid,
                          let otherID = UUID(uuidString: other.uuid) else { return false }
                    return activeIDs.contains(otherID) && !info.canRunAlongside(other)
                }
                try await Task.detached(priority: .userInitiated) {
                    let receipts = previous.compactMap { other -> PatchTransactionReceipt? in
                        guard let otherID = UUID(uuidString: other.uuid) else { return nil }
                        return DevicePatchService.latestReceipt(projectID: otherID)
                    }
                    // One grant scope for restore + apply: halves the slow
                    // bad_query round trips on iOS 26. PatchTransaction keeps
                    // its own verified backup/journal; no second BackupCenter
                    // snapshot is needed.
                    _ = try DevicePatchService.restoreAndApply(
                        receipts: receipts,
                        project: project,
                        fast: true
                    )
                }.value
                for other in previous {
                    if let otherID = UUID(uuidString: other.uuid) {
                        activeIDs.remove(otherID)
                    }
                }
                activeIDs.insert(id)
                statusMessage = "\(info.title): activado en \(elapsed(started))."
                notifications.show(
                    title: "Parche activado",
                    message: "\(info.title) · \(elapsed(started))",
                    style: .success
                )
            }
            // The project files did not change during apply/restore. Reloading
            // all 16 .3105 packages here made the "Inyectando" overlay sit for
            // seconds after the actual write had already finished.
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            if let patchError = error as? PatchPackageError,
               let detail = patchError.diagnosticDetail {
                statusMessage = "No se pudo cambiar el parche."
                failureDetail = detail
            } else {
                statusMessage = "No se pudo cambiar el parche: \(error.localizedDescription)"
                failureDetail = error.localizedDescription
            }
            SandboxDiagnostics.recordPatchFailure(
                project: info.title,
                stage: wasActive ? "restaurar" : "aplicar",
                detail: failureDetail ?? error.localizedDescription
            )
            if wasActive {
                failedRestorePatch = info
                failedRestoreDetail = error.localizedDescription
                showRestoreFailure = true
            }
            patchStore.reload()
            refreshActive()
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        withAnimation(.easeInOut(duration: 0.22)) { operation = nil }
        workingID = nil
    }

    /// NS V2/3105 fallback: after a restore failure, allow the user to drop
    /// NS V3's receipt and backups so the patch can be toggled off. Game files
    /// are intentionally not touched; the alert explains that reinstalling or
    /// updating the game is required to return to its original files.
    private func forceDeleteRecovery(_ info: NSV3PatchInfo) async {
        guard workingID == nil, let id = patchID(info) else { return }
        workingID = info.uuid
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        await Task.yield()
        do {
            try await Task.detached(priority: .userInitiated) {
                try DevicePatchService.discardRecovery(projectID: id)
            }.value
            activeIDs.remove(id)
            failedRestorePatch = nil
            failureDetail = nil
            statusMessage = "\(info.title): eliminado a la fuerza. Los cambios del parche pueden seguir en el juego; reinstala o actualiza el juego antes de aplicar otro parche."
            notifications.show(
                title: "Parche eliminado a la fuerza",
                message: "Se borraron el recibo y las copias de seguridad. El juego puede seguir con los cambios; reinstálalo o actualízalo para volver al original.",
                style: .info
            )
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        } catch {
            statusMessage = "No se pudo forzar la eliminación: \(error.localizedDescription)"
            failureDetail = error.localizedDescription
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        workingID = nil
    }

    private func elapsed(_ start: Date) -> String {
        String(format: "%.1f s", Date().timeIntervalSince(start))
    }

    private func copyDiagnostic() {
        UIPasteboard.general.string = NSV3DiagnosticReport.text()
        diagnosticCopied = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            diagnosticCopied = false
        }
    }

    @MainActor
    private func retryDownload() async {
        guard workingID == nil, let session = auth.session else { return }
        failureDetail = nil
        diagnosticCopied = false
        workingID = "download"
        defer { workingID = nil }
        statusMessage = "Descargando parches de NS V3..."
        await syncCenter.retrySync(session: session)
        patchStore.reload()
        refreshActive()
        if syncCenter.installed < NSV3Patches.entries.count {
            statusMessage = "No se descargaron todos los archivos. Pulsa de nuevo para reintentar."
        } else {
            statusMessage = "Archivos actualizados: \(syncCenter.installed) de \(NSV3Patches.entries.count)."
        }
    }
}

enum NSV3PatchActionError: LocalizedError {
    case noActiveReceipt

    var errorDescription: String? {
        switch self {
        case .noActiveReceipt: return "No se encontró el respaldo del parche activo."
        }
    }
}

enum NSV3PatchOperationKind: Equatable {
    case injecting
    case restoring
}

struct NSV3PatchOperation: Equatable {
    let kind: NSV3PatchOperationKind
    let title: String
}

struct NSV3PatchOperationOverlay: View {
    let operation: NSV3PatchOperation
    let accent: Color
    @State private var spin = false
    @State private var pulse = false

    private var isInjecting: Bool { operation.kind == .injecting }

    var body: some View {
        ZStack {
            Color.black.opacity(0.50)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(accent.opacity(0.16))
                        .frame(width: 150, height: 150)
                        .blur(radius: 24)
                    Circle()
                        .stroke(accent.opacity(0.22), lineWidth: 14)
                        .frame(width: 112, height: 112)
                    Circle()
                        .trim(from: 0.02, to: 0.34)
                        .stroke(
                            AngularGradient(
                                colors: [accent, Color.white, accent.opacity(0.25)],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .frame(width: 112, height: 112)
                        .rotationEffect(.degrees(spin ? 360 : 0))
                    Circle()
                        .trim(from: 0.52, to: 0.72)
                        .stroke(accent.opacity(0.55), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 138, height: 138)
                        .rotationEffect(.degrees(spin ? -360 : 0))
                    Image(systemName: isInjecting ? "bolt.fill" : "arrow.uturn.backward")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(color: accent.opacity(0.8), radius: 12)
                        .scaleEffect(pulse ? 1.07 : 0.91)
                }
                VStack(spacing: 5) {
                    Text(isInjecting ? "Inyectando" : "Desinyectando")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(operation.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(accent.opacity(0.95))
                        .multilineTextAlignment(.center)
                    Text(isInjecting ? "Aplicando el parche..." : "Restaurando los archivos originales...")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.62))
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 15)
                .nsv3Glass(radius: 24)
            }
            .padding(.horizontal, 26)
        }
        .onAppear {
            withAnimation(.linear(duration: 1.05).repeatForever(autoreverses: false)) { spin = true }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { pulse = true }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isInjecting ? "Inyectando \(operation.title)" : "Desinyectando \(operation.title)")
    }
}

private struct NSV3Version: Identifiable {
    let id: String
    let detail: String
    let method: String
}

enum NSV3DiagnosticReport {
    static func text() -> String {
        SandboxDiagnostics.exportText(
            probeResult: nil,
            lsLayoutHit: SandboxDiagnosticsView.lsLayoutSummary(),
            logLines: Array(AppLog.shared.entries.suffix(240))
        )
    }
}

struct NSV3DiagnosticsSheet: View {
    var accent: Color = NSV3Theme.mint
    @Environment(\.dismiss) private var dismiss
    @State private var report = ""
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ZStack {
                NSV3LiquidSheetBackground(accent: accent)
                ScrollView {
                    VStack(alignment: .leading, spacing: 13) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("NS V3 · SOPORTE")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(accent)
                            Text("Diagnóstico")
                                .font(.system(size: 34, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Informe de este iPhone listo para copiar y enviar.")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.62))
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                            spacing: 8
                        ) {
                            infoTile("SISTEMA", "iOS \(AppInfo.osVersion) · \(AppInfo.osBuild)")
                            infoTile("DISPOSITIVO", "\(UIDevice.current.model) · \(AppInfo.machineName)")
                            infoTile("ACCESO", SandboxAccess.backend.displayName)
                            infoTile("APP GROUP", SandboxAccess.appGroup ?? "No disponible")
                        }

                        HStack(spacing: 9) {
                            Button {
                                copyReport()
                            } label: {
                                Label(
                                    copied ? "Copiado" : "Copiar diagnóstico",
                                    systemImage: copied ? "checkmark.circle.fill" : "doc.on.doc"
                                )
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(NSV3PressStyle())
                            .nsv3Glass(radius: 18)

                            ShareLink(item: report) {
                                Label("Compartir", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(NSV3PressStyle())
                            .nsv3Glass(radius: 18)
                            .disabled(report.isEmpty)
                        }

                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text("INFORME COMPLETO")
                                    .font(.system(size: 10, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(.white.opacity(0.50))
                                Spacer()
                                Text("Incluye registro reciente")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.38))
                            }
                            Text(report.isEmpty ? "Preparando diagnóstico…" : report)
                                .font(.system(size: 10.2, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.84))
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                                .textSelection(.enabled)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .nsv3Glass(radius: 22)

                        Text("No incluye claves de licencia, tokens de sesión ni contraseñas. Puedes revisar el informe antes de compartirlo.")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.42))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(20)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                        .fontWeight(.semibold)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        refreshReport()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Actualizar diagnóstico")
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .nsv3GlassPresentation()
        .onAppear { refreshReport() }
    }

    private func infoTile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 8.5, weight: .bold))
                .tracking(0.9)
                .foregroundStyle(.white.opacity(0.42))
            Text(value)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.84))
                .lineLimit(2)
                .minimumScaleFactor(0.76)
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        .nsv3Glass(radius: 17)
    }

    private func refreshReport() {
        report = NSV3DiagnosticReport.text()
    }

    private func copyReport() {
        if report.isEmpty { refreshReport() }
        UIPasteboard.general.string = report
        copied = true
        NSV3Haptics.success()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            copied = false
        }
    }
}

struct NSV3CompatibilityView: View {
    let accent: Color
    @Environment(\.appLanguage) private var language
    @AppStorage("nsv3.animations") private var animations = true
    @State private var appeared = false
    @State private var pulse = false
    @State private var showSandboxDiagnostics = false

    private let versions: [NSV3Version] = [
        NSV3Version(id: "iOS 17.0 – 18.7.1", detail: "Kernel · A10 no permitido en iOS 17", method: "kernel"),
        NSV3Version(id: "iOS 18.7.2 – 18.7.10", detail: "hotd0g · contenedores de apps · sin App Group", method: "hotd0g"),
        NSV3Version(id: "iOS 26.0 – 26.6.1", detail: "Acceso por bad_query", method: "bad_query"),
        NSV3Version(id: "iOS 26.6.2 – 26.7.2", detail: "worse_query · requiere App Group", method: "worse_query"),
        NSV3Version(id: "iOS 27.0 – 27.2", detail: "worse_query · requiere App Group", method: "worse_query"),
        NSV3Version(id: "iOS 27.3 beta 1", detail: "Build 24C5037i · App Group", method: "verificada")
    ]

    private var supported: Bool {
        let version = AppInfo.versionTuple
        return ExploitSupportPolicy.isSupported(
            major: version.major,
            minor: version.minor,
            patch: version.patch,
            build: AppInfo.cachedOSBuild,
            isA10: DeviceCPU.isA10
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                NSV3Header(
                    eyebrow: "NS SOFTWARE",
                    title: "Compatibilidad",
                    subtitle: "Versiones de iOS y modelos compatibles",
                    titleSize: 41
                )
                deviceCard
                sectionLabel("VERSIONES DE iOS", trailing: "SOPORTE")
                VStack(spacing: 6) {
                    ForEach(Array(versions.enumerated()), id: \.offset) { entry in
                        versionRow(entry.element, index: entry.offset)
                    }
                }
                sectionLabel("MODELOS", trailing: "COMPATIBLES")
                modelBox
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 10)
                    .animation(
                        animations ? .easeOut(duration: 0.5).delay(0.34) : nil,
                        value: appeared
                    )
                warningBox
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 10)
                    .animation(
                        animations ? .easeOut(duration: 0.5).delay(0.42) : nil,
                        value: appeared
                    )
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            appeared = true
            if animations { pulse = true }
        }
        .sheet(isPresented: $showSandboxDiagnostics) {
            NavigationStack {
                SandboxDiagnosticsView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(language.text("common.close")) {
                                showSandboxDiagnostics = false
                            }
                        }
                    }
            }
            .environment(\.appLanguage, language)
        }
    }

    private var statusTint: Color {
        supported ? NSV3Theme.mint : NSV3Theme.warm
    }

    private var deviceCard: some View {
        HStack(spacing: 10) {
            ZStack {
                if animations {
                    Circle()
                        .stroke(statusTint.opacity(0.45), lineWidth: 1.2)
                        .frame(width: 31, height: 31)
                        .scaleEffect(pulse ? 1.55 : 1.0)
                        .opacity(pulse ? 0 : 0.85)
                        .animation(
                            .easeInOut(duration: 1.9).repeatForever(autoreverses: false),
                            value: pulse
                        )
                }
                Circle()
                    .fill(statusTint.opacity(0.26))
                    .frame(width: 31, height: 31)
                Image(systemName: supported ? "checkmark" : "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("TU DISPOSITIVO")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.50))
                Text("\(UIDevice.current.model) · iOS \(AppInfo.osVersion)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Spacer()
            Text(supported ? "Compatible" : "No compatible")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(supported ? Color(red: 0.76, green: 1.0, blue: 0.93) : NSV3Theme.warm)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(supported ? NSV3Theme.mint.opacity(0.15) : NSV3Theme.warm.opacity(0.15))
                )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .nsv3Glass(radius: 24)
    }

    private func sectionLabel(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.52))
            Spacer()
            Text(trailing)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.40))
        }
        .padding(.horizontal, 3)
        .padding(.top, 7)
    }

    private func methodTint(_ method: String) -> Color {
        switch method {
        case "kernel": return NSV3Theme.mint
        case "bad_query": return accent
        case "worse_query": return Color(red: 0.68, green: 0.50, blue: 1.0)
        case "hotd0g": return Color(red: 0.42, green: 0.76, blue: 0.96)
        default: return NSV3Theme.warm
        }
    }

    private func methodIcon(_ method: String) -> String {
        switch method {
        case "kernel": return "cpu"
        case "bad_query": return "key.fill"
        case "worse_query": return "wrench.and.screwdriver.fill"
        case "hotd0g": return "externaldrive.fill"
        default: return "checkmark.seal.fill"
        }
    }

    private func versionRow(_ version: NSV3Version, index: Int) -> some View {
        let tint = methodTint(version.method)
        return HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(tint.opacity(0.16))
                    .frame(width: 34, height: 34)
                Image(systemName: methodIcon(version.method))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(version.id)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text(version.detail)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.54))
            }
            Spacer(minLength: 4)
            HStack(spacing: 5) {
                Circle()
                    .fill(tint)
                    .frame(width: 5, height: 5)
                    .shadow(color: tint.opacity(0.8), radius: 3)
                Text(version.method)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tint.opacity(0.95))
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .background(tint.opacity(0.13), in: Capsule())
            .overlay(Capsule().strokeBorder(tint.opacity(0.28), lineWidth: 0.6))
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .nsv3Glass(radius: 19)
        .overlay(alignment: .leading) {
            Capsule()
                .fill(tint.opacity(0.9))
                .frame(width: 3, height: 24)
                .padding(.leading, 0)
        }
        .shadow(color: tint.opacity(0.12), radius: 10, x: 0, y: 4)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 14)
        .animation(
            animations
                ? .spring(response: 0.55, dampingFraction: 0.84).delay(Double(index) * 0.055)
                : nil,
            value: appeared
        )
    }

    private var modelBox: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("iPhone XS / XS Max / XR y posteriores")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white)
            Text("iOS 17–18.7.1 (kernel) · iOS 18.7.2–18.7.10 (hotd0g para parches y carpetas de apps) · iPhone 11 y posteriores en iOS 26–27.2. iPad que ejecute una versión compatible. A10 (iPhone 7, iPad 6/7): sin kernel en iOS 17.")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.64))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .nsv3Glass(radius: 21)
    }

    private var warningBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No compatible: iOS 15–16, iOS 18.7.11+, iOS 27.3 beta 2+ o builds no verificadas. En iOS 18.7.2–18.7.10, hotd0g permite aplicar parches en contenedores de apps; MobileGestalt y Supervised Mode necesitan kernel. Sin jailbreak. App Group obligatorio solo para worse_query.")
                .font(.system(size: 9.5))
                .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.84).opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            if SandboxAccess.backend == .hotd0g {
                Button {
                    showSandboxDiagnostics = true
                } label: {
                    Label("Diagnóstico hotd0g: probar acceso o elegir carrier", systemImage: "stethoscope")
                        .font(.system(size: 10, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color(red: 0.42, green: 0.76, blue: 0.96))
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(NSV3Theme.warm.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .strokeBorder(NSV3Theme.warm.opacity(0.30), lineWidth: 1)
                )
        )
    }
}

struct NSV3Developer: Identifiable {
    let id: String
    let name: String
    let handle: String
    let avatarName: String
    let url: URL
}

enum NSV3Developers {
    static let entries: [NSV3Developer] = [
        NSV3Developer(
            id: "932762773404934214",
            name: "NAKY",
            handle: "@nakycss",
            avatarName: "NSV3DiscordDev",
            url: URL(string: "https://discord.com/users/932762773404934214")!
        )
    ]
}

struct NSV3SettingsView: View {
    let accent: Color
    @ObservedObject var communityModel: NSV3CommunityModel
    @EnvironmentObject private var auth: NSV3AuthSession
    @EnvironmentObject private var notifications: NSV3NotificationPresenter
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.customAccentHex") private var customAccentHex = ""
    @AppStorage("nsv3.animations") private var animations = true
    @AppStorage("nsv3.glass") private var glassLevel = 0.70
    @AppStorage("nsv3.background") private var selectedBackground = ""
    @AppStorage("nsv3.backgroundCatalogRevision") private var backgroundCatalogRevision = 0.0
    @AppStorage("nsv3.cover.assetId") private var coverAssetID = ""
    @AppStorage("nsv3.bannerCatalogRevision") private var bannerCatalogRevision = 0.0
    @AppStorage("nsv3.profileName") private var profileName = ""
    @AppStorage("nsv3.discord.id") private var discordID = ""
    @AppStorage("nsv3.discord.verified") private var discordVerified = false
    @AppStorage("nsv3.discord.name") private var discordName = ""
    @AppStorage("nsv3.discord.handle") private var discordHandle = ""
    @AppStorage("nsv3.autoLogin") private var autoLogin = false
    @State private var revealKey = false
    @State private var copiedKey = false
    @State private var showColorPicker = false
    @State private var showNameEditor = false
    @State private var draftName = ""
    @State private var showUsernameEditor = false
    @State private var draftUsername = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var loginPhotoItem: PhotosPickerItem?
    @State private var showBackgroundPicker = false
    @State private var showCoverPicker = false
    @AppStorage("nsv3.mediaRevision") private var mediaRevision = 0
    @AppStorage("nsv3.avatarRevision") private var avatarRevision = 0.0
    @AppStorage("nsv3.bannerRevision") private var bannerRevision = 0.0
    @State private var showDiscordLink = false
    @State private var selectedBannerItem: PhotosPickerItem?
    @State private var showProfileBannerEditor = false
    @State private var bannerError: String?
    @State private var discordDraft = ""
    @State private var discordBusy = false
    @State private var discordMessage = ""
    @State private var showAvatarCrop = false
    @State private var pendingAvatarData: Data?
    @State private var pendingAvatarIsNew = false
    @State private var avatarCropApplied = false
    @State private var avatarCropError: String?
    @StateObject private var discordAuth = NSV3DiscordAuth.shared
    @State private var downloadingBackgroundID = ""
    @State private var backgroundMessage = ""
    private let backgroundColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                NSV3Header(
                    eyebrow: "NS SOFTWARE",
                    title: "Ajustes",
                    subtitle: "Cuenta, apariencia y sistema"
                )
                accountCard
                devsCard
                sectionLabel("APARIENCIA · LIQUID GLASS", trailing: "ESTILO")
                colorRow
                animationsRow
                glassRow
                coverSection
                backgroundSection
                sectionLabel("INICIO DE SESIÓN", trailing: "LOGIN")
                loginImageRow
                autoLoginRow
                Link(destination: URL(string: "https://discord.gg/nssoftware")!) {
                    HStack(spacing: 10) {
                        NSV3IconBadge(text: "DC", accent: accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Comunidad oficial")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("discord.gg/nssoftware")
                                .font(.system(size: 9.5))
                                .foregroundStyle(.white.opacity(0.52))
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.44))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 9)
                    .frame(minHeight: 55)
                    .contentShape(Rectangle())
                    .nsv3Glass(radius: 21)
                }
                .buttonStyle(NSV3PressStyle())
                Button {
                    auth.logout()
                } label: {
                    Text("Cerrar sesión")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color(red: 1.0, green: 0.76, blue: 0.82))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                }
                .buttonStyle(NSV3PressStyle())
                .nsv3Glass(radius: 19)
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showColorPicker) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 16) {
                    ColorPicker(
                        "Color de interfaz",
                        selection: customColorBinding,
                        supportsOpacity: false
                    )
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(18)
                    .nsv3Glass(radius: 22)
                    Text("El color se aplica al instante en botones, cristal y fondo.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                    Spacer()
                }
                .padding(20)
                .navigationTitle("Color personalizado")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Listo") { showColorPicker = false }
                    }
                }
            }
            .presentationDetents([.medium])
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showBackgroundPicker) {
            NSV3BackgroundPickerSheet(accent: accent)
                .environmentObject(auth)
        }
        .sheet(isPresented: $showCoverPicker) {
            NSV3CoverBannerPickerSheet(accent: accent)
                .environmentObject(auth)
        }
        .sheet(isPresented: $showProfileBannerEditor) {
            NSV3ProfileBannerEditorSheet(accent: accent)
                .environmentObject(auth)
        }
        .alert("Tu nombre", isPresented: $showNameEditor) {
            TextField("YourName", text: $draftName)
            Button("Guardar") {
                saveProfileName(draftName)
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se mostrará en Inicio y Ajustes.")
        }
        .alert("Tu @usuario", isPresented: $showUsernameEditor) {
            TextField("tu_usuario", text: $draftUsername)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Guardar") {
                saveUsername(draftUsername)
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("De 3 a 20 letras minúsculas, números o guion bajo. Es único y sirve para identificar tu perfil y tus roles.")
        }
        .alert("Conectar Discord", isPresented: $showDiscordLink) {
            TextField("ID numérico de Discord", text: $discordDraft)
                .keyboardType(.numberPad)
            Button("Conectar") {
                Task { await connectDiscord(discordDraft) }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Pega el ID de tu cuenta. Se mostrarán tu nombre y tu foto; si eres el propietario saldrá tu verificado.")
        }
        .onChange(of: selectedBannerItem) { item in
            guard let item else { return }
            Task { @MainActor in
                guard let data = try? await item.loadTransferable(type: Data.self),
                      UIImage(data: data) != nil else {
                    bannerError = "Elige una imagen válida para el banner."
                    selectedBannerItem = nil
                    return
                }
                do {
                    try NSV3ProfileStore.saveBanner(data)
                    NSV3ProfileStore.markBannerManual()
                    bannerError = nil
                    bannerRevision = Date().timeIntervalSince1970
                    NSV3Haptics.success()
                    notifications.show(
                        title: "Banner actualizado",
                        message: "Ya se ve en tu perfil y en esta tarjeta.",
                        style: .success
                    )
                } catch {
                    bannerError = "No se pudo guardar el banner."
                }
                selectedBannerItem = nil
            }
        }
        .onChange(of: selectedPhotoItem) { item in
            guard let item else { return }
            Task { @MainActor in
                guard let data = try? await item.loadTransferable(type: Data.self),
                      UIImage(data: data) != nil else {
                    notifications.show(
                        title: "No se pudo usar la foto",
                        message: "Elige una imagen o un GIF válido.",
                        style: .info
                    )
                    return
                }
                selectedPhotoItem = nil
                if NSV3GIFLoader.isAnimated(data: data) {
                    do {
                        try NSV3ProfileStore.saveAvatar(data)
                        NSV3ProfileStore.markAvatarManual()
                        pendingAvatarData = nil
                        pendingAvatarIsNew = false
                        avatarCropApplied = false
                        avatarCropError = nil
                        avatarRevision = Date().timeIntervalSince1970
                        NSV3Haptics.success()
                        notifications.show(
                            title: "GIF de perfil guardado",
                            message: "Tu avatar conserva la animación y se ve completo dentro del círculo.",
                            style: .success
                        )
                    } catch {
                        notifications.show(
                            title: "No se pudo guardar el GIF",
                            message: error.localizedDescription,
                            style: .info
                        )
                    }
                    return
                }
                pendingAvatarData = data
                pendingAvatarIsNew = true
                avatarCropApplied = false
                avatarCropError = nil
                showAvatarCrop = true
            }
        }
        .onChange(of: loginPhotoItem) { item in
            guard let item else { return }
            Task { @MainActor in
                guard let data = try? await item.loadTransferable(type: Data.self),
                      UIImage(data: data) != nil else {
                    notifications.show(
                        title: "No se pudo usar la foto",
                        message: "Elige una imagen o un GIF válido.",
                        style: .info
                    )
                    return
                }
                do {
                    try NSV3MediaStore.save(data, for: "login")
                    NSV3Haptics.success()
                    notifications.show(
                        title: "Foto del login actualizada",
                        message: "La nueva imagen ya se ve al abrir la aplicación.",
                        style: .success
                    )
                } catch {
                    notifications.show(
                        title: "No se pudo guardar la foto",
                        message: error.localizedDescription,
                        style: .info
                    )
                }
            }
        }
        .fullScreenCover(isPresented: $showAvatarCrop) {
            NSV3AvatarCropView(
                image: pendingAvatarData.flatMap { UIImage(data: $0) },
                accent: accent,
                onApply: { cropped in
                    do {
                        guard let png = cropped.pngData() else {
                            throw NSError(
                                domain: "NSV3Profile",
                                code: 1,
                                userInfo: [NSLocalizedDescriptionKey: "No se pudo preparar la foto."]
                            )
                        }
                        if pendingAvatarIsNew {
                            guard let original = pendingAvatarData else {
                                throw NSError(
                                    domain: "NSV3Profile",
                                    code: 2,
                                    userInfo: [NSLocalizedDescriptionKey: "No se encontró la foto original."]
                                )
                            }
                            try NSV3ProfileStore.saveCroppedAvatar(png, original: original)
                        } else {
                            try NSV3ProfileStore.saveCroppedAvatar(png)
                        }
                        NSV3ProfileStore.markAvatarManual()
                        avatarCropApplied = true
                        avatarCropError = nil
                    } catch {
                        avatarCropApplied = false
                        avatarCropError = error.localizedDescription
                    }
                }
            )
        }
        .onChange(of: showAvatarCrop) { presented in
            guard !presented else { return }
            if avatarCropApplied {
                NSV3Haptics.success()
                notifications.show(
                    title: "Foto de perfil actualizada",
                    message: "El círculo elegido ya se ve en Inicio y Ajustes.",
                    style: .success
                )
            } else if let avatarCropError {
                notifications.show(
                    title: "No se pudo guardar la foto",
                    message: avatarCropError,
                    style: .info
                )
            }
            pendingAvatarData = nil
            pendingAvatarIsNew = false
            avatarCropApplied = false
            avatarCropError = nil
        }
    }

    private var autoLoginRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.open.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 34, height: 34)
                .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Inicio automático")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Entrar sin escribir la clave al abrir la app")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.52))
            }
            Spacer(minLength: 4)
            Toggle("", isOn: $autoLogin)
                .labelsHidden()
                .tint(accent)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .nsv3Glass(radius: 21)
    }

    private var loginImageRow: some View {
        HStack(spacing: 11) {
            NSV3StoredMediaView(key: "login", fallbackName: "NSV3Hero", fit: true)
                .frame(width: 58, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.7)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text("Foto del login")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text("La que se ve al abrir la aplicación")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.52))
            }
            Spacer(minLength: 4)
            if NSV3MediaStore.data(for: "login") != nil {
                Button("Quitar") {
                    NSV3MediaStore.reset("login")
                    NSV3Haptics.light()
                    notifications.show(
                        title: "Foto del login restaurada",
                        message: "Se volverá a mostrar la imagen original.",
                        style: .info
                    )
                }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                    .buttonStyle(NSV3PressStyle())
            }
            PhotosPicker(selection: $loginPhotoItem, matching: .images) {
                Text("Elegir")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(accent.opacity(0.72), in: Capsule())
            }
            .buttonStyle(NSV3PressStyle())
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .nsv3Glass(radius: 21)
    }

    private var expiryLine: String {
        guard let expiry = auth.session?.licenseExpiry else {
            return "NS IOS V3 · licencia activa"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateFormat = "d MMM yyyy"
        return "Vence el \(formatter.string(from: expiry)) · NS IOS V3"
    }

    private var displayName: String {
        let trimmed = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "YourName" : trimmed
    }

    private var isVerifiedDiscord: Bool {
        discordVerified && discordAuth.isVerified
    }

    @MainActor
    private func connectDiscord(_ raw: String) async {
        let id = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard id.count >= 15, UInt64(id) != nil else {
            discordMessage = "ID de Discord no válido."
            return
        }
        discordBusy = true
        discordMessage = "Conectando con Discord..."
        defer { discordBusy = false }
        do {
            guard let profileURL = URL(string: "https://japi.rest/discord/v1/user/\(id)") else {
                discordMessage = "URL de Discord no válida."
                return
            }
            let (data, response) = try await URLSession.shared.data(from: profileURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let profile = json["data"] as? [String: Any],
                  let username = profile["username"] as? String else {
                discordMessage = "No se pudo leer tu perfil de Discord."
                return
            }
            let global = (profile["global_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = (global?.isEmpty == false ? global : nil) ?? username
            let avatar = profile["avatar"] as? String ?? ""
            var avatarURL: URL?
            if avatar.hasPrefix("a_") {
                avatarURL = URL(string: "https://cdn.discordapp.com/avatars/\(id)/\(avatar).gif?size=256")
            } else if !avatar.isEmpty {
                avatarURL = URL(string: "https://cdn.discordapp.com/avatars/\(id)/\(avatar).png?size=256")
            } else {
                let index = (UInt64(id) ?? 0) >> 22
                avatarURL = URL(string: "https://cdn.discordapp.com/embed/avatars/\(index % 6).png")
            }
            if let avatarURL {
                let downloaded = try? await URLSession.shared.data(from: avatarURL)
                if let imageData = downloaded?.0, !imageData.isEmpty {
                    try? NSV3ProfileStore.saveAvatar(imageData)
                    NSV3ProfileStore.markAvatarFromDiscord(
                        tag: avatar.isEmpty ? "default-\(id)" : avatar
                    )
                }
            }
            discordID = id
            discordName = name
            discordHandle = username
            profileName = name
            discordMessage = isVerifiedDiscord ? "Cuenta verificada." : ""
        } catch {
            discordMessage = "No se pudo conectar Discord: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func refreshDiscordAvatar() async {
        let updated = await discordAuth.reapplyAvatar()
        if updated {
            NSV3Haptics.success()
            notifications.show(
                title: "Foto de Discord actualizada",
                message: "Tu foto de Discord ya se ve sin recortes automáticos.",
                style: .success
            )
        } else if let error = discordAuth.errorMessage {
            notifications.show(
                title: "No se pudo usar la foto de Discord",
                message: error,
                style: .info
            )
        }
    }

    private func beginAdjustingAvatar() {
        guard let source = NSV3ProfileStore.avatarSourceData() ?? NSV3ProfileStore.avatarData() else { return }
        pendingAvatarData = source
        pendingAvatarIsNew = false
        avatarCropApplied = false
        avatarCropError = nil
        showAvatarCrop = true
    }

    private var hasAvatarToAdjust: Bool {
        avatarRevision > 0 && NSV3ProfileStore.avatarData() != nil
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            bannerEditor
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    NSV3ProfileAvatar(size: 64)
                        .overlay(
                        Circle().strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.82), accent.opacity(0.62)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.3
                        )
                    )
                    .shadow(color: accent.opacity(0.52), radius: 13)
                    HStack(alignment: .bottom, spacing: 2) {
                        if hasAvatarToAdjust {
                            Button {
                                beginAdjustingAvatar()
                            } label: {
                                Image(systemName: "crop")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 22, height: 22)
                                    .background(accent.opacity(0.78), in: Circle())
                                    .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.7))
                            }
                            .buttonStyle(NSV3PressStyle())
                            .accessibilityLabel("Ajustar foto actual")
                        }
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(accent.opacity(0.92), in: Circle())
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 0.8))
                        }
                        .buttonStyle(NSV3PressStyle())
                        .accessibilityLabel("Cambiar foto de perfil")
                    }
                }
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(displayName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(communityRoleLabel)
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(accent.opacity(0.13)))
                            .overlay(Capsule().strokeBorder(accent.opacity(0.25), lineWidth: 0.6))
                        if isVerifiedDiscord || communityModel.ownVerified {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color(red: 0.28, green: 0.72, blue: 1.0))
                                .accessibilityLabel("Cuenta verificada")
                        }
                        Button {
                            draftName = profileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? "YourName" : profileName
                            showNameEditor = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white.opacity(0.74))
                                .frame(width: 24, height: 24)
                                .background(.white.opacity(0.08), in: Circle())
                        }
                        .buttonStyle(NSV3PressStyle())
                        .accessibilityLabel("Cambiar nombre")
                    }
                    Text(remainingLine)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Tiempo restante · NS IOS")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.56))
                    HStack(spacing: 5) {
                        Text("@\(communityModel.ownUsername.isEmpty ? "usuario" : communityModel.ownUsername)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(accent.opacity(0.90))
                            .lineLimit(1)
                        Button {
                            draftUsername = communityModel.ownUsername
                            showUsernameEditor = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.66))
                                .frame(width: 21, height: 21)
                                .background(.white.opacity(0.08), in: Circle())
                        }
                        .buttonStyle(NSV3PressStyle())
                        .accessibilityLabel("Cambiar @usuario")
                    }
                }
                Spacer(minLength: 4)
                Text("Activa")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(NSV3Theme.activeGreen)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(NSV3Theme.activeGreen.opacity(0.13)))
                    .overlay(Capsule().strokeBorder(NSV3Theme.activeGreen.opacity(0.34), lineWidth: 0.7))
            }
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
            HStack(spacing: 8) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accent)
                Text("Comunidad · \(communityRoleLabel)")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
                Spacer(minLength: 4)
                Text("\(communityModel.ownMessagesCount) mensajes · \(communityModel.ownGuidesCount) guías")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.44))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            HStack(spacing: 7) {
                Text("KEY GUARDADA")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.52))
                Spacer()
                if copiedKey {
                    Text("Key copiada")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(NSV3Theme.activeGreen)
                }
                Button {
                    revealKey.toggle()
                } label: {
                    Image(systemName: revealKey ? "eye.slash" : "eye")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.76))
                        .frame(width: 29, height: 29)
                        .contentShape(Rectangle())
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel(revealKey ? "Ocultar key" : "Mostrar key")
                Button {
                    guard !auth.rememberedKey.isEmpty else { return }
                    UIPasteboard.general.string = auth.rememberedKey
                    copiedKey = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        copiedKey = false
                    }
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.76))
                        .frame(width: 29, height: 29)
                        .contentShape(Rectangle())
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(auth.rememberedKey.isEmpty)
                .accessibilityLabel("Copiar key")
            }
            Text(auth.rememberedKey.isEmpty ? "No guardada" : (revealKey ? auth.rememberedKey : "••••••••••••"))
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
            HStack(spacing: 8) {
                Image(systemName: "iphone")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accent)
                Text("\(UIDevice.current.model) · iOS \(AppInfo.osVersion)")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.90))
                Spacer(minLength: 4)
            }
            Text(expiryLine)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.56))
            if discordAuth.profile != nil {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(red: 0.28, green: 0.72, blue: 1.0))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Discord conectado")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.90))
                        Text("@\(discordHandle)\(isVerifiedDiscord ? " · Verificado" : "")")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.52))
                    }
                    Spacer(minLength: 4)
                    Button("Desconectar") { discordAuth.disconnect() }
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.68))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.07), in: Capsule())
                        .buttonStyle(NSV3PressStyle())
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            } else {
                Button { discordAuth.startConnect() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 29, height: 29)
                            .background(Color(red: 0.33, green: 0.39, blue: 0.96), in: Circle())
                        Text("Conectar con Discord")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.90))
                        Spacer(minLength: 4)
                        if discordAuth.isBusy { NSV3GlassSpinner(size: 14, lineWidth: 1.8) }
                        else { Image(systemName: "arrow.up.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.46)) }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
            }
            if discordAuth.profile != nil {
                Button {
                    Task { await refreshDiscordAvatar() }
                } label: {
                    HStack(spacing: 7) {
                        if discordAuth.isBusy {
                            NSV3GlassSpinner(size: 13, lineWidth: 1.7)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        Text("Usar mi foto de Discord")
                        Spacer(minLength: 4)
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(discordAuth.isBusy)
            }
            if discordAuth.profile?.bannerURL != nil {
                Button {
                    Task { @MainActor in
                        if await discordAuth.reapplyBanner() {
                            bannerRevision = Date().timeIntervalSince1970
                            NSV3Haptics.success()
                            notifications.show(
                                title: "Banner de Discord aplicado",
                                message: "Se mantiene el que elijas; puedes cambiarlo o quitarlo cuando quieras.",
                                style: .success
                            )
                        } else if let error = discordAuth.errorMessage {
                            notifications.show(
                                title: "No se pudo usar el banner de Discord",
                                message: error,
                                style: .info
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        if discordAuth.isBusy {
                            NSV3GlassSpinner(size: 13, lineWidth: 1.7)
                        } else {
                            Image(systemName: "photo.fill")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        Text("Usar mi banner de Discord")
                        Spacer(minLength: 4)
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(discordAuth.isBusy)
            }
            if let discordBio = discordAuth.profile?.bio,
               !discordBio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    Task { @MainActor in
                        if let message = await communityModel.updateBio(
                            session: auth.session,
                            bio: String(discordBio.prefix(240))
                        ) {
                            notifications.show(
                                title: "No se pudo usar la biografía de Discord",
                                message: message,
                                style: .info
                            )
                        } else {
                            NSV3Haptics.success()
                            notifications.show(
                                title: "Biografía de Discord aplicada",
                                message: "Puedes cambiar el banner o la foto sin modificar esta biografía.",
                                style: .success
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "text.quote")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Usar mi biografía de Discord")
                        Spacer(minLength: 4)
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
            }
            if let error = discordAuth.errorMessage, !error.isEmpty {
                Text(error)
                    .font(.system(size: 9.5))
                    .foregroundStyle(NSV3Theme.warm)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .nsv3Glass(radius: 27)
    }

    private var communityRoleLabel: String {
        switch communityModel.ownRole {
        case "founder": return "Dev"
        case "moderator": return "Admin"
        default: return "Miembro"
        }
    }

    private func saveProfileName(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            notifications.show(
                title: "Nombre vacío",
                message: "Escribe un nombre para tu perfil.",
                style: .info
            )
            return
        }
        let previous = profileName
        profileName = trimmed
        guard trimmed != communityModel.ownDisplayName else { return }
        Task { @MainActor in
            if let message = await communityModel.updateDisplayName(
                session: auth.session,
                displayName: trimmed
            ) {
                profileName = previous
                notifications.show(
                    title: "No se pudo cambiar el nombre",
                    message: message,
                    style: .info
                )
            } else {
                NSV3Haptics.success()
                notifications.show(
                    title: "Nombre actualizado",
                    message: "Tu nombre de Comunidad ya está guardado.",
                    style: .success
                )
            }
        }
    }

    private func saveUsername(_ raw: String) {
        let normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "@", with: "")
            .lowercased()
        guard !normalized.isEmpty, normalized != communityModel.ownUsername else { return }
        Task { @MainActor in
            if let message = await communityModel.updateUsername(
                session: auth.session,
                username: normalized
            ) {
                notifications.show(
                    title: "No se pudo cambiar el @usuario",
                    message: message,
                    style: .info
                )
            } else {
                NSV3Haptics.success()
                notifications.show(
                    title: "@usuario actualizado",
                    message: "Ya se usa para identificar tu perfil en Comunidad.",
                    style: .success
                )
            }
        }
    }

    private var bannerEditor: some View {
        VStack(alignment: .leading, spacing: 5) {
            ZStack(alignment: .topTrailing) {
                NSV3ProfileBannerView(
                    accent: accent,
                    colors: [accent, Color(red: 0.36, green: 0.33, blue: 0.96)],
                    cornerRadius: 22
                )
                Button {
                    showProfileBannerEditor = true
                    NSV3Haptics.light()
                } label: {
                    Label("Editar banner", systemImage: "slider.horizontal.3")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.24), lineWidth: 0.7))
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel("Editar banner: tamaño, encuadre y banners animados")
                .padding(9)
            }
            if let bannerError {
                Text(bannerError)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(NSV3Theme.warm)
            }
        }
    }

    private var remainingLine: String {
        guard let expiry = auth.session?.licenseExpiry else { return "Sin vencimiento" }
        let seconds = max(0, Int(expiry.timeIntervalSinceNow))
        if seconds == 0 { return "Vencida" }
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60
        if days > 0 { return "\(days) d \(hours) h" }
        if hours > 0 { return "\(hours) h \(minutes) min" }
        return "\(max(1, minutes)) min"
    }

    private var customColorBinding: Binding<Color> {
        Binding(
            get: { NSV3Theme.accent(accentIndex, customHex: customAccentHex) },
            set: { newColor in
                if let hex = NSV3Theme.hexString(from: newColor) {
                    customAccentHex = hex
                }
            }
        )
    }

    private var licenseCard: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(accent.opacity(0.42))
                    .frame(width: 41, height: 41)
                Text("NS")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("LICENCIA ACTIVA")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.50))
                Text("NSV3-••••-••••")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(expiryLine)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.55))
                Text("Tiempo restante: \(remainingLine)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
            }
            Spacer(minLength: 4)
            Text("Activa")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color(red: 0.76, green: 1.0, blue: 0.93))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Capsule().fill(NSV3Theme.mint.opacity(0.15)))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .nsv3Glass(radius: 25)
    }

    private var keyCard: some View {
        HStack(spacing: 10) {
            NSV3IconBadge(text: "KEY", accent: accent)
            VStack(alignment: .leading, spacing: 1) {
                Text("KEY GUARDADA")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.50))
                Text(auth.rememberedKey.isEmpty ? "No guardada" : (revealKey ? auth.rememberedKey : "••••••••••••"))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if copiedKey {
                    Text("Key copiada")
                        .font(.system(size: 9.5))
                        .foregroundStyle(NSV3Theme.mint)
                }
            }
            Spacer(minLength: 4)
            Button {
                revealKey.toggle()
            } label: {
                Image(systemName: revealKey ? "eye.slash" : "eye")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
                    .frame(width: 30, height: 32)
            }
            .buttonStyle(NSV3PressStyle())
            .accessibilityLabel(revealKey ? "Ocultar key" : "Mostrar key")
            Button {
                guard !auth.rememberedKey.isEmpty else { return }
                UIPasteboard.general.string = auth.rememberedKey
                copiedKey = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                    copiedKey = false
                }
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(auth.rememberedKey.isEmpty)
            .accessibilityLabel("Copiar key")
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(minHeight: 55)
        .nsv3Glass(radius: 21)
    }

    private var deviceCard: some View {
        HStack(spacing: 10) {
            NSV3IconBadge(text: "DE", accent: accent)
            VStack(alignment: .leading, spacing: 1) {
                Text("DISPOSITIVO")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.50))
                Text("\(UIDevice.current.model) · iOS \(AppInfo.osVersion)")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Compatibilidad verificada en la pestaña Compatibilidad")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.50))
            }
            Spacer(minLength: 4)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(minHeight: 55)
        .nsv3Glass(radius: 21)
    }

    private var creditsCard: some View {
        HStack(spacing: 10) {
            Text("✦")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.09))
                )
            VStack(alignment: .leading, spacing: 1) {
                Text("CRÉDITOS")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.50))
                Text("NS SOFTWARE")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Base 3106 · GPL-3.0 · QuinnTang")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .nsv3Glass(radius: 20)
    }

    private var devsCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("DEVS · DESARROLLADORES")
                .font(.system(size: 9, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.50))
                .padding(.horizontal, 3)
            ForEach(NSV3Developers.entries) { developer in
                Link(destination: developer.url) {
                    HStack(spacing: 11) {
                        NSV3DiscordAvatarView(url: developerAvatarURL(for: developer))
                            .frame(width: 48, height: 48)
                            .clipShape(Circle())
                            .overlay(
                                Circle().strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.7), accent.opacity(0.55)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                            )
                        VStack(alignment: .leading, spacing: 1) {
                            Text(developerDisplayName(developer))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                            Text(developerHandle(developer))
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.52))
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.46))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 10)
                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .nsv3Glass(radius: 22)
            }
        }
    }

    private func matchedDeveloperProfile(_ developer: NSV3Developer) -> NSV3DiscordProfile? {
        guard let profile = discordAuth.profile, profile.id == developer.id else { return nil }
        return profile
    }

    private func developerAvatarURL(for developer: NSV3Developer) -> URL? {
        matchedDeveloperProfile(developer)?.avatarURL
    }

    private func developerDisplayName(_ developer: NSV3Developer) -> String {
        guard let profile = matchedDeveloperProfile(developer) else { return developer.name }
        let name = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? developer.name : name
    }

    private func developerHandle(_ developer: NSV3Developer) -> String {
        guard let profile = matchedDeveloperProfile(developer) else { return developer.handle }
        return "@\(profile.username)"
    }

    @ViewBuilder
    private var coverSection: some View {
        sectionLabel("BANNER DE LA APP", trailing: "PRINCIPAL")
        Button {
            showCoverPicker = true
        } label: {
            HStack(spacing: 11) {
                coverPreview
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cambiar banner de la app")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(coverLabel)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Text("Ver banners")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent.opacity(0.86))
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.42))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .contentShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 21)
        Text("Se muestra en Inicio y Funciones. Es independiente del fondo de la app y del banner de tu perfil.")
            .font(.system(size: 9.5))
            .foregroundStyle(.white.opacity(0.40))
            .padding(.horizontal, 3)
            .padding(.bottom, 2)
    }

    private var coverLabel: String {
        _ = bannerCatalogRevision
        guard !coverAssetID.isEmpty else { return "Banner NS" }
        return NSV3Banners.entries.first(where: { $0.id == coverAssetID })?.label ?? "Banner animado"
    }

    private var coverPreview: some View {
        Group {
            if coverAssetID.isEmpty {
                Image("NSV3BannerDefault")
                    .resizable()
                    .scaledToFill()
            } else if let info = NSV3Banners.entries.first(where: { $0.id == coverAssetID }),
                      let url = NSV3Backgrounds.fileURL(for: info),
                      FileManager.default.fileExists(atPath: url.path) {
                NSV3GIFBackgroundView(url: url, animated: false)
            } else {
                LinearGradient(
                    colors: [accent.opacity(0.7), Color(red: 0.15, green: 0.10, blue: 0.36)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .frame(width: 58, height: 42)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.7)
        )
    }

    @ViewBuilder
    private var backgroundSection: some View {
        sectionLabel("FONDO DE LA APP", trailing: "NS V3")
        Button {
            showBackgroundPicker = true
        } label: {
            HStack(spacing: 11) {
                backgroundPreview
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cambiar fondo de la app")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(selectedBackgroundLabel)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Text("Ver galería")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent.opacity(0.86))
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.42))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .contentShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 21)
        if !backgroundMessage.isEmpty {
            Text(backgroundMessage)
                .font(.system(size: 10))
                .foregroundStyle(NSV3Theme.warm)
                .padding(.horizontal, 3)
        }
    }

    private var selectedBackgroundLabel: String {
        _ = backgroundCatalogRevision
        if selectedBackground == "atoms" {
            return "Red de átomos"
        }
        if selectedBackground.isEmpty {
            return "Normal"
        }
        return NSV3AppBackgrounds.entries.first(where: { $0.id == selectedBackground })?.label
            ?? "Fondo animado"
    }

    private var backgroundPreview: some View {
        Group {
            if selectedBackground == "atoms" {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.035, green: 0.08, blue: 0.20),
                            accent.opacity(0.55),
                            Color(red: 0.15, green: 0.05, blue: 0.28)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "circle.hexagongrid.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.88))
                }
            } else if selectedBackground.isEmpty {
                NSV3AmbientBackground(accent: accent, animated: false)
            } else if let info = NSV3AppBackgrounds.entries.first(where: { $0.id == selectedBackground }),
                      let url = NSV3Backgrounds.fileURL(for: info),
                      FileManager.default.fileExists(atPath: url.path) {
                NSV3GIFBackgroundView(url: url, animated: false)
            } else {
                LinearGradient(
                    colors: [accent.opacity(0.65), Color(red: 0.10, green: 0.08, blue: 0.26)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .frame(width: 58, height: 42)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.7)
        )
    }

    private func backgroundTile(
        label: String,
        imageName: String?,
        selected: Bool,
        downloading: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                if let imageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 82)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [accent.opacity(0.90), Color(red: 0.20, green: 0.16, blue: 0.46)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 82)
                }
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.72)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(maxWidth: .infinity)
                .frame(height: 82)
                .allowsHitTesting(false)
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                if downloading {
                    NSV3GlassSpinner(size: 18, lineWidth: 2.0)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                } else if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 82)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? accent : Color.white.opacity(0.14), lineWidth: selected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(!downloadingBackgroundID.isEmpty)
    }

    @MainActor
    private func applyBackground(_ info: NSV3BackgroundInfo) async {
        guard downloadingBackgroundID.isEmpty else { return }
        guard let session = auth.session else {
            backgroundMessage = "Inicia sesión para descargar fondos."
            return
        }
        downloadingBackgroundID = info.id
        backgroundMessage = ""
        defer { downloadingBackgroundID = "" }
        do {
            _ = try await NSV3Backgrounds.download(info, session: session)
            selectedBackground = info.id
        } catch {
            backgroundMessage = "No se pudo descargar el fondo: \(error.localizedDescription)"
        }
    }

    private func sectionLabel(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.52))
            Spacer()
            Text(trailing)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.40))
        }
        .padding(.horizontal, 3)
        .padding(.top, 7)
    }

    private var colorRow: some View {
        HStack(spacing: 10) {
            NSV3IconBadge(text: "CO", accent: accent)
            VStack(alignment: .leading, spacing: 1) {
                Text("Color de interfaz")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text("5 paletas o tu propio color")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.52))
            }
            Spacer(minLength: 4)
            HStack(spacing: 3) {
                ForEach(NSV3Theme.accents.indices, id: \.self) { index in
                    Button {
                        accentIndex = index
                        customAccentHex = ""
                    } label: {
                        Circle()
                            .fill(NSV3Theme.accents[index])
                            .frame(width: 18, height: 18)
                            .overlay(
                                Circle().strokeBorder(
                                    Color.white,
                                    lineWidth: customAccentHex.isEmpty && accentIndex == index ? 2 : 0
                                )
                            )
                            .padding(2)
                            .contentShape(Circle())
                    }
                    .buttonStyle(NSV3PressStyle())
                    .accessibilityLabel(NSV3Theme.accentNames[index])
                }
                Button {
                    showColorPicker = true
                } label: {
                    Circle()
                        .fill(
                            AngularGradient(
                                colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .red],
                                center: .center
                            )
                        )
                        .frame(width: 18, height: 18)
                        .overlay(
                            Image(systemName: "plus")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.5), radius: 1)
                        )
                        .overlay(
                            Circle().strokeBorder(Color.white, lineWidth: customAccentHex.isEmpty ? 0 : 2)
                        )
                        .padding(2)
                        .contentShape(Circle())
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel("Color personalizado")
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(minHeight: 55)
        .nsv3Glass(radius: 21)
    }

    private var animationsRow: some View {
        Button {
            animations.toggle()
        } label: {
            HStack(spacing: 10) {
                NSV3IconBadge(text: "AN", accent: accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Animaciones")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Fondos, luces y transiciones")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.52))
                }
                Spacer(minLength: 4)
                NSV3Switch(isOn: animations, tint: accent)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(NSV3PressStyle())
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(minHeight: 55)
        .nsv3Glass(radius: 21)
    }

    private var glassRow: some View {
        HStack(spacing: 10) {
            NSV3IconBadge(text: "LG", accent: accent)
            VStack(alignment: .leading, spacing: 1) {
                Text("Efecto Liquid Glass")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Intensidad del vidrio")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.52))
            }
            Spacer(minLength: 4)
            Slider(value: $glassLevel, in: 0...1)
                .tint(accent)
                .frame(width: 88)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(minHeight: 55)
        .nsv3Glass(radius: 21)
    }

}

struct NSV3MusicTrack: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let fileId: String
    let sha256: String
    let bytes: Int
}

enum NSV3MusicCache {
    static var directoryURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("NSV3Music", isDirectory: true)
    }

    static func fileURL(for track: NSV3MusicTrack) -> URL? {
        directoryURL?.appendingPathComponent("\(track.id).mp3")
    }

    static func cachedData(for track: NSV3MusicTrack) -> Data? {
        guard let url = fileURL(for: track), let data = try? Data(contentsOf: url),
              NSV3Patches.sha256Hex(data) == track.sha256 else { return nil }
        return data
    }
}

@MainActor
final class NSV3MusicPlayer: NSObject, ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var isAvailable = false
    @Published private(set) var duration: Double = 0
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var errorMessage: String?
    @Published private(set) var tracks: [NSV3MusicTrack] = []
    @Published private(set) var currentTrackID = ""
    @Published private(set) var isLoadingTrack = false
    @Published private(set) var loadingTrackID = ""

    private var player: AVAudioPlayer?
    private var timer: Timer?

    var currentTrack: NSV3MusicTrack? {
        tracks.first(where: { $0.id == currentTrackID })
    }

    var currentIndex: Int? {
        tracks.firstIndex(where: { $0.id == currentTrackID })
    }

    override init() {
        super.init()
    }

    func loadCloud(session: NSV3Session?) async {
        guard let session else { return }
        do {
            let raw = try await NSV3MusicFeed.fetchManifest(session: session)
            guard let data = raw.data(using: .utf8),
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let rawTracks = json["tracks"] as? [[String: Any]] else {
                throw NSError(domain: "NSV3Music", code: 1, userInfo: [NSLocalizedDescriptionKey: "El manifiesto de música no es válido."])
            }
            let parsed: [NSV3MusicTrack] = rawTracks.compactMap { item in
                guard let id = item["id"] as? String,
                      let fileId = item["fileId"] as? String,
                      let sha256 = item["sha256"] as? String else { return nil }
                let bytes = (item["bytes"] as? NSNumber)?.intValue ?? 0
                return NSV3MusicTrack(
                    id: id,
                    title: item["title"] as? String ?? id,
                    subtitle: item["subtitle"] as? String ?? "",
                    fileId: fileId,
                    sha256: sha256,
                    bytes: bytes
                )
            }
            guard !parsed.isEmpty else {
                throw NSError(domain: "NSV3Music", code: 2, userInfo: [NSLocalizedDescriptionKey: "No hay pistas disponibles."])
            }
            tracks = parsed
            let remoteDefault = json["defaultTrackId"] as? String
            let chosen = parsed.first(where: { $0.id == remoteDefault })
                ?? parsed[0]
            await load(track: chosen, session: session, autoPlay: false)
            startIfAutoplay()
            Task { await self.preloadRemainingTracks(session: session) }
        } catch {
            errorMessage = "No se pudo cargar la música desde Zyron: \(error.localizedDescription)"
        }
    }

    func selectTrack(id: String, session: NSV3Session?, autoPlay: Bool = true) async {
        guard let track = tracks.first(where: { $0.id == id }) else { return }
        await load(track: track, session: session, autoPlay: autoPlay)
    }

    func skip(by offset: Int, session: NSV3Session?) async {
        guard tracks.count > 1, !isLoadingTrack else { return }
        let base = currentIndex ?? 0
        let next = (base + offset + tracks.count) % tracks.count
        await load(track: tracks[next], session: session, autoPlay: true)
    }

    private func load(track: NSV3MusicTrack, session: NSV3Session?, autoPlay: Bool) async {
        isLoadingTrack = true
        loadingTrackID = track.id
        defer {
            isLoadingTrack = false
            loadingTrackID = ""
        }
        do {
            var data = NSV3MusicCache.cachedData(for: track)
            if data == nil {
                guard let session else { return }
                let fetched = try await NSV3MusicFeed.fetchTrack(fileId: track.fileId, session: session)
                guard NSV3Patches.sha256Hex(fetched) == track.sha256 else {
                    throw NSError(domain: "NSV3Music", code: 3, userInfo: [NSLocalizedDescriptionKey: "La pista descargada no coincide."])
                }
                guard let url = NSV3MusicCache.fileURL(for: track) else { return }
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try fetched.write(to: url, options: .atomic)
                data = fetched
            }
            guard let audioData = data else { return }
            let audio = try AVAudioPlayer(data: audioData)
            audio.numberOfLoops = -1
            audio.volume = 0.72
            audio.prepareToPlay()
            player?.stop()
            stopTimer()
            player = audio
            currentTrackID = track.id
            duration = audio.duration
            elapsed = 0
            isAvailable = true
            isPlaying = false
            errorMessage = nil
            UserDefaults.standard.set(track.id, forKey: "nsv3.music.trackID")
            if autoPlay { play() }
        } catch {
            errorMessage = "No se pudo cargar la música: \(error.localizedDescription)"
        }
    }

    private func preloadRemainingTracks(session: NSV3Session) async {
        for track in tracks where NSV3MusicCache.cachedData(for: track) == nil {
            do {
                let fetched = try await NSV3MusicFeed.fetchTrack(fileId: track.fileId, session: session)
                guard NSV3Patches.sha256Hex(fetched) == track.sha256,
                      let url = NSV3MusicCache.fileURL(for: track) else { continue }
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try fetched.write(to: url, options: .atomic)
            } catch {
                // The selected track is already playable; retry the rest on
                // the next launch or when the user selects that track.
            }
        }
    }

    func togglePlayback() {
        if isPlaying { pause() } else { play() }
    }

    func startIfAutoplay() {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "nsv3.music.autoplay") == nil
            ? true
            : defaults.bool(forKey: "nsv3.music.autoplay")
        if enabled, isAvailable, !isPlaying { play() }
    }

    func play() {
        guard let player, isAvailable else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            if player.currentTime >= max(0, duration - 0.1) { player.currentTime = 0 }
            player.play()
            isPlaying = true
            startTimer()
        } catch {
            isPlaying = false
            errorMessage = "No se pudo reproducir la música: \(error.localizedDescription)"
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
        stopTimer()
        elapsed = player?.currentTime ?? 0
    }

    func restart() {
        player?.currentTime = 0
        elapsed = 0
        if isPlaying { player?.play() }
    }

    func seek(to time: TimeInterval) {
        guard let player else { return }
        let clamped = min(max(0, time), duration)
        player.currentTime = clamped
        elapsed = clamped
    }

    private func startTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 0.25, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    @objc private func tick() {
        guard let player else { return }
        elapsed = player.currentTime
        if !player.isPlaying, isPlaying {
            isPlaying = false
            stopTimer()
        }
    }
}

struct NSV3MusicView: View {
    @EnvironmentObject private var music: NSV3MusicPlayer
    @EnvironmentObject private var auth: NSV3AuthSession
    @EnvironmentObject private var notifications: NSV3NotificationPresenter
    @AppStorage("nsv3.music.autoplay") private var autoplay = true
    @State private var coverPhotoItem: PhotosPickerItem?
    @State private var showTrackList = false
    let accent: Color
    var onOpenMenu: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let onOpenMenu {
                    NSV3CommunityMenuRow(onOpenMenu: onOpenMenu)
                }
                NSV3Header(
                    eyebrow: "NS SOFTWARE",
                    title: "Música",
                    subtitle: "Catálogo de Zyron"
                )
                playerCard
                if !music.tracks.isEmpty { trackList }
                HStack(spacing: 10) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(accent)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Iniciar música con la app")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Si lo apagas, la música no empezará automáticamente.")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.52))
                    }
                    Spacer(minLength: 4)
                    Toggle("", isOn: $autoplay)
                        .labelsHidden()
                        .tint(accent)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 11)
                .nsv3Glass(radius: 21)
                PhotosPicker(selection: $coverPhotoItem, matching: .images) {
                    HStack(spacing: 10) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Portada de Música")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Elegir imagen o GIF desde la galería")
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.52))
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.42))
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 11)
                    .contentShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .nsv3Glass(radius: 21)
                noteCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .onChange(of: coverPhotoItem) { item in
            guard let item else { return }
            Task { @MainActor in
                guard let data = try? await item.loadTransferable(type: Data.self),
                      UIImage(data: data) != nil else {
                    notifications.show(
                        title: "No se pudo usar la imagen",
                        message: "Elige una foto o un GIF válido.",
                        style: .info
                    )
                    return
                }
                do {
                    try NSV3MediaStore.save(data, for: "musicCover")
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    notifications.show(
                        title: "Portada actualizada",
                        message: "La nueva portada ya está aplicada en Música.",
                        style: .success
                    )
                } catch {
                    notifications.show(
                        title: "No se pudo guardar la portada",
                        message: error.localizedDescription,
                        style: .info
                    )
                }
            }
        }
    }

    private var playerCard: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.78), accent.opacity(0.18), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 210)
                Group {
                    if NSV3MediaStore.data(for: "musicCover") != nil {
                        NSV3StoredMediaView(key: "musicCover", fallbackName: "NSV3Hero", fit: true)
                    } else {
                        Image("NSV3Hero")
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                    }
                }
                    .frame(width: 150, height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.32), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.28), radius: 24, x: 0, y: 12)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
            )
            VStack(spacing: 4) {
                Text("MÚSICA CLOUD · ZYRON")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.55))
                Text(music.currentTrack?.title ?? "Cargando catálogo...")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(music.currentTrack?.subtitle ?? "Descargando desde Zyron...")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.58))
            }
            HStack(spacing: 7) {
                Circle()
                    .fill(music.isPlaying ? NSV3Theme.mint : Color.white.opacity(0.35))
                    .frame(width: 7, height: 7)
                Text(music.isLoadingTrack ? "Cargando pista..." : (music.isPlaying ? "Reproduciendo en bucle" : (music.isAvailable ? "En pausa" : "Pista no disponible")))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.76))
                Spacer()
            }
            Slider(
                value: Binding(
                    get: { music.elapsed },
                    set: { music.seek(to: $0) }
                ),
                in: 0...max(music.duration, 1)
            )
            .tint(accent)
            .disabled(!music.isAvailable)
            HStack {
                Text(clock(music.elapsed))
                Spacer()
                Text(clock(music.duration))
            }
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(.white.opacity(0.56))
            transportControls
            if let error = music.errorMessage {
                Text(error)
                    .font(.system(size: 10))
                    .foregroundStyle(NSV3Theme.warm)
            }
        }
        .padding(18)
        .nsv3Glass(radius: 28)
    }

    private var transportControls: some View {
        HStack(spacing: 10) {
            Button {
                NSV3Haptics.light()
                Task { await music.skip(by: -1, session: auth.session) }
            } label: {
                Image(systemName: "backward.end.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.90))
                    .frame(width: 47, height: 47)
                    .contentShape(Circle())
            }
            .buttonStyle(NSV3PressStyle())
            .nsv3Glass(radius: 23)
            .disabled(music.tracks.count < 2 || music.isLoadingTrack)
            .opacity(music.tracks.count < 2 ? 0.42 : 1)
            .accessibilityLabel("Pista anterior")

            Button {
                NSV3Haptics.light()
                music.togglePlayback()
            } label: {
                HStack(spacing: 8) {
                    if music.isLoadingTrack {
                        NSV3GlassSpinner(size: 16, lineWidth: 2.0, tint: .white)
                    } else {
                        Image(systemName: music.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 15, weight: .bold))
                    }
                    Text(music.isLoadingTrack ? "Cargando..." : (music.isPlaying ? "Pausar" : "Reproducir"))
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 47)
                .background(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent, accent.opacity(0.64)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                )
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(!music.isAvailable || music.isLoadingTrack)
            .accessibilityLabel(music.isPlaying ? "Pausar música" : "Reproducir música")

            Button {
                NSV3Haptics.light()
                Task { await music.skip(by: 1, session: auth.session) }
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.90))
                    .frame(width: 47, height: 47)
                    .contentShape(Circle())
            }
            .buttonStyle(NSV3PressStyle())
            .nsv3Glass(radius: 23)
            .disabled(music.tracks.count < 2 || music.isLoadingTrack)
            .opacity(music.tracks.count < 2 ? 0.42 : 1)
            .accessibilityLabel("Pista siguiente")
        }
    }

    private var trackList: some View {
        let position = (music.currentIndex ?? 0) + 1
        return VStack(spacing: 0) {
            Button {
                NSV3Haptics.light()
                withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                    showTrackList.toggle()
                }
            } label: {
                HStack(spacing: 11) {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(accent)
                        .frame(width: 32, height: 32)
                        .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lista de pistas")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(showTrackList ? "Toca una pista para reproducirla" : "Toca para ver todas las disponibles")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.52))
                    }
                    Spacer(minLength: 4)
                    Text("\(position)/\(music.tracks.count)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.82))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.08), in: Capsule())
                    Image(systemName: showTrackList ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.52))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .buttonStyle(NSV3PressStyle())
            .accessibilityLabel("Lista de pistas, \(music.tracks.count) disponibles")
            .accessibilityHint(showTrackList ? "Toca para cerrar la lista" : "Toca para desplegar todas las pistas")

            if showTrackList {
                VStack(spacing: 7) {
                    ForEach(music.tracks) { track in
                        trackRow(track)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 10)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .nsv3Glass(radius: 22)
    }

    private func trackRow(_ track: NSV3MusicTrack) -> some View {
        let isCurrent = track.id == music.currentTrackID
        let isThisLoading = music.isLoadingTrack && music.loadingTrackID == track.id
        return Button {
            NSV3Haptics.light()
            withAnimation(.easeInOut(duration: 0.2)) { showTrackList = false }
            if isCurrent {
                music.togglePlayback()
            } else {
                Task { await music.selectTrack(id: track.id, session: auth.session, autoPlay: true) }
            }
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isCurrent ? accent.opacity(0.88) : Color.white.opacity(0.07))
                    if isThisLoading {
                        NSV3GlassSpinner(size: 16, lineWidth: 2.0, tint: .white)
                    } else {
                        Image(systemName: isCurrent && music.isPlaying ? "speaker.wave.2.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("\(track.subtitle.isEmpty ? "Pista de Zyron" : track.subtitle) · \(fileSize(track.bytes))")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if isThisLoading {
                    Text("Cargando")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(accent)
                } else if isCurrent {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(accent)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(isCurrent ? accent.opacity(0.16) : Color.white.opacity(0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(Color.white.opacity(isCurrent ? 0.24 : 0.08), lineWidth: 0.7)
            )
            .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(music.isLoadingTrack)
        .accessibilityLabel("\(track.title), \(track.subtitle)")
    }

    private func fileSize(_ bytes: Int) -> String {
        if bytes >= 1_000_000 { return String(format: "%.1f MB", Double(bytes) / 1_000_000) }
        if bytes >= 1_000 { return String(format: "%.0f KB", Double(bytes) / 1_000) }
        return bytes > 0 ? "\(bytes) B" : "Tamaño desconocido"
    }

    private var noteCard: some View {
        HStack(spacing: 10) {
            NSV3IconBadge(text: "MP", accent: accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("REPRODUCTOR NS V3")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.50))
                Text("La música sigue sonando mientras cambias de pestaña.")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.88))
                Text("Se descarga de Zyron al iniciar · elige la pista desde aquí")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.50))
            }
            Spacer(minLength: 4)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .nsv3Glass(radius: 21)
    }

    private func clock(_ value: Double) -> String {
        let total = max(0, Int(value.rounded(.down)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

enum NSV3Release {
    static let version = "3.57"
    static let build = 57
    static let discordURL = URL(string: "https://discord.gg/nssoftware")!
    static let updateNotes: [String] = [
        "Los roles ahora son Miembro, Admin y Dev. Dev es exclusivo del propietario; Admin puede publicar en Anuncios y marcar ideas como En proceso.",
        "Las ideas incorporan me gusta con contador y un estado En proceso visible para todos.",
        "Ayuda se convierte en un tablero: publica tu necesidad, responde con cita y distingue las publicaciones con un emoji de ayuda.",
        "El chat permite adjuntar hasta 4 fotos o archivos de hasta 20 MB. Las fotos muestran miniatura y los archivos se abren o comparten con un toque.",
        "Se agregaron seis colores de burbuja y tres tipos de acabado: cristal, sólida y neón.",
        "La insignia de verificado del propietario ahora se muestra a los demás en el chat y en su perfil.",
        "La foto y el banner de la cuenta conectada se actualizan automáticamente al abrir la app; las imágenes elegidas a mano se conservan."
    ]
    static let newFeatures: [String] = [
        "Agregada la función para dar me gusta a las ideas y ver cuántos apoyos tiene cada una.",
        "Agregada la función para que Admin y Dev marquen ideas como En proceso.",
        "Agregado el tablero de Ayuda para publicar necesidades y responder con cita.",
        "Agregada la función para adjuntar fotos y archivos en el chat.",
        "Agregados seis colores nuevos y tres tipos de burbuja: cristal, sólida y neón.",
        "Agregada la insignia de verificado visible para los demás.",
        "Agregada la actualización automática de la foto y el banner de la cuenta conectada."
    ]
}

struct NSV3UpdateNotice: Equatable {
    let version: String
    let build: Int
    let title: String
    let message: String
    let changelog: String
    let url: URL
}

@MainActor
final class NSV3UpdateCenter: ObservableObject {
    @Published private(set) var notice: NSV3UpdateNotice?
    @Published private(set) var isChecking = false
    @Published private(set) var lastCheckedAt: Date?
    @Published private(set) var lastError: String?

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? NSNumber { return number.intValue }
        if let text = value as? String { return Int(text) }
        return nil
    }

    func check(session: NSV3Session?) async {
        guard let session, !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        do {
            let raw = try await NSV3UpdateFeed.fetchNotice(session: session)
            guard let data = raw.data(using: .utf8),
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw NSError(domain: "NSV3Update", code: 1, userInfo: [NSLocalizedDescriptionKey: "El aviso de Zyron no es válido."])
            }
            let enabled: Bool
            if let value = json["enabled"] as? Bool { enabled = value }
            else { enabled = (json["enabled"] as? NSNumber)?.boolValue ?? false }
            lastCheckedAt = Date()
            lastError = nil
            guard enabled else { notice = nil; return }
            let latestBuild = Self.intValue(json["latest_build"])
                ?? Self.intValue(json["latestBuild"])
                ?? Self.intValue(json["min_build"])
                ?? Self.intValue(json["minimum_build"])
                ?? 0
            guard latestBuild > NSV3Release.build else { notice = nil; return }

            let latestVersion = json["latest_version"] as? String
                ?? json["version"] as? String
                ?? "3.\(latestBuild)"
            let changelog: String
            if let value = json["changelog"] as? String { changelog = value }
            else if let values = json["changelog"] as? [String] { changelog = values.joined(separator: "\n") }
            else { changelog = json["changes"] as? String ?? "" }
            let url = (json["url"] as? String).flatMap(URL.init(string:)) ?? NSV3Release.discordURL
            notice = NSV3UpdateNotice(
                version: latestVersion,
                build: latestBuild,
                title: json["title"] as? String ?? "Nueva versión disponible",
                message: json["message"] as? String ?? "NS V3 \(latestVersion) ya está disponible.",
                changelog: changelog,
                url: url
            )
        } catch {
            lastCheckedAt = Date()
            lastError = error.localizedDescription
        }
    }
}

enum NSV3AppNotificationStyle: Equatable {
    case success
    case info
    case update
}

struct NSV3AppNotification: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let style: NSV3AppNotificationStyle
    let url: URL?

    static func == (lhs: NSV3AppNotification, rhs: NSV3AppNotification) -> Bool { lhs.id == rhs.id }
}

@MainActor
final class NSV3NotificationPresenter: ObservableObject {
    @Published var current: NSV3AppNotification?
    private var dismissTask: Task<Void, Never>?

    func show(title: String, message: String, style: NSV3AppNotificationStyle, url: URL? = nil, duration: Double = 4.2) {
        let item = NSV3AppNotification(title: title, message: message, style: style, url: url)
        dismissTask?.cancel()
        switch style {
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .info, .update: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
        withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) { current = item }
        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard self?.current?.id == item.id else { return }
                withAnimation(.easeInOut(duration: 0.2)) { self?.current = nil }
            }
        }
    }

    func dismiss() {
        dismissTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) { current = nil }
    }
}

struct NSV3NotificationBanner: View {
    let item: NSV3AppNotification
    let accent: Color

    private var statusTint: Color {
        switch item.style {
        case .success: return NSV3Theme.activeGreen
        case .info: return accent
        case .update: return NSV3Theme.warm
        }
    }

    private var iconName: String {
        switch item.style {
        case .success: return "checkmark.circle.fill"
        case .info: return "info.circle.fill"
        case .update: return "arrow.down.circle.fill"
        }
    }

    var body: some View {
        Button {
            if let url = item.url { UIApplication.shared.open(url) }
        } label: {
            HStack(spacing: 10) {
                Image("NSV3Hero")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.7)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text("NS V3")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.56))
                        Image(systemName: iconName)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(statusTint)
                        Spacer(minLength: 4)
                        Text("ahora")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.42))
                    }
                    Text(item.title)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(item.message)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.76))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                if item.url != nil {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 25, style: .continuous)
                    .fill(Color(red: 0.035, green: 0.035, blue: 0.085).opacity(0.22))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 25, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.76), statusTint.opacity(0.48), Color.white.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.0
                    )
            )
            .overlay(alignment: .top) {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.clear, Color.white.opacity(0.55), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
                    .padding(.horizontal, 30)
                    .padding(.top, 0.5)
            }
            .shadow(color: .black.opacity(0.30), radius: 20, x: 0, y: 11)
            .shadow(color: statusTint.opacity(0.28), radius: 18, x: 0, y: 0)
            .contentShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .accessibilityLabel("\(item.title). \(item.message)")
    }
}

struct NSV3HomeStory: Identifiable {
    let id: String
    let icon: String
    let title: String
    let subtitle: String
    let detailTitle: String
    let paragraphs: [String]
    let bullets: [String]
    let actionTitle: String?
    let actionURL: URL?
    let highlight: Bool
}

struct NSV3HomeView: View {
    @EnvironmentObject private var updateCenter: NSV3UpdateCenter
    let accent: Color
    let selectedGame: Int?
    let onOpenGamePicker: () -> Void
    let showsMiniPlayer: Bool
    @State private var selectedStory: NSV3HomeStory?
    @AppStorage("nsv3.profileName") private var profileName = ""
    @AppStorage("nsv3.discord.id") private var discordID = ""
    @AppStorage("nsv3.discord.verified") private var discordVerified = false

    private var displayName: String {
        let trimmed = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "YourName" : trimmed
    }

    private var stories: [NSV3HomeStory] {
        if let notice = updateCenter.notice {
            var items: [NSV3HomeStory] = [
                NSV3HomeStory(
                    id: "updates",
                    icon: "arrow.down.circle.fill",
                    title: "Mural de actualizaciones",
                    subtitle: "Nueva versión \(notice.version) disponible",
                    detailTitle: (notice.title.isEmpty ? "Nueva versión disponible" : notice.title) + " · \(notice.version)",
                    paragraphs: [notice.message],
                    bullets: notice.changelog.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                    actionTitle: "Descargar actualización",
                    actionURL: notice.url,
                    highlight: true
                ),
                recordatorioStory
            ]
            if !NSV3Release.newFeatures.isEmpty { items.append(nuevasFuncionesStory) }
            return items
        }
        var items: [NSV3HomeStory] = [
            NSV3HomeStory(
                id: "updates",
                icon: "arrow.down.circle.fill",
                title: "Mural de actualizaciones",
                subtitle: "NS V3 \(NSV3Release.version) · al día",
                detailTitle: "Mural de actualizaciones · v\(NSV3Release.version)",
                paragraphs: [],
                bullets: NSV3Release.updateNotes,
                actionTitle: nil,
                actionURL: nil,
                highlight: false
            ),
            recordatorioStory
        ]
        if !NSV3Release.newFeatures.isEmpty { items.append(nuevasFuncionesStory) }
        return items
    }

    private var recordatorioStory: NSV3HomeStory {
        NSV3HomeStory(
            id: "reminder",
            icon: "exclamationmark.triangle.fill",
            title: "Recordatorio importante",
            subtitle: "Paso a paso para activar y quitar un parche",
            detailTitle: "Cómo activar y quitar un parche",
            paragraphs: [
                "1. Abre tu versión del juego.",
                "2. Deja que el juego cargue hasta el 40 %.",
                "3. Vuelve a NS V3 y aplica el parche.",
                "4. Regresa al juego.",
                "5. Cuando aparezca el login, vuelve a NS V3.",
                "6. Apaga el parche.",
                "Para ver la vista previa de una tarjeta Holo, pulsa el centro de la tarjeta (la zona del nombre). El interruptor de la derecha es el único que activa o desactiva el parche."
            ],
            bullets: [],
            actionTitle: nil,
            actionURL: nil,
            highlight: false
        )
    }

    private var nuevasFuncionesStory: NSV3HomeStory {
        NSV3HomeStory(
            id: "new",
            icon: "sparkles",
            title: "Nuevas funciones",
            subtitle: "Lo agregado en esta versión",
            detailTitle: "Nuevas funciones · v\(NSV3Release.version)",
            paragraphs: [],
            bullets: NSV3Release.newFeatures,
            actionTitle: nil,
            actionURL: nil,
            highlight: false
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                NSV3Header(
                    eyebrow: "NS SOFTWARE",
                    title: "Inicio",
                    subtitle: "Novedades y estado de NS V3"
                )
                NSV3TopBanner(accent: accent)
                    .padding(.horizontal, -4)
                welcomeProfileCard
                sectionLabel("JUEGO", trailing: selectedGame == nil ? "NECESARIO PARA FUNCIONES" : "ACTIVO")
                gameSelectorCard
                sectionLabel("NOVEDADES E IMPORTANTE", trailing: "NS V3")
                newsPanel
                if let error = updateCenter.lastError {
                    Text("No se pudo comprobar si hay actualizaciones: \(error)")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.horizontal, 3)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, showsMiniPlayer ? 186 : 120)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $selectedStory) { story in
            NSV3HomeStorySheet(story: story, accent: accent)
        }
    }

    private var welcomeProfileCard: some View {
        HStack(spacing: 13) {
            NSV3ProfileAvatar(size: 68)
                .overlay(
                    Circle().strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.82), accent.opacity(0.62)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.4
                    )
                )
                .shadow(color: accent.opacity(0.42), radius: 14)
            VStack(alignment: .leading, spacing: 2) {
                Text("BIENVENIDO DE VUELTA")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.45)
                    .foregroundStyle(.white.opacity(0.55))
                HStack(spacing: 5) {
                    Text(displayName)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                    if discordVerified {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color(red: 0.28, green: 0.72, blue: 1.0))
                    }
                }
                HStack(spacing: 5) {
                    Text("Versión \(NSV3Release.version)")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                    Text("·")
                        .foregroundStyle(.white.opacity(0.30))
                    Text("NS SOFTWARE")
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(1.05)
                        .foregroundStyle(.white.opacity(0.52))
                }
            }
            Spacer(minLength: 4)
            if updateCenter.notice != nil {
                Text("NUEVA")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(NSV3Theme.warm)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(NSV3Theme.warm.opacity(0.14)))
                    .overlay(Capsule().strokeBorder(NSV3Theme.warm.opacity(0.35), lineWidth: 0.7))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 92)
        .nsv3Glass(radius: 25)
    }

    private func sectionLabel(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.52))
            Spacer()
            Text(trailing)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.40))
        }
        .padding(.horizontal, 3)
        .padding(.top, 4)
    }

    private var gameSelectorCard: some View {
        Button(action: onOpenGamePicker) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(accent.opacity(0.20))
                    Image(systemName: selectedGame == nil ? "gamecontroller.fill" : (selectedGame == 0 ? "flame.fill" : "bolt.fill"))
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(accent)
                }
                .frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 1) {
                    Text(selectedGame == nil ? "Elige tu juego" : (selectedGame == 0 ? "FF Normal" : "FF MAX"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text(selectedGame == nil ? "Toca para escoger FF Normal o FF MAX" : "Juego seleccionado · toca para cambiar")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accent.opacity(0.80))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 74)
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 24)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(selectedGame == nil ? accent.opacity(0.42) : Color.clear, lineWidth: 1)
        )
    }

    private var newsPanel: some View {
        VStack(spacing: 0) {
            ForEach(Array(stories.enumerated()), id: \.element.id) { index, story in
                storyRow(story)
                if index < stories.count - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 0.7)
                        .padding(.leading, 60)
                }
            }
        }
        .nsv3Glass(radius: 24)
    }

    private func storyRow(_ story: NSV3HomeStory) -> some View {
        Button {
            selectedStory = story
        } label: {
            HStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill((story.highlight ? NSV3Theme.warm : accent).opacity(0.16))
                    Image(systemName: story.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(story.highlight ? NSV3Theme.warm : accent)
                }
                .frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(story.title)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                    Text(story.subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.54))
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.40))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 58)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(story.highlight ? NSV3Theme.warm.opacity(0.055) : Color.clear)
        )
    }
}

struct NSV3HomeStorySheet: View {
    let story: NSV3HomeStory
    let accent: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image(systemName: story.icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(accent)
                            .frame(width: 40, height: 40)
                            .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Text("NOVEDAD")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(2)
                            .foregroundStyle(.white.opacity(0.52))
                    }
                    Text(story.detailTitle)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(story.subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.58))
                    Rectangle()
                        .fill(Color.white.opacity(0.12))
                        .frame(height: 1)
                    ForEach(Array(story.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        Text(paragraph)
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.86))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !story.bullets.isEmpty {
                        VStack(alignment: .leading, spacing: 9) {
                            ForEach(Array(story.bullets.enumerated()), id: \.offset) { _, bullet in
                                HStack(alignment: .top, spacing: 8) {
                                    Circle()
                                        .fill(accent)
                                        .frame(width: 5, height: 5)
                                        .padding(.top, 6)
                                    Text(bullet)
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(.white.opacity(0.82))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                    if let url = story.actionURL {
                        Link(destination: url) {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.up.right.square.fill")
                                Text(story.actionTitle ?? "Abrir")
                                    .font(.system(size: 14, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                LinearGradient(
                                    colors: [accent, accent.opacity(0.62)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                            )
                        }
                        .buttonStyle(NSV3PressStyle())
                        .padding(.top, 6)
                    }
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(Color(red: 0.035, green: 0.035, blue: 0.07))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                        .foregroundStyle(accent)
                }
            }
            .navigationTitle("Novedad")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }
}

struct NSV3GameSelectionView: View {
    let accent: Color
    let selectedGame: Int?
    let onSelect: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var glow = false

    var body: some View {
        ZStack {
            NSV3AmbientBackground(accent: accent, animated: true)
                .ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("NS SOFTWARE")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.7)
                                .foregroundStyle(.white.opacity(0.52))
                            Text("Elige tu juego")
                                .font(.system(size: 37, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Selecciona qué Free Fire vas a usar para desbloquear Funciones.")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.58))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 4)
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white.opacity(0.76))
                                .frame(width: 38, height: 38)
                                .background(.white.opacity(0.10), in: Circle())
                                .overlay(Circle().strokeBorder(.white.opacity(0.16), lineWidth: 0.7))
                        }
                        .buttonStyle(NSV3PressStyle())
                        .accessibilityLabel("Cerrar")
                    }
                    .padding(.top, 8)

                    gameCard(
                        title: "FF Normal", subtitle: "Free Fire", detail: "La versión normal del juego",
                        index: 0, asset: "NSV3FFNormal",
                        gameColor: Color(red: 1.0, green: 0.35, blue: 0.28)
                    )
                    gameCard(
                        title: "FF MAX", subtitle: "Free Fire MAX", detail: "La versión MAX del juego",
                        index: 1, asset: "NSV3FFMax",
                        gameColor: Color(red: 0.25, green: 0.67, blue: 1.0)
                    )

                    HStack(spacing: 7) {
                        Image(systemName: "lock.open.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accent)
                        Text("Sin elegir un juego, Funciones queda bloqueado. Puedes cambiarlo cuando quieras desde Inicio.")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.48))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 3)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }

    private func gameCard(
        title: String, subtitle: String, detail: String, index: Int, asset: String, gameColor: Color
    ) -> some View {
        let isSelected = selectedGame == index
        return Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            onSelect(index)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Image(asset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 23, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.34), lineWidth: 1)
                        )
                        .shadow(color: gameColor.opacity(0.58), radius: 15, y: 5)
                    Spacer()
                    HStack(spacing: 5) {
                        if isSelected { Image(systemName: "checkmark.circle.fill") }
                        Text(isSelected ? "ELEGIDO" : "ELEGIR")
                    }
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(isSelected ? gameColor : .white.opacity(0.52))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(isSelected ? gameColor.opacity(0.18) : Color.white.opacity(0.06)))
                    .overlay(Capsule().strokeBorder(isSelected ? gameColor.opacity(0.45) : Color.white.opacity(0.10), lineWidth: 0.7))
                }
                Spacer(minLength: 22)
                Text(subtitle.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.7)
                    .foregroundStyle(gameColor.opacity(0.95))
                Text(title)
                    .font(.system(size: 33, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.52))
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 219, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 29, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [gameColor.opacity(0.26), gameColor.opacity(0.065), Color.white.opacity(0.025)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 29, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 29, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: isSelected ? [gameColor.opacity(0.98), gameColor.opacity(0.45)] : [Color.white.opacity(0.38), Color.white.opacity(0.09)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isSelected ? 1.4 : 0.8
                    )
            )
            .shadow(color: isSelected ? gameColor.opacity(0.34) : Color.black.opacity(0.2), radius: 20, y: 9)
            .shadow(color: gameColor.opacity(glow ? 0.34 : 0.12), radius: glow ? 28 : 14)
            .scaleEffect(isSelected ? 1.012 : 1)
            .animation(.easeInOut(duration: 0.25), value: isSelected)
            .contentShape(RoundedRectangle(cornerRadius: 29, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .accessibilityLabel("\(title). \(detail)")
    }
}

struct NSV3GameRequiredView: View {
    let accent: Color
    let onChoose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                NSV3Header(
                    eyebrow: "NS SOFTWARE",
                    title: "Funciones",
                    subtitle: "Primero elige tu juego"
                )
                VStack(spacing: 12) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(accent)
                        .frame(width: 76, height: 76)
                        .background(accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 23, style: .continuous))
                    Text("Funciones está bloqueado")
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Ve a Inicio y elige FF Normal o FF MAX para desbloquear los parches.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.60))
                        .multilineTextAlignment(.center)
                    Button("Elige tu juego") { onChoose() }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 12)
                        .background(accent.opacity(0.74), in: Capsule())
                        .padding(.top, 5)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .padding(.horizontal, 22)
                .nsv3Glass(radius: 26)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
        }
        .scrollIndicators(.hidden)
    }
}

struct NSV3BackgroundThumbnail: View {
    let info: NSV3BackgroundInfo
    let accent: Color
    var animated: Bool = false

    var body: some View {
        Group {
            if let url = NSV3Backgrounds.fileURL(for: info),
               FileManager.default.fileExists(atPath: url.path) {
                NSV3GIFBackgroundView(url: url, animated: animated)
            } else if let image = UIImage(named: "NSV3BG_\(info.id)") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [accent.opacity(0.78), Color(red: 0.16, green: 0.12, blue: 0.40)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "sparkles")
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))
                }
            }
        }
    }
}

struct NSV3CoverBannerPickerSheet: View {
    let accent: Color
    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nsv3.cover.assetId") private var coverAssetID = ""
    @AppStorage("nsv3.bannerCatalogRevision") private var bannerCatalogRevision = 0.0
    @State private var downloading = ""
    @State private var message = ""
    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    private var banners: [NSV3BackgroundInfo] {
        _ = bannerCatalogRevision
        return NSV3Banners.entries
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Elige el banner principal que se muestra en Inicio y Funciones. Se ve completo, con la proporción original del GIF. No cambia el fondo de la app ni tu banner de perfil.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                    LazyVGrid(columns: columns, spacing: 8) {
                        coverTile(
                            label: "Banner NS",
                            imageName: "NSV3BannerDefault",
                            selected: coverAssetID.isEmpty,
                            downloading: false
                        ) {
                            withAnimation(.spring(response: 0.40, dampingFraction: 0.86)) {
                                coverAssetID = ""
                            }
                            NSV3Haptics.light()
                        }
                        ForEach(banners) { banner in
                            coverTile(
                                label: banner.label,
                                info: banner,
                                selected: coverAssetID == banner.id,
                                downloading: downloading == banner.id
                            ) {
                                guard downloading.isEmpty else { return }
                                Task { await apply(banner) }
                            }
                        }
                    }
                    if !message.isEmpty {
                        Text(message)
                            .font(.system(size: 10))
                            .foregroundStyle(NSV3Theme.warm)
                    }
                    Text("Los banners se descargan desde Zyron y quedan disponibles sin conexión.")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(18)
            }
            .scrollIndicators(.hidden)
            .background(Color(red: 0.035, green: 0.035, blue: 0.07).ignoresSafeArea())
            .navigationTitle("Banner de la app")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                        .foregroundStyle(accent)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await NSV3Banners.refreshCatalog(session: auth.session)
        }
    }

    private func coverTile(
        label: String,
        imageName: String? = nil,
        info: NSV3BackgroundInfo? = nil,
        selected: Bool,
        downloading: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                if let info {
                    NSV3BackgroundThumbnail(info: info, accent: accent, animated: selected)
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .clipped()
                } else if let imageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .clipped()
                }
                LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 96)
                    .allowsHitTesting(false)
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                if downloading {
                    NSV3GlassSpinner(size: 18, lineWidth: 2.0)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                } else if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        selected ? accent : Color.white.opacity(0.14),
                        lineWidth: selected ? 2 : 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(!self.downloading.isEmpty)
    }

    @MainActor
    private func apply(_ info: NSV3BackgroundInfo) async {
        guard let session = auth.session else {
            message = "Inicia sesión para descargar banners."
            return
        }
        downloading = info.id
        message = ""
        defer { downloading = "" }
        do {
            _ = try await NSV3Backgrounds.download(info, session: session)
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                coverAssetID = info.id
            }
            NSV3Haptics.success()
        } catch {
            message = "No se pudo descargar el banner: \(error.localizedDescription)"
        }
    }
}

struct NSV3BackgroundPickerSheet: View {
    let accent: Color
    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nsv3.background") private var selectedBackground = ""
    @AppStorage("nsv3.backgroundCatalogRevision") private var backgroundCatalogRevision = 0.0
    @State private var downloading = ""
    @State private var message = ""
    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    private var filteredBackgrounds: [NSV3BackgroundInfo] {
        _ = backgroundCatalogRevision
        return NSV3AppBackgrounds.entries
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Elige el fondo global de NS V3. Por ahora están disponibles el fondo Normal y la Red de átomos. Los fondos animados nuevos tendrán su propio catálogo, separado de los banners.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                    LazyVGrid(columns: columns, spacing: 8) {
                        tile(label: "Normal", selected: selectedBackground.isEmpty, downloading: false, isNormal: true) {
                            withAnimation(.spring(response: 0.40, dampingFraction: 0.86)) {
                                selectedBackground = ""
                            }
                        }
                        tile(label: "Red de átomos", selected: selectedBackground == "atoms", downloading: false, isAtoms: true) {
                            NSV3Haptics.light()
                            withAnimation(.spring(response: 0.40, dampingFraction: 0.86)) {
                                selectedBackground = "atoms"
                            }
                        }
                        ForEach(filteredBackgrounds) { background in
                            tile(
                                label: background.label,
                                selected: selectedBackground == background.id,
                                downloading: downloading == background.id,
                                background: background
                            ) {
                                Task { await apply(background) }
                            }
                        }
                    }
                    if !message.isEmpty {
                        Text(message)
                            .font(.system(size: 10))
                            .foregroundStyle(NSV3Theme.warm)
                    }
                    Text("El fondo elegido se aplica a toda la app, sin modificar tu banner de perfil ni la portada de Inicio. Los banners se eligen en sus propias secciones.")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(18)
            }
            .scrollIndicators(.hidden)
            .background(Color(red: 0.035, green: 0.035, blue: 0.07).ignoresSafeArea())
            .navigationTitle("Fondos de la app")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                        .foregroundStyle(accent)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await NSV3AppBackgrounds.refreshCatalog(session: auth.session)
        }
    }

    private func tile(
        label: String,
        selected: Bool,
        downloading: Bool,
        imageName: String? = nil,
        background: NSV3BackgroundInfo? = nil,
        isNormal: Bool = false,
        isAtoms: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                if isNormal {
                    NSV3AmbientBackground(accent: accent, animated: false)
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .clipped()
                } else if isAtoms {
                    ZStack {
                        LinearGradient(
                            colors: [
                                Color(red: 0.025, green: 0.045, blue: 0.11),
                                accent.opacity(0.45),
                                Color(red: 0.08, green: 0.035, blue: 0.14)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        NSV3AtomNetworkBackground(accent: accent, animated: false)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 96)
                    .clipped()
                } else if let background {
                    NSV3BackgroundThumbnail(info: background, accent: accent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .clipped()
                } else if let imageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .clipped()
                } else {
                    accent.opacity(0.3).frame(height: 96)
                }
                LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 96)
                    .allowsHitTesting(false)
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                if downloading {
                    NSV3GlassSpinner(size: 18, lineWidth: 2.0)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                } else if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(selected ? accent : Color.white.opacity(0.14), lineWidth: selected ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(!self.downloading.isEmpty)
    }

    @MainActor
    private func apply(_ info: NSV3BackgroundInfo) async {
        guard downloading.isEmpty else { return }
        guard let session = auth.session else {
            message = "Inicia sesión para descargar fondos."
            return
        }
        downloading = info.id
        message = ""
        defer { downloading = "" }
        do {
            _ = try await NSV3Backgrounds.download(info, session: session)
            NSV3Haptics.success()
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                selectedBackground = info.id
            }
        } catch {
            message = "No se pudo descargar el fondo: \(error.localizedDescription)"
        }
    }
}

private struct NSV3AvatarCropDimShape: Shape {
    var hole: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.addEllipse(in: hole)
        return path
    }
}

/// Non-destructive avatar selector: the full photo stays visible at fit size,
/// while a movable circular window marks exactly the area that will become the
/// profile picture. There is no hidden automatic zoom or fixed circular crop.
struct NSV3AvatarCropView: View {
    let image: UIImage?
    let accent: Color
    let onApply: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var cropX = 0.5
    @State private var cropY = 0.5
    @State private var dragStartX: Double?
    @State private var dragStartY: Double?

    init(image: UIImage?, accent: Color, onApply: @escaping (UIImage) -> Void) {
        self.image = image.map { NSV3ProfileStore.normalizedCropImage($0) }
        self.accent = accent
        self.onApply = onApply
    }

    private var previewHeight: CGFloat {
        min(UIScreen.main.bounds.width - 44, 360)
    }

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.035, blue: 0.07).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Foto de perfil")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Button("Listo") { applyCrop() }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(accent)
                }
                Text("La foto se muestra completa. Mueve la bolita para elegir la zona que será tu avatar; el tamaño es fijo y no se amplía la foto.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
                GeometryReader { geo in
                    if let image {
                        canvas(image: image, size: geo.size)
                    } else {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                            .overlay(
                                Image(systemName: "photo")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.white.opacity(0.4))
                            )
                    }
                }
                .frame(height: previewHeight)
                Button {
                    cropX = 0.5
                    cropY = 0.5
                } label: {
                    Text("Centrar")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.08), in: Capsule())
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .buttonStyle(NSV3PressStyle())
            }
            .padding(22)
        }
        .preferredColorScheme(.dark)
    }

    private func canvas(image: UIImage, size: CGSize) -> some View {
        let imageSize = image.size
        let scale = min(size.width / max(imageSize.width, 1), size.height / max(imageSize.height, 1))
        let fitted = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let imageRect = CGRect(
            x: (size.width - fitted.width) / 2,
            y: (size.height - fitted.height) / 2,
            width: fitted.width,
            height: fitted.height
        )
        let sideInImage = min(imageSize.width, imageSize.height)
        let radiusX = sideInImage / max(2 * imageSize.width, 1)
        let radiusY = sideInImage / max(2 * imageSize.height, 1)
        let centerX = min(max(CGFloat(cropX), radiusX), 1 - radiusX)
        let centerY = min(max(CGFloat(cropY), radiusY), 1 - radiusY)
        let circleDiameter = sideInImage * scale
        let circleCenter = CGPoint(
            x: imageRect.minX + centerX * imageRect.width,
            y: imageRect.minY + centerY * imageRect.height
        )
        let circleRect = CGRect(
            x: circleCenter.x - circleDiameter / 2,
            y: circleCenter.y - circleDiameter / 2,
            width: circleDiameter,
            height: circleDiameter
        )

        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.04))
            Image(uiImage: image)
                .resizable()
                .interpolation(.high)
                .frame(width: fitted.width, height: fitted.height)
                .position(x: imageRect.midX, y: imageRect.midY)
                .allowsHitTesting(false)
            NSV3AvatarCropDimShape(hole: circleRect)
                .fill(Color.black.opacity(0.60), style: FillStyle(eoFill: true))
                .allowsHitTesting(false)
            Circle()
                .fill(Color.white.opacity(0.001))
                .frame(width: circleDiameter, height: circleDiameter)
                .contentShape(Circle())
                .gesture(dragGesture(imageRect: imageRect, imageSize: imageSize))
                .position(x: circleCenter.x, y: circleCenter.y)
                .accessibilityLabel("Zona de la foto")
                .accessibilityHint("Arrastra el círculo para elegir la parte que será tu avatar")
            Circle()
                .stroke(Color.white.opacity(0.95), lineWidth: 2)
                .frame(width: circleDiameter, height: circleDiameter)
                .position(x: circleCenter.x, y: circleCenter.y)
                .allowsHitTesting(false)
                .shadow(color: .black.opacity(0.55), radius: 8)
        }
        .frame(width: size.width, height: size.height)
    }

    private func dragGesture(imageRect: CGRect, imageSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if dragStartX == nil {
                    let start = clampedCenter(x: cropX, y: cropY, imageSize: imageSize)
                    dragStartX = Double(start.x)
                    dragStartY = Double(start.y)
                }
                let nextX = (dragStartX ?? cropX) + Double(value.translation.width / max(imageRect.width, 1))
                let nextY = (dragStartY ?? cropY) + Double(value.translation.height / max(imageRect.height, 1))
                let center = clampedCenter(x: nextX, y: nextY, imageSize: imageSize)
                cropX = center.x
                cropY = center.y
            }
            .onEnded { _ in
                dragStartX = nil
                dragStartY = nil
            }
    }

    private func clampedCenter(x: Double, y: Double, imageSize: CGSize) -> CGPoint {
        let side = min(imageSize.width, imageSize.height)
        let radiusX = side / max(2 * imageSize.width, 1)
        let radiusY = side / max(2 * imageSize.height, 1)
        return CGPoint(
            x: min(max(CGFloat(x), radiusX), 1 - radiusX),
            y: min(max(CGFloat(y), radiusY), 1 - radiusY)
        )
    }

    private func applyCrop() {
        defer { dismiss() }
        guard let image, let cropped = makeCroppedImage(image) else { return }
        onApply(cropped)
    }

    private func makeCroppedImage(_ image: UIImage) -> UIImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let side = min(size.width, size.height)
        let center = clampedCenter(x: cropX, y: cropY, imageSize: size)
        let sourceRect = CGRect(
            x: center.x * size.width - side / 2,
            y: center.y * size.height - side / 2,
            width: side,
            height: side
        )
        let output = CGSize(width: 512, height: 512)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: output, format: format)
        return renderer.image { _ in
            let scale = output.width / side
            image.draw(in: CGRect(
                x: -sourceRect.minX * scale,
                y: -sourceRect.minY * scale,
                width: size.width * scale,
                height: size.height * scale
            ))
        }
    }
}

struct NSV3CropAdjustView: View {
    let title: String
    let image: UIImage?
    let accent: Color
    let aspectRatio: CGFloat
    @Binding var zoom: Double
    @Binding var offsetX: Double
    @Binding var offsetY: Double
    @Environment(\.dismiss) private var dismiss
    @State private var dragStartX: Double?
    @State private var dragStartY: Double?

    private var previewShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
    }

    private var previewHeight: CGFloat {
        min(UIScreen.main.bounds.width - 48, 360) / aspectRatio
    }

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.035, blue: 0.07).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(title)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Button("Listo") {
                        NSV3Haptics.success()
                        dismiss()
                    }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(accent)
                }
                Text("Arrastra la foto para elegir la zona y ajusta el zoom. Pulsa Listo para guardar el encuadre.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                GeometryReader { geo in
                    let width = min(geo.size.width, 380)
                    let height = width / aspectRatio
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                        if let image {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: width, height: height)
                        } else {
                            Image(systemName: "photo")
                                .font(.system(size: 32))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                    }
                    .frame(width: width, height: height)
                    .scaleEffect(CGFloat(zoom))
                    .offset(x: CGFloat(offsetX) * width, y: CGFloat(offsetY) * height)
                    .frame(width: width, height: height)
                    .clipShape(previewShape)
                    .clipped()
                    .overlay(previewShape.stroke(Color.white.opacity(0.42), lineWidth: 1))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if dragStartX == nil { dragStartX = offsetX; dragStartY = offsetY }
                                offsetX = min(0.9, max(-0.9, (dragStartX ?? 0) + Double(value.translation.width / width)))
                                offsetY = min(0.9, max(-0.9, (dragStartY ?? 0) + Double(value.translation.height / height)))
                            }
                            .onEnded { _ in dragStartX = nil; dragStartY = nil }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(height: previewHeight)
                HStack(spacing: 10) {
                    Image(systemName: "minus.magnifyingglass")
                        .foregroundStyle(.white.opacity(0.6))
                    Slider(value: $zoom, in: 1...3)
                        .tint(accent)
                    Image(systemName: "plus.magnifyingglass")
                        .foregroundStyle(.white.opacity(0.6))
                }
                HStack(spacing: 10) {
                    Button("Centrar") {
                        offsetX = 0
                        offsetY = 0
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.08), in: Capsule())
                    Button("Restablecer") {
                        zoom = 1
                        offsetX = 0
                        offsetY = 0
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(NSV3PressStyle())
            }
            .padding(22)
        }
        .preferredColorScheme(.dark)
    }

}
