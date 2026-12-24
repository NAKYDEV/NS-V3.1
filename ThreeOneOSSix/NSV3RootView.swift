import SwiftUI
import UIKit
import ImageIO

enum NSV3Tab: Int, CaseIterable, Identifiable {
    case functions
    case compatibility
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .functions: return "Funciones"
        case .compatibility: return "Compatibilidad"
        case .settings: return "Ajustes"
        }
    }

    var systemImage: String {
        switch self {
        case .functions: return "sparkles"
        case .compatibility: return "checkmark.shield"
        case .settings: return "gearshape"
        }
    }
}

enum NSV3Theme {
    static let accents: [Color] = [
        Color(red: 0.64, green: 0.49, blue: 1.00),
        Color(red: 0.38, green: 0.81, blue: 1.00),
        Color(red: 0.45, green: 0.91, blue: 0.77),
        Color(red: 1.00, green: 0.54, blue: 0.79)
    ]

    static let mint = Color(red: 0.63, green: 1.00, blue: 0.84)
    static let warm = Color(red: 1.00, green: 0.80, blue: 0.60)

    static func accent(_ index: Int) -> Color {
        let clamped = min(max(index, 0), accents.count - 1)
        return accents[clamped]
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
                    .fill(accent.opacity(0.44))
                    .frame(width: proxy.size.width * 1.1, height: proxy.size.width * 1.1)
                    .blur(radius: 65)
                    .offset(
                        x: drift ? proxy.size.width * 0.30 : -proxy.size.width * 0.35,
                        y: drift ? -proxy.size.height * 0.28 : -proxy.size.height * 0.40
                    )
                Circle()
                    .fill(Color(red: 0.15, green: 0.60, blue: 0.90).opacity(0.38))
                    .frame(width: proxy.size.width * 1.0, height: proxy.size.width * 1.0)
                    .blur(radius: 70)
                    .offset(
                        x: drift ? -proxy.size.width * 0.30 : proxy.size.width * 0.30,
                        y: drift ? proxy.size.height * 0.20 : -proxy.size.height * 0.20
                    )
                Circle()
                    .fill(Color(red: 1.0, green: 0.25, blue: 0.55).opacity(0.28))
                    .frame(width: proxy.size.width * 0.9, height: proxy.size.width * 0.9)
                    .blur(radius: 80)
                    .offset(
                        x: drift ? -proxy.size.width * 0.25 : proxy.size.width * 0.25,
                        y: drift ? proxy.size.height * 0.36 : proxy.size.height * 0.18
                    )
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

struct NSV3GIFBackgroundView: UIViewRepresentable {
    let url: URL

    final class Coordinator {
        var url: URL?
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
        }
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
}

struct NSV3TopBanner: View {
    let accent: Color
    @AppStorage("nsv3.background") private var selectedBackground = ""

    private var selectedURL: URL? {
        guard !selectedBackground.isEmpty,
              let info = NSV3Backgrounds.entries.first(where: { $0.id == selectedBackground }),
              let url = NSV3Backgrounds.fileURL(for: info),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = width * 0.44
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
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.24), radius: 16, x: 0, y: 8)
        }
        .aspectRatio(1.0 / 0.44, contentMode: .fit)
        .accessibilityLabel("NS V3")
    }
}

struct NSV3GlassModifier: ViewModifier {
    @AppStorage("nsv3.glass") private var glassLevel = 0.70
    let radius: CGFloat

    func body(content: Content) -> some View {
        let amount = min(max(glassLevel, 0.0), 1.0)
        return content
            .background {
                let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.08 + amount * 0.16),
                                Color.white.opacity(0.02 + amount * 0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    shape.strokeBorder(
                        Color.white.opacity(0.12 + amount * 0.20),
                        lineWidth: 1
                    )
                }
                .compositingGroup()
                .shadow(color: Color.black.opacity(0.24), radius: 16, x: 0, y: 9)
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
            .scaleEffect(configuration.isPressed ? 0.955 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

struct NSV3Switch: View {
    let isOn: Bool
    let tint: Color

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? tint.opacity(0.88) : Color.white.opacity(0.15))
                .frame(width: 36, height: 21)
            Circle()
                .fill(Color.white)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(.system(size: 10, weight: .semibold))
                .tracking(2.4)
                .foregroundStyle(.white.opacity(0.55))
            Text(title)
                .font(.system(size: titleSize, weight: .bold))
                .foregroundStyle(.white)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.60))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NSV3RootView: View {
    @EnvironmentObject private var patchStore: PatchProjectStore
    @EnvironmentObject private var auth: NSV3AuthSession
    @EnvironmentObject private var appState: AppState
    @Environment(\.appLanguage) private var language
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.animations") private var animations = true
    @State private var selectedTab: NSV3Tab = .functions
    @State private var showUnlock = false
    @State private var autoUnlockAttempted = false

    private var accent: Color { NSV3Theme.accent(accentIndex) }
    private var unlockFailed: Bool {
        if case .failed = appState.exploitStatus { return true }
        return false
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            NSV3AmbientBackground(accent: accent, animated: animations)
            VStack(spacing: 0) {
                NSV3TopBanner(accent: accent)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                if appState.needsUnlock {
                    unlockNotice
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 4)
                }
                Group {
                    switch selectedTab {
                    case .functions:
                        NSV3FunctionsView(accent: accent)
                    case .compatibility:
                        NSV3CompatibilityView(accent: accent)
                    case .settings:
                        NSV3SettingsView(accent: accent)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            NSV3TabBar(selection: $selectedTab, accent: accent)
                .padding(.horizontal, 22)
                .padding(.bottom, 4)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            appState.detectSupport()
            patchStore.reload()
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
    }

    private var unlockNotice: some View {
        Button {
            if !appState.kernelExploitRunning { showUnlock = true }
        } label: {
            HStack(spacing: 10) {
                if appState.kernelExploitRunning {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.8)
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
    @Namespace private var bubbleNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(NSV3Tab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { selection = tab }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 17, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 9, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .foregroundStyle(selection == tab ? Color.white : Color.white.opacity(0.52))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background {
                        if selection == tab {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(accent.opacity(0.25))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                                )
                                .matchedGeometryEffect(id: "nsv3.tab.bubble", in: bubbleNamespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .nsv3Glass(radius: 32)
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
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .nsv3Glass(radius: 22)
    }
}

extension NSV3PatchInfo {
    var isWithAntenna: Bool {
        title.lowercased().contains("con antena") || title == "Cuello V2"
    }
}

struct NSV3PatchCard: View {
    let title: String
    let isOn: Bool
    let isBusy: Bool
    let isDisabled: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.94))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                Spacer(minLength: 2)
                if isBusy {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.75)
                } else {
                    NSV3Switch(isOn: isOn, tint: accent)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .contentShape(Rectangle())
            .nsv3Glass(radius: 20)
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(isDisabled)
        .opacity(isDisabled && !isBusy ? 0.55 : 1)
    }
}

struct NSV3FunctionsView: View {
    @EnvironmentObject private var patchStore: PatchProjectStore
    @EnvironmentObject private var auth: NSV3AuthSession
    let accent: Color

    @State private var game = 0
    @State private var workingID: String?
    @State private var statusMessage = ""
    @State private var activeIDs: Set<UUID> = []

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                NSV3Header(
                    eyebrow: "NS SOFTWARE",
                    title: "Funciones",
                    subtitle: "Elige y activa tus parches"
                )
                NSV3SegmentedPicker(selection: $game, accent: accent)
                patchGroup(title: "SIN ANTENA", patches: patches(withAntenna: false))
                patchGroup(title: "CON ANTENA", patches: patches(withAntenna: true))
                Text("Cierra Free Fire antes de activar un parche.\nVuelve a abrirlo después de activarlo.")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.58))
                    .padding(.horizontal, 2)
                statusArea
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            patchStore.reload()
            refreshActive()
        }
    }

    private var statusArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.7))
            }
            Button {
                Task { await retryDownload() }
            } label: {
                Text("Volver a descargar parches")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.68))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }
            .buttonStyle(NSV3PressStyle())
            .nsv3Glass(radius: 16)
            .disabled(workingID != nil)
        }
        .padding(.top, 4)
    }

    private func patches(withAntenna: Bool) -> [NSV3PatchInfo] {
        NSV3Patches.entries.filter {
            $0.game == game && $0.isWithAntenna == withAntenna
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
                    NSV3PatchCard(
                        title: patch.title,
                        isOn: patchID(patch).map { activeIDs.contains($0) } ?? false,
                        isBusy: workingID == patch.uuid,
                        isDisabled: workingID != nil,
                        accent: accent
                    ) {
                        Task { await toggle(patch) }
                    }
                }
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
        workingID = info.uuid
        defer { workingID = nil }
        guard let item = patchStore.items.first(where: { $0.id == id }), let project = item.project else {
            statusMessage = "El parche no está cargado. Pulsa “Volver a descargar parches”."
            return
        }
        do {
            if let receipt = DevicePatchService.latestReceipt(projectID: id) {
                try DevicePatchService.restore(receipt: receipt)
                statusMessage = "\(info.title): desactivado."
            } else {
                for other in NSV3Patches.entries where other.game == info.game && other.uuid != info.uuid {
                    if let otherID = patchID(other),
                       let receipt = DevicePatchService.latestReceipt(projectID: otherID) {
                        try DevicePatchService.restore(receipt: receipt)
                    }
                }
                _ = try DevicePatchService.apply(project: project)
                statusMessage = "\(info.title): activado. Abre el juego de nuevo."
            }
            patchStore.reload()
            refreshActive()
        } catch {
            statusMessage = "No se pudo cambiar el parche: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func retryDownload() async {
        guard workingID == nil, let session = auth.session else { return }
        workingID = "download"
        defer { workingID = nil }
        statusMessage = "Descargando parches de NS V3..."
        let count = await NSV3Patches.sync(session)
        patchStore.reload()
        refreshActive()
        statusMessage = "Parches disponibles: \(count) de \(NSV3Patches.entries.count)."
    }
}

private struct NSV3Version: Identifiable {
    let id: String
    let detail: String
    let method: String
}

struct NSV3CompatibilityView: View {
    let accent: Color

    private let versions: [NSV3Version] = [
        NSV3Version(id: "iOS 17.0 – 18.7.1", detail: "Kernel · A10 no permitido en iOS 17", method: "kernel"),
        NSV3Version(id: "iOS 26.0 – 26.6.1", detail: "Acceso por bad_query", method: "bad_query"),
        NSV3Version(id: "iOS 26.7 – 26.7.2", detail: "worse_query · requiere App Group", method: "worse_query"),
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
                sectionLabel("VERSIONES DE iOS", trailing: "3106 3.2.8")
                VStack(spacing: 5) {
                    ForEach(versions) { version in
                        versionRow(version)
                    }
                }
                sectionLabel("MODELOS", trailing: "COMPATIBLES")
                modelBox
                warningBox
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
    }

    private var deviceCard: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(supported ? NSV3Theme.mint.opacity(0.28) : NSV3Theme.warm.opacity(0.25))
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

    private func versionRow(_ version: NSV3Version) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(NSV3Theme.mint)
                .frame(width: 6, height: 6)
                .shadow(color: NSV3Theme.mint.opacity(0.8), radius: 4)
            VStack(alignment: .leading, spacing: 1) {
                Text(version.id)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(version.detail)
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.52))
            }
            Spacer(minLength: 4)
            Text(version.method)
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.62))
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
        .nsv3Glass(radius: 17)
    }

    private var modelBox: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("iPhone XS / XS Max / XR y posteriores")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white)
            Text("iOS 17–18.7.1 · iPhone 11 y posteriores en iOS 26–27.2. iPad que ejecute una versión compatible. A10 (iPhone 7, iPad 6/7): sin kernel en iOS 17.")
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
        Text("No compatible: iOS 15–16, iOS 18.7.2+, iOS 27.3 beta 2+ o builds no verificadas. Sin jailbreak. App Group obligatorio para worse_query.")
            .font(.system(size: 9.5))
            .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.84).opacity(0.78))
            .fixedSize(horizontal: false, vertical: true)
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

struct NSV3SettingsView: View {
    let accent: Color
    @EnvironmentObject private var auth: NSV3AuthSession
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.animations") private var animations = true
    @AppStorage("nsv3.glass") private var glassLevel = 0.70
    @AppStorage("nsv3.background") private var selectedBackground = ""
    @State private var showAdvanced = false
    @State private var revealKey = false
    @State private var copiedKey = false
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
                licenseCard
                keyCard
                creditsCard
                sectionLabel("APARIENCIA · LIQUID GLASS", trailing: "ESTILO")
                colorRow
                animationsRow
                glassRow
                backgroundSection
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
                .buttonStyle(.plain)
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
        .fullScreenCover(isPresented: $showAdvanced) {
            NSV3AdvancedSettingsView(onClose: { showAdvanced = false })
        }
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
            .buttonStyle(.plain)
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
            .buttonStyle(.plain)
            .disabled(auth.rememberedKey.isEmpty)
            .accessibilityLabel("Copiar key")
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

    @ViewBuilder
    private var backgroundSection: some View {
        sectionLabel("FONDO ANIMADO", trailing: "ZYRON")
        LazyVGrid(columns: backgroundColumns, spacing: 8) {
            backgroundTile(
                label: "Portada NS",
                imageName: "NSV3BannerDefault",
                selected: selectedBackground.isEmpty,
                downloading: false
            ) {
                selectedBackground = ""
                backgroundMessage = ""
            }
            ForEach(NSV3Backgrounds.entries) { background in
                backgroundTile(
                    label: background.label,
                    imageName: "NSV3BG_\(background.id)",
                    selected: selectedBackground == background.id,
                    downloading: downloadingBackgroundID == background.id
                ) {
                    Task { await applyBackground(background) }
                }
            }
        }
        if !backgroundMessage.isEmpty {
            Text(backgroundMessage)
                .font(.system(size: 10))
                .foregroundStyle(NSV3Theme.warm)
                .padding(.horizontal, 3)
        }
        Text("Los fondos se descargan desde Zyron al aplicarlos.")
            .font(.system(size: 10))
            .foregroundStyle(.white.opacity(0.45))
            .padding(.horizontal, 3)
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
                    ProgressView()
                        .tint(.white)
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
                Text("Color de acento")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Elige el color de la interfaz")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.52))
            }
            Spacer(minLength: 4)
            HStack(spacing: 3) {
                ForEach(NSV3Theme.accents.indices, id: \.self) { index in
                    Button {
                        accentIndex = index
                    } label: {
                        Circle()
                            .fill(NSV3Theme.accents[index])
                            .frame(width: 19, height: 19)
                            .overlay(
                                Circle().strokeBorder(Color.white, lineWidth: accentIndex == index ? 2 : 0)
                            )
                            .padding(2)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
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

    private var advancedRow: some View {
        Button {
            showAdvanced = true
        } label: {
            HStack(spacing: 10) {
                NSV3IconBadge(text: "AV", accent: accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Ajustes avanzados")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Siri AI, Región y MobileGestalt")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.52))
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.44))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(NSV3PressStyle())
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(minHeight: 55)
        .nsv3Glass(radius: 21)
    }
}

struct NSV3AdvancedSettingsView: View {
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            GestaltCardsView()
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: onClose) {
                            Label("Ajustes", systemImage: "chevron.left")
                        }
                    }
                }
        }
        .preferredColorScheme(.dark)
    }
}
