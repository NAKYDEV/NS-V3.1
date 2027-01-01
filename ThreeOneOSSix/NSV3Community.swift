import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers

// MARK: - Kit / Comunidad language
//
// These two areas follow the iPhone language, limited to Spanish and English
// for this phase. The rest of NS V3 keeps its existing UI untouched.
enum NSV3CommunityText {
    static var isSpanish: Bool {
        let preferred = Locale.preferredLanguages.first ?? "es"
        return preferred.lowercased().hasPrefix("es")
    }

    static func s(_ spanish: String, _ english: String) -> String {
        isSpanish ? spanish : english
    }
}

// MARK: - Liquid glass sheets
struct NSV3BannerArt: View {
    let imageData: Data?
    let colors: [Color]
    var height: CGFloat = 108
    var cornerRadius: CGFloat = 24

    private var image: UIImage? {
        imageData.flatMap { UIImage(data: $0) }
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                        .saturation(1.08)
                }
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.10),
                        Color.clear,
                        Color.black.opacity(0.36)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 120, height: 120)
                    .blur(radius: 34)
                    .offset(x: -proxy.size.width * 0.30, y: -52)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.56), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(color: .black.opacity(0.22), radius: 15, x: 0, y: 8)
    }
}

/// Banner del perfil y de la tarjeta de Ajustes. Si hay un banner animado de
/// Zyron seleccionado se dibuja como GIF; si no, usa la imagen local. El
/// tamaño, zoom y posición se guardan por separado del fondo de la app.
struct NSV3ProfileBannerView: View {
    let accent: Color
    let colors: [Color]
    var cornerRadius: CGFloat = 24

    @AppStorage("nsv3.profileBanner.assetId") private var assetID = ""
    @AppStorage("nsv3.profileBanner.height") private var bannerHeight = 152.0
    @AppStorage("nsv3.profileBanner.zoom") private var bannerZoom = 1.0
    @AppStorage("nsv3.profileBanner.offsetX") private var bannerOffsetX = 0.0
    @AppStorage("nsv3.profileBanner.offsetY") private var bannerOffsetY = 0.0
    @AppStorage("nsv3.bannerRevision") private var bannerRevision = 0.0
    @AppStorage("nsv3.bannerCatalogRevision") private var bannerCatalogRevision = 0.0
    @AppStorage("nsv3.animations") private var animations = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clampedHeight: CGFloat {
        CGFloat(min(max(bannerHeight, 100), 214))
    }

    private var assetURL: URL? {
        _ = bannerCatalogRevision
        guard !assetID.isEmpty,
              let url = NSV3Backgrounds.fileURL(forID: assetID),
              FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        return url
    }

    private var localImage: UIImage? {
        guard let data = NSV3ProfileStore.bannerData() else { return nil }
        return NSV3GIFLoader.animatedImage(data: data) ?? UIImage(data: data)
    }

    private var localAnimatedURL: URL? {
        guard assetID.isEmpty, let url = NSV3ProfileStore.bannerAnimatedURL,
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    private var assetAspectRatio: CGFloat? {
        guard let url = assetURL,
              let image = UIImage(contentsOfFile: url.path),
              image.size.height > 0 else { return nil }
        return image.size.width / image.size.height
    }

    private var bannerSurface: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                if let url = assetURL {
                    NSV3GIFBackgroundView(url: url, animated: animations && !reduceMotion)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                } else if let url = localAnimatedURL {
                    NSV3GIFBackgroundView(url: url, animated: animations && !reduceMotion)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .scaleEffect(CGFloat(bannerZoom))
                        .offset(
                            x: CGFloat(bannerOffsetX) * proxy.size.width,
                            y: CGFloat(bannerOffsetY) * proxy.size.height
                        )
                } else if let image = localImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .scaleEffect(CGFloat(bannerZoom))
                        .offset(
                            x: CGFloat(bannerOffsetX) * proxy.size.width,
                            y: CGFloat(bannerOffsetY) * proxy.size.height
                        )
                }
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.10),
                        Color.clear,
                        Color.black.opacity(0.34)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .allowsHitTesting(false)
                Circle()
                    .fill(Color.white.opacity(0.16))
                    .frame(width: 130, height: 130)
                    .blur(radius: 34)
                    .offset(x: -proxy.size.width * 0.30, y: -54)
                    .allowsHitTesting(false)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
    }

    @ViewBuilder
    private var adaptiveBanner: some View {
        if let aspect = assetAspectRatio {
            // Los banners animados de Zyron se muestran completos: la altura
            // se calcula con la proporción real del GIF, sin recortarlo.
            bannerSurface
                .aspectRatio(aspect, contentMode: .fit)
        } else {
            bannerSurface
                .frame(height: clampedHeight)
        }
    }

    var body: some View {
        adaptiveBanner
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.56), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(color: .black.opacity(0.22), radius: 15, x: 0, y: 8)
        .id(bannerRevision)
        .accessibilityLabel(NSV3CommunityText.s("Banner de perfil", "Profile banner"))
    }
}

/// Banner de otro miembro: usa el asset animado o la imagen sincronizada y
/// respeta el alto y el encuadre que esa persona guardó.
struct NSV3CommunityMemberBannerView: View {
    let member: NSV3CommunityMember
    let accent: Color
    let colors: [Color]
    var cornerRadius: CGFloat = 24

    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("nsv3.animations") private var animations = true
    @State private var assetURL: URL?
    @State private var remoteAnimatedURL: URL?
    @State private var remoteImage: UIImage?

    private var desiredHeight: CGFloat {
        CGFloat(min(max(member.bannerHeight, 80), 320))
    }

    private var hasRemoteBanner: Bool {
        !member.bannerAssetId.isEmpty || !member.bannerURL.isEmpty
    }

    private var assetAspectRatio: CGFloat {
        if let url = assetURL,
           let image = UIImage(contentsOfFile: url.path),
           image.size.height > 0 {
            return image.size.width / image.size.height
        }
        return 16.0 / 9.0
    }

    private var bannerSurface: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                if let url = assetURL {
                    NSV3GIFBackgroundView(url: url, animated: animations && !reduceMotion)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                } else if let url = remoteAnimatedURL {
                    NSV3GIFBackgroundView(url: url, animated: animations && !reduceMotion)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .scaleEffect(CGFloat(min(max(member.bannerZoom, 1), 2.6)))
                        .offset(
                            x: CGFloat(min(max(member.bannerOffsetX, -0.8), 0.8)) * proxy.size.width,
                            y: CGFloat(min(max(member.bannerOffsetY, -0.8), 0.8)) * proxy.size.height
                        )
                } else if let image = remoteImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .scaleEffect(CGFloat(min(max(member.bannerZoom, 1), 2.6)))
                        .offset(
                            x: CGFloat(min(max(member.bannerOffsetX, -0.8), 0.8)) * proxy.size.width,
                            y: CGFloat(min(max(member.bannerOffsetY, -0.8), 0.8)) * proxy.size.height
                        )
                }
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.10),
                        Color.clear,
                        Color.black.opacity(0.34)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .allowsHitTesting(false)
                Circle()
                    .fill(Color.white.opacity(0.16))
                    .frame(width: 120, height: 120)
                    .blur(radius: 32)
                    .offset(x: -proxy.size.width * 0.30, y: -52)
                    .allowsHitTesting(false)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
    }

    @ViewBuilder
    private var sizedBanner: some View {
        if !member.bannerAssetId.isEmpty, assetURL != nil {
            bannerSurface
                .aspectRatio(assetAspectRatio, contentMode: .fit)
        } else {
            bannerSurface
                .frame(height: hasRemoteBanner ? desiredHeight : 112)
        }
    }

    var body: some View {
        sizedBanner
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.56), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: .black.opacity(0.22), radius: 15, x: 0, y: 8)
            .task(id: "\(member.bannerAssetId)|\(member.bannerURL)") {
                assetURL = nil
                remoteAnimatedURL = nil
                remoteImage = nil
                if !member.bannerAssetId.isEmpty,
                   let info = NSV3Banners.entries.first(where: { $0.id == member.bannerAssetId }),
                   let local = NSV3Backgrounds.fileURL(for: info),
                   FileManager.default.fileExists(atPath: local.path) {
                    assetURL = local
                    return
                }
                if !member.bannerAssetId.isEmpty,
                   let info = NSV3Banners.entries.first(where: { $0.id == member.bannerAssetId }),
                   let session = auth.session,
                   let downloaded = try? await NSV3Backgrounds.download(info, session: session) {
                    assetURL = downloaded
                    return
                }
                guard !member.bannerURL.isEmpty,
                      let url = URL(string: member.bannerURL) else { return }
                if url.pathExtension.lowercased() == "gif" {
                    var request = URLRequest(url: url)
                    request.timeoutInterval = 15
                    request.cachePolicy = .returnCacheDataElseLoad
                    guard let (data, response) = try? await URLSession.shared.data(for: request),
                          (response as? HTTPURLResponse)?.statusCode == 200,
                          !data.isEmpty else { return }
                    guard let caches = FileManager.default.urls(
                        for: .cachesDirectory,
                        in: .userDomainMask
                    ).first else { return }
                    let directory = caches.appendingPathComponent("NSV3BannerGIFs", isDirectory: true)
                    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    let target = directory.appendingPathComponent("\(member.id).gif")
                    do {
                        try data.write(to: target, options: .atomic)
                        remoteAnimatedURL = target
                    } catch {
                        return
                    }
                    return
                }
                if let cached = NSV3CommunityImageCache.cache.object(forKey: member.bannerURL as NSString) {
                    remoteImage = cached
                    return
                }
                var request = URLRequest(url: url)
                request.timeoutInterval = 15
                request.cachePolicy = .returnCacheDataElseLoad
                guard let (data, response) = try? await URLSession.shared.data(for: request),
                      (response as? HTTPURLResponse)?.statusCode == 200,
                      let image = UIImage(data: data) else { return }
                NSV3CommunityImageCache.cache.setObject(image, forKey: member.bannerURL as NSString)
                remoteImage = image
            }
            .accessibilityLabel(NSV3CommunityText.s("Banner de perfil", "Profile banner"))
    }
}

struct NSV3ProfileBannerEditorSheet: View {
    let accent: Color
    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nsv3.profileBanner.assetId") private var assetID = ""
    @AppStorage("nsv3.profileBanner.height") private var bannerHeight = 152.0
    @AppStorage("nsv3.profileBanner.zoom") private var bannerZoom = 1.0
    @AppStorage("nsv3.profileBanner.offsetX") private var bannerOffsetX = 0.0
    @AppStorage("nsv3.profileBanner.offsetY") private var bannerOffsetY = 0.0
    @AppStorage("nsv3.bannerRevision") private var bannerRevision = 0.0
    @AppStorage("nsv3.bannerCatalogRevision") private var bannerCatalogRevision = 0.0
    @State private var photoItem: PhotosPickerItem?
    @State private var downloadingID = ""
    @State private var message = ""
    private let sizeValues: [Double] = [112, 152, 196]
    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    private var banners: [NSV3BackgroundInfo] {
        _ = bannerCatalogRevision
        return NSV3Banners.entries
    }

    private var hasBanner: Bool {
        !assetID.isEmpty || NSV3ProfileStore.hasBanner()
    }

    private func sizeTitle(_ value: Double) -> String {
        switch value {
        case 112: return NSV3CommunityText.s("Compacto", "Compact")
        case 196: return NSV3CommunityText.s("Grande", "Large")
        default: return NSV3CommunityText.s("Estándar", "Standard")
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NSV3LiquidSheetBackground(accent: accent)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(NSV3CommunityText.s("BANNER DE PERFIL", "PROFILE BANNER"))
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.15)
                                .foregroundStyle(accent)
                            Text(NSV3CommunityText.s("Tu banner, a tu manera", "Your banner, your way"))
                                .font(.system(size: 27, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text(NSV3CommunityText.s(
                                "Elige una foto de tu galería y ajusta su tamaño y encuadre, o usa un banner animado de Zyron, que se verá completo con su proporción original. Se muestra en tu perfil y en Ajustes.",
                                "Choose a photo from your gallery and adjust its height and framing, or use an animated Zyron banner that is shown in full with its original aspect ratio. It appears in your profile and Settings."
                            ))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.58))
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        NSV3ProfileBannerView(
                            accent: accent,
                            colors: [accent, Color(red: 0.36, green: 0.33, blue: 0.96)],
                            cornerRadius: 26
                        )

                        if assetID.isEmpty {
                            sizeSection
                            framingSection
                        } else {
                            gifFullSizeNote
                        }
                        gallerySection
                        zyronSection

                        if hasBanner {
                            Button {
                                NSV3ProfileStore.resetBanner()
                                NSV3ProfileStore.markBannerManual()
                                assetID = ""
                                bannerZoom = 1
                                bannerOffsetX = 0
                                bannerOffsetY = 0
                                bannerRevision = Date().timeIntervalSince1970
                                message = NSV3CommunityText.s("Banner quitado.", "Banner removed.")
                                NSV3Haptics.light()
                            } label: {
                                Label(
                                    NSV3CommunityText.s("Quitar banner", "Remove banner"),
                                    systemImage: "trash.fill"
                                )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.78))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Color.white.opacity(0.055), in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7))
                            }
                            .buttonStyle(NSV3PressStyle())
                        }

                        if !message.isEmpty {
                            Text(message)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.72))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSV3CommunityText.s("Listo", "Done")) { dismiss() }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(accent)
                }
            }
        }
        .preferredColorScheme(.dark)
        .nsv3GlassPresentation()
        .onChange(of: photoItem) { item in
            guard let item else { return }
            Task { @MainActor in
                guard let data = try? await item.loadTransferable(type: Data.self),
                      UIImage(data: data) != nil else {
                    message = NSV3CommunityText.s(
                        "Elige una imagen válida para el banner.",
                        "Choose a valid image for the banner."
                    )
                    photoItem = nil
                    return
                }
                do {
                    try NSV3ProfileStore.saveBanner(data)
                    NSV3ProfileStore.markBannerManual()
                    assetID = ""
                    bannerZoom = 1
                    bannerOffsetX = 0
                    bannerOffsetY = 0
                    bannerRevision = Date().timeIntervalSince1970
                    message = NSV3CommunityText.s(
                        "Foto guardada como banner. Ajusta ahora el tamaño y el encuadre.",
                        "Photo saved as your banner. Adjust the height and framing now."
                    )
                    NSV3Haptics.success()
                } catch {
                    message = NSV3CommunityText.s(
                        "No se pudo guardar la imagen.",
                        "The image could not be saved."
                    )
                }
                photoItem = nil
            }
        }
        .task {
            await NSV3Banners.refreshCatalog(session: auth.session)
        }
    }

    private var sizeSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            editorLabel(NSV3CommunityText.s("TAMAÑO DEL BANNER", "BANNER HEIGHT"))
            HStack(spacing: 7) {
                ForEach(sizeValues, id: \.self) { value in
                    let selected = abs(bannerHeight - value) < 1
                    Button {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                            bannerHeight = value
                        }
                        NSV3Haptics.light()
                    } label: {
                        VStack(spacing: 2) {
                            Text(sizeTitle(value))
                                .font(.system(size: 11.5, weight: .bold))
                            Text("\(Int(value)) pt")
                                .font(.system(size: 9, weight: .medium))
                                .opacity(0.62)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            Capsule().fill(selected ? accent.opacity(0.72) : Color.white.opacity(0.055))
                        )
                        .overlay(
                            Capsule().strokeBorder(
                                Color.white.opacity(selected ? 0.30 : 0.10),
                                lineWidth: 0.7
                            )
                        )
                    }
                    .buttonStyle(NSV3PressStyle())
                }
            }
        }
    }

    private var framingSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                editorLabel(NSV3CommunityText.s("ENCUADRE", "FRAMING"))
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        bannerZoom = 1
                        bannerOffsetX = 0
                        bannerOffsetY = 0
                    }
                    NSV3Haptics.light()
                } label: {
                    Text(NSV3CommunityText.s("Restablecer", "Reset"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(accent)
                }
                .buttonStyle(NSV3PressStyle())
            }
            sliderRow(
                title: NSV3CommunityText.s("Zoom", "Zoom"),
                value: String(format: "%.2f×", bannerZoom),
                binding: $bannerZoom,
                range: 1.0...2.6
            )
            sliderRow(
                title: NSV3CommunityText.s("Posición horizontal", "Horizontal position"),
                value: String(format: "%.0f%%", bannerOffsetX * 100),
                binding: $bannerOffsetX,
                range: -0.8...0.8
            )
            sliderRow(
                title: NSV3CommunityText.s("Posición vertical", "Vertical position"),
                value: String(format: "%.0f%%", bannerOffsetY * 100),
                binding: $bannerOffsetY,
                range: -0.8...0.8
            )
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.7)
        )
    }

    private var gallerySection: some View {
        VStack(alignment: .leading, spacing: 9) {
            editorLabel(NSV3CommunityText.s("DESDE TU GALERÍA", "FROM YOUR GALLERY"))
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack(spacing: 10) {
                    Image(systemName: "photo.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(accent.opacity(0.62), in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(NSV3CommunityText.s("Elegir una foto", "Choose a photo"))
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text(NSV3CommunityText.s(
                            "Se guarda en este dispositivo.",
                            "Saved on this device."
                        ))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.48))
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.42))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.11), lineWidth: 0.7)
                )
            }
            .buttonStyle(NSV3PressStyle())
        }
    }

    private var gifFullSizeNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "aspectratio.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 32, height: 32)
                .background(accent.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(NSV3CommunityText.s("GIF completo", "Full GIF"))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(.white)
                Text(NSV3CommunityText.s(
                    "El banner animado se adapta a la proporción real del GIF para verse completo, sin recortes. Elige una foto de tu galería si quieres usar los tamaños y el encuadre manual.",
                    "The animated banner follows the GIF's real aspect ratio so it is fully visible without cropping. Choose a photo from your gallery to use manual heights and framing."
                ))
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.50))
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.7)
        )
    }

    private var zyronSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                editorLabel(NSV3CommunityText.s("BANNERS ANIMADOS · ZYRON", "ANIMATED BANNERS · ZYRON"))
                Spacer()
                Text("\(banners.count)")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
            }
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(banners) { banner in
                    bannerTile(banner)
                }
            }
            Text(NSV3CommunityText.s(
                "Se descargan desde Zyron al elegirlos y quedan disponibles sin conexión. Puedes subir más a Zyron sin recompilar.",
                "They download from Zyron when selected and stay available offline. You can upload more to Zyron without rebuilding."
            ))
            .font(.system(size: 9.5))
            .foregroundStyle(.white.opacity(0.42))
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func bannerTile(_ banner: NSV3BackgroundInfo) -> some View {
        let selected = assetID == banner.id
        let loading = downloadingID == banner.id
        return Button {
            guard downloadingID.isEmpty else { return }
            Task { await useZyron(banner) }
        } label: {
            ZStack(alignment: .bottomLeading) {
                NSV3BackgroundThumbnail(info: banner, accent: accent, animated: selected)
                    .frame(maxWidth: .infinity)
                    .frame(height: 88)
                    .clipped()
                LinearGradient(
                    colors: [.clear, .black.opacity(0.76)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)
                Text(banner.label)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 7)
                if loading {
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
            .frame(height: 88)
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
        .disabled(!downloadingID.isEmpty)
    }

    private func editorLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .bold))
            .tracking(1.05)
            .foregroundStyle(.white.opacity(0.46))
    }

    private func sliderRow(
        title: String,
        value: String,
        binding: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(spacing: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                Spacer()
                Text(value)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.56))
            }
            Slider(value: binding, in: range)
                .tint(accent)
        }
    }

    @MainActor
    private func useZyron(_ banner: NSV3BackgroundInfo) async {
        guard let session = auth.session else {
            message = NSV3CommunityText.s(
                "Inicia sesión para descargar banners de Zyron.",
                "Sign in to download banners from Zyron."
            )
            return
        }
        downloadingID = banner.id
        message = ""
        defer { downloadingID = "" }
        do {
            _ = try await NSV3Backgrounds.download(banner, session: session)
            assetID = banner.id
            NSV3ProfileStore.markBannerManual()
            UserDefaults.standard.removeObject(forKey: "nsv3.profileBanner.userCleared")
            bannerZoom = 1
            bannerOffsetX = 0
            bannerOffsetY = 0
            bannerRevision = Date().timeIntervalSince1970
            message = NSV3CommunityText.s(
                "«\(banner.label)» se usará como banner animado de tu perfil.",
                "“\(banner.label)” will be used as your animated profile banner."
            )
            NSV3Haptics.success()
        } catch {
            message = NSV3CommunityText.s(
                "No se pudo descargar el banner: \(error.localizedDescription)",
                "The banner could not be downloaded: \(error.localizedDescription)"
            )
        }
    }
}

struct NSV3LiquidSheetBackground: View {
    let accent: Color

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
            LinearGradient(
                colors: [
                    accent.opacity(0.22),
                    Color(red: 0.04, green: 0.06, blue: 0.15).opacity(0.42),
                    Color(red: 0.20, green: 0.12, blue: 0.44).opacity(0.18)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(accent.opacity(0.30))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: 150, y: -240)
            Circle()
                .fill(Color(red: 0.56, green: 0.32, blue: 1.0).opacity(0.22))
                .frame(width: 300, height: 300)
                .blur(radius: 90)
                .offset(x: -170, y: 270)
        }
        .ignoresSafeArea()
    }
}

extension View {
    @ViewBuilder
    func nsv3GlassPresentation(cornerRadius: CGFloat = 34) -> some View {
        if #available(iOS 16.4, *) {
            self
                .presentationBackground(.clear)
                .presentationCornerRadius(cornerRadius)
        } else {
            self
        }
    }
}

// MARK: - Sections and their full-screen ambience
struct NSV3CommunityPalette {
    let top: Color
    let middle: Color
    let bottom: Color
    let orbA: Color
    let orbB: Color
    let orbC: Color
}

enum NSV3CommunitySection: String, CaseIterable, Identifiable, Hashable {
    case summary
    case chat
    case kit
    case guides
    case music

    var id: String { rawValue }

    var title: String {
        switch self {
        case .summary: return NSV3CommunityText.s("Resumen", "Overview")
        case .chat: return "Chat"
        case .kit: return "Kit"
        case .guides: return NSV3CommunityText.s("Guías", "Guides")
        case .music: return NSV3CommunityText.s("Música", "Music")
        }
    }

    var subtitle: String {
        switch self {
        case .summary: return NSV3CommunityText.s("Destacados elegidos por NS V3", "Featured picks by NS V3")
        case .chat: return NSV3CommunityText.s("Canales públicos de texto", "Public text channels")
        case .kit: return NSV3CommunityText.s("Herramientas para tu iPhone", "Tools for your iPhone")
        case .guides: return NSV3CommunityText.s("Aprende paso a paso", "Learn step by step")
        case .music: return NSV3CommunityText.s("Sigue escuchando", "Keep listening")
        }
    }

    var icon: String {
        switch self {
        case .summary: return "sparkles"
        case .chat: return "bubble.left.and.bubble.right.fill"
        case .kit: return "wrench.and.screwdriver.fill"
        case .guides: return "book.fill"
        case .music: return "music.note"
        }
    }

    var palette: NSV3CommunityPalette {
        switch self {
        case .summary:
            return NSV3CommunityPalette(
                top: Color(red: 0.043, green: 0.071, blue: 0.149),
                middle: Color(red: 0.090, green: 0.047, blue: 0.157),
                bottom: Color(red: 0.024, green: 0.075, blue: 0.094),
                orbA: Color(red: 0.24, green: 0.95, blue: 0.56).opacity(0.68),
                orbB: Color(red: 0.51, green: 0.35, blue: 1.0).opacity(0.72),
                orbC: Color(red: 0.21, green: 0.59, blue: 1.0).opacity(0.54)
            )
        case .chat:
            return NSV3CommunityPalette(
                top: Color(red: 0.027, green: 0.082, blue: 0.165),
                middle: Color(red: 0.102, green: 0.067, blue: 0.251),
                bottom: Color(red: 0.027, green: 0.063, blue: 0.106),
                orbA: Color(red: 0.227, green: 0.667, blue: 1.0).opacity(0.60),
                orbB: Color(red: 0.51, green: 0.314, blue: 1.0).opacity(0.74),
                orbC: Color(red: 1.0, green: 0.322, blue: 0.706).opacity(0.48)
            )
        case .kit:
            return NSV3CommunityPalette(
                top: Color(red: 0.024, green: 0.106, blue: 0.094),
                middle: Color(red: 0.031, green: 0.102, blue: 0.141),
                bottom: Color(red: 0.024, green: 0.082, blue: 0.075),
                orbA: Color(red: 0.153, green: 0.922, blue: 0.596).opacity(0.70),
                orbB: Color(red: 0.176, green: 0.706, blue: 1.0).opacity(0.46),
                orbC: Color(red: 0.51, green: 0.35, blue: 1.0).opacity(0.40)
            )
        case .guides:
            return NSV3CommunityPalette(
                top: Color(red: 0.133, green: 0.090, blue: 0.016),
                middle: Color(red: 0.102, green: 0.071, blue: 0.188),
                bottom: Color(red: 0.039, green: 0.063, blue: 0.125),
                orbA: Color(red: 1.0, green: 0.769, blue: 0.353).opacity(0.56),
                orbB: Color(red: 0.518, green: 0.337, blue: 1.0).opacity(0.62),
                orbC: Color(red: 1.0, green: 0.431, blue: 0.471).opacity(0.32)
            )
        case .music:
            return NSV3CommunityPalette(
                top: Color(red: 0.141, green: 0.043, blue: 0.141),
                middle: Color(red: 0.086, green: 0.063, blue: 0.204),
                bottom: Color(red: 0.039, green: 0.051, blue: 0.125),
                orbA: Color(red: 1.0, green: 0.353, blue: 0.745).opacity(0.50),
                orbB: Color(red: 0.412, green: 0.333, blue: 1.0).opacity(0.72),
                orbC: Color(red: 0.275, green: 0.784, blue: 1.0).opacity(0.42)
            )
        }
    }
}

struct NSV3CommunityAmbientBackground: View {
    let palette: NSV3CommunityPalette

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: [palette.top, palette.middle, palette.bottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(palette.orbA)
                    .frame(width: proxy.size.width * 1.05, height: proxy.size.width * 1.05)
                    .blur(radius: 76)
                    .offset(x: -proxy.size.width * 0.34, y: -proxy.size.height * 0.32)
                Circle()
                    .fill(palette.orbB)
                    .frame(width: proxy.size.width * 0.92, height: proxy.size.width * 0.92)
                    .blur(radius: 80)
                    .offset(x: proxy.size.width * 0.34, y: proxy.size.height * 0.05)
                Circle()
                    .fill(palette.orbC)
                    .frame(width: proxy.size.width * 0.86, height: proxy.size.width * 0.86)
                    .blur(radius: 82)
                    .offset(x: -proxy.size.width * 0.20, y: proxy.size.height * 0.42)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Corner menu
struct NSV3CommunityMenuRow: View {
    let onOpenMenu: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onOpenMenu) {
                HStack(spacing: 7) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 13, weight: .bold))
                    Text(NSV3CommunityText.s("Menú", "Menu"))
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.07))
                )
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.8)
                )
            }
            .buttonStyle(NSV3PressStyle())
            .accessibilityLabel(NSV3CommunityText.s("Abrir menú", "Open menu"))

            Spacer(minLength: 4)

            Text(NSV3CommunityText.s("COMUNIDAD", "COMMUNITY"))
                .font(.system(size: 9.5, weight: .semibold))
                .tracking(1.25)
                .foregroundStyle(.white.opacity(0.38))
        }
    }
}

struct NSV3CommunityMenuDrawer: View {
    let selected: NSV3CommunitySection
    let accent: Color
    let onSelect: (NSV3CommunitySection) -> Void
    let onClose: () -> Void
    let onProfile: () -> Void
    let onBubbleSettings: () -> Void

    @AppStorage("nsv3.profileName") private var profileName = ""
    @AppStorage("nsv3.username") private var username = ""

    private var displayName: String {
        let value = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "YourName" : value
    }

    private var usernameLine: String {
        let value = username.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty
            ? NSV3CommunityText.s("Perfil de Comunidad", "Community profile")
            : "@\(value)"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.075))
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8)
                    Image("NSV3Logo")
                        .resizable()
                        .scaledToFit()
                        .padding(3)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 1) {
                    Text("NS V3")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text(NSV3CommunityText.s("Comunidad", "Community"))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.48))
                }

                Spacer(minLength: 4)

                Button(action: onClose) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.72))
                        .frame(width: 29, height: 29)
                        .background(Circle().fill(Color.white.opacity(0.07)))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.13), lineWidth: 0.7))
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel(NSV3CommunityText.s("Cerrar menú", "Close menu"))
            }
            .padding(.bottom, 9)

            VStack(spacing: 4) {
                ForEach(NSV3CommunitySection.allCases) { item in
                    drawerItem(item)
                }
            }

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 0.8)
                .padding(.top, 9)

            VStack(spacing: 7) {
                Button(action: onProfile) {
                    HStack(spacing: 9) {
                        NSV3ProfileAvatar(size: 34)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.52), lineWidth: 1))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(displayName)
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(usernameLine)
                                .font(.system(size: 9.5))
                                .foregroundStyle(.white.opacity(0.50))
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.38))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel(NSV3CommunityText.s("Abrir mi perfil", "Open my profile"))

                Button(action: onBubbleSettings) {
                    HStack(spacing: 8) {
                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(
                                Circle().fill(
                                    LinearGradient(
                                        colors: [accent.opacity(0.72), Color(red: 0.55, green: 0.38, blue: 1.0).opacity(0.54)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            )
                        VStack(alignment: .leading, spacing: 1) {
                            Text(NSV3CommunityText.s("Apariencia de burbujas", "Bubble appearance"))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.90))
                            Text(NSV3CommunityText.s("Color y vidrio de tus mensajes", "Color and glass for your messages"))
                                .font(.system(size: 8.8))
                                .foregroundStyle(.white.opacity(0.44))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 2)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white.opacity(0.30))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.045))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel(NSV3CommunityText.s("Apariencia de burbujas", "Bubble appearance"))
            }
            .padding(.top, 9)
        }
        .padding(13)
        .frame(width: 294)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.26),
                                Color(red: 0.035, green: 0.055, blue: 0.14).opacity(0.34),
                                Color(red: 0.32, green: 0.20, blue: 0.82).opacity(0.18)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.18), Color.clear],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: 190
                        )
                    )
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.62),
                                accent.opacity(0.32),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.42), radius: 30, x: 0, y: 16)
            .shadow(color: accent.opacity(0.18), radius: 24, x: 0, y: 6)
        )
    }

    private func drawerItem(_ item: NSV3CommunitySection) -> some View {
        let isActive = item == selected
        return Button {
            NSV3Haptics.light()
            onSelect(item)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: item.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isActive ? Color.white : Color.white.opacity(0.64))
                    .frame(width: 30, height: 30)
                    .background(
                        Circle().fill(
                            isActive
                                ? AnyShapeStyle(Color.white.opacity(0.16))
                                : AnyShapeStyle(Color.white.opacity(0.055))
                        )
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(isActive ? Color.white : Color.white.opacity(0.72))
                    Text(item.subtitle)
                        .font(.system(size: 9.5))
                        .foregroundStyle(isActive ? Color.white.opacity(0.70) : Color.white.opacity(0.42))
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.24))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        isActive
                        ? AnyShapeStyle(
                            LinearGradient(
                                colors: [
                                    accent.opacity(0.86),
                                    accent.opacity(0.42),
                                    Color(red: 0.42, green: 0.28, blue: 0.96).opacity(0.34)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        : AnyShapeStyle(Color.clear)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: isActive
                                ? [Color.white.opacity(0.58), accent.opacity(0.34), Color.white.opacity(0.08)]
                                : [Color.clear, Color.clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .shadow(color: isActive ? accent.opacity(0.28) : .clear, radius: 16, x: 0, y: 6)
    }
}

// MARK: - Models
struct NSV3CommunityMember: Identifiable {
    let id: String
    let name: String
    let role: String
    let bio: String
    let tint: Color
    let messages: Int
    let guides: Int
    let achievements: Int
    let joined: String
    var rawRole: String = "member"
    var username: String = ""
    var avatarURL: String = ""
    var bannerURL: String = ""
    var bannerAssetId: String = ""
    var bannerHeight: Double = 152
    var bannerZoom: Double = 1
    var bannerOffsetX: Double = 0
    var bannerOffsetY: Double = 0
    var bubbleAppearance: NSV3BubbleAppearance = .standard
    var verified: Bool = false

    var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "NS" : String(letters).uppercased()
    }
}

enum NSV3CommunityChannel: String, CaseIterable, Identifiable, Hashable {
    case announcements
    case general
    case help
    case ideas

    var id: String { rawValue }

    var title: String {
        switch self {
        case .announcements: return NSV3CommunityText.s("anuncios", "announcements")
        case .general: return "general"
        case .help: return NSV3CommunityText.s("ayuda", "help")
        case .ideas: return "ideas"
        }
    }

    var isReadOnly: Bool { self == .announcements }

    var icon: String {
        switch self {
        case .announcements: return "megaphone.fill"
        case .general: return "bubble.left.and.bubble.right.fill"
        case .help: return "lifebuoy.fill"
        case .ideas: return "lightbulb.fill"
        }
    }

    var tint: Color {
        switch self {
        case .announcements: return Color(red: 1.0, green: 0.72, blue: 0.34)
        case .general: return Color(red: 0.32, green: 0.72, blue: 1.0)
        case .help: return Color(red: 0.36, green: 0.86, blue: 0.76)
        case .ideas: return Color(red: 0.78, green: 0.56, blue: 1.0)
        }
    }
}

struct NSV3CommunityAttachment: Identifiable, Equatable {
    let id: String
    let kind: String
    let url: String?
    let name: String
    let mime: String
    let bytes: Int
    let width: Int?
    let height: Int?

    var isPhoto: Bool { kind == "photo" }
}

struct NSV3PendingAttachment: Identifiable, Equatable {
    let id: UUID
    let kind: String
    let data: Data
    let fileName: String
    let contentType: String
    let width: Int?
    let height: Int?

    init(
        id: UUID = UUID(),
        kind: String,
        data: Data,
        fileName: String,
        contentType: String,
        width: Int? = nil,
        height: Int? = nil
    ) {
        self.id = id
        self.kind = kind
        self.data = data
        self.fileName = fileName
        self.contentType = contentType
        self.width = width
        self.height = height
    }

    var isPhoto: Bool { kind == "photo" }
    var image: UIImage? { UIImage(data: data) }
}

struct NSV3CommunityMessage: Identifiable, Equatable {
    let id: UUID
    let channel: NSV3CommunityChannel
    let memberID: String
    let time: String
    let text: String
    let fallbackName: String?
    var attachments: [NSV3CommunityAttachment]
    var ideaStatus: String
    var likesCount: Int
    var likedByMe: Bool
    let replyTo: String?

    init(
        id: UUID = UUID(),
        channel: NSV3CommunityChannel,
        memberID: String,
        time: String,
        text: String,
        fallbackName: String? = nil,
        attachments: [NSV3CommunityAttachment] = [],
        ideaStatus: String = "open",
        likesCount: Int = 0,
        likedByMe: Bool = false,
        replyTo: String? = nil
    ) {
        self.id = id
        self.channel = channel
        self.memberID = memberID
        self.time = time
        self.text = text
        self.fallbackName = fallbackName
        self.attachments = attachments
        self.ideaStatus = ideaStatus
        self.likesCount = likesCount
        self.likedByMe = likedByMe
        self.replyTo = replyTo
    }
}

enum NSV3KitCategory: String, CaseIterable, Identifiable, Hashable {
    case all
    case system
    case sound
    case keypad
    case wallpapers

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return NSV3CommunityText.s("Todos", "All")
        case .system: return NSV3CommunityText.s("Sistema", "System")
        case .sound: return NSV3CommunityText.s("Sonido", "Sound")
        case .keypad: return NSV3CommunityText.s("Teclado", "Keypad")
        case .wallpapers: return NSV3CommunityText.s("Fondos", "Wallpapers")
        }
    }
}

struct NSV3KitTool: Identifiable {
    let id: String
    let name: String
    let icon: String
    let category: NSV3KitCategory
    let summary: String
    let requirement: String
    let requiresSystemGroup: Bool
}

struct NSV3KitAvailability {
    let isAvailable: Bool
    let reason: String?

    var label: String {
        isAvailable
            ? NSV3CommunityText.s("Compatible", "Compatible")
            : NSV3CommunityText.s("No compatible", "Not compatible")
    }
}

extension NSV3KitTool {
    func availability(in appState: AppState) -> NSV3KitAvailability {
        let backend = SandboxAccess.backend
        let containerReady: Bool
        switch backend {
        case .kernel:
            containerReady = appState.exploitStatus.isSuccess
        case .badQuery, .worseQuery, .hotd0g:
            containerReady = true
        case .unsupported:
            containerReady = false
        default:
            containerReady = false
        }

        guard containerReady else {
            let reason = NSV3CommunityText.s(
                "Tu iPhone no tiene el acceso de NS V3 activo. Completa el desbloqueo y vuelve a intentarlo.",
                "NS V3 access is not active on your iPhone. Complete the unlock and try again."
            )
            return NSV3KitAvailability(isAvailable: false, reason: reason)
        }

        if requiresSystemGroup, !SandboxAccess.systemGroupWritable {
            let reason = NSV3CommunityText.s(
                "\(backend.displayName) no alcanza el SystemGroup en este iOS. Esta herramienta necesita kernel o worse_query.",
                "\(backend.displayName) cannot reach the SystemGroup on this iOS. This tool needs kernel or worse_query."
            )
            return NSV3KitAvailability(isAvailable: false, reason: reason)
        }

        return NSV3KitAvailability(isAvailable: true, reason: nil)
    }
}

struct NSV3CommunityGuideStep: Identifiable {
    let id: UUID
    let title: String
    let body: String

    init(id: UUID = UUID(), title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}

struct NSV3CommunityGuide: Identifiable {
    let id: String
    let toolID: String
    let icon: String
    let colors: [Color]
    let category: String
    let minutes: Int
    let title: String
    let subtitle: String
    let steps: [NSV3CommunityGuideStep]
}

struct NSV3CommunityFeatured: Identifiable {
    let id: String
    let badge: String
    let title: String
    let desc: String
    let cta: String
    let icon: String
    let colors: [Color]
    let guideID: String?
    let targetSection: NSV3CommunitySection?
}

struct NSV3CommunityProfileRequest: Identifiable, Equatable {
    let id: String
}

@MainActor
final class NSV3CommunityModel: ObservableObject {
    @Published var messages: [NSV3CommunityMessage] = []
    @Published var members: [String: NSV3CommunityMember] = [:]
    @Published var chatChannel: NSV3CommunityChannel = .general
    @Published var chatDraft = ""
    @Published var pendingAttachments: [NSV3PendingAttachment] = []
    @Published var replyTarget: NSV3CommunityMessage?
    @Published var featuredIndex = 0
    @Published var kitCategory: NSV3KitCategory = .all
    @Published var kitSearch = ""
    @Published var completedGuides: Set<String> = []
    @Published var selectedGuide: NSV3CommunityGuide?
    @Published var activeTool: NSV3KitTool?
    @Published var blockedTool: NSV3KitTool?
    @Published var profile: NSV3CommunityProfileRequest?

    @Published var isConnected = false
    @Published var isConnecting = false
    @Published var isSending = false
    @Published var connectionError: String?
    @Published var sendError: String?
    @Published var progressError: String?
    @Published var updatingTutorialIDs: Set<String> = []

    private(set) var ownProfileID: String?
    private var ownProfile: NSV3CommunityRemoteProfile?
    private var isRefreshing = false
    private var isSyncingPresentation = false
    private var lastCacheSignature: String?

    var ownRole: String { ownProfile?.role ?? "member" }
    var ownVerified: Bool { ownProfile?.verified ?? false }
    var ownDisplayName: String { ownProfile?.displayName ?? NSV3CommunityText.s("Miembro NS V3", "NS V3 member") }
    var ownUsername: String { ownProfile?.username ?? "" }
    var ownMessagesCount: Int { ownProfile?.messagesCount ?? 0 }
    var ownGuidesCount: Int { ownProfile?.guidesCount ?? 0 }
    var canWriteReadOnlyChannels: Bool {
        ownRole == "moderator" || ownRole == "founder"
    }

    init() {
        loadCachedBootstrap()
    }

    func messages(for channel: NSV3CommunityChannel) -> [NSV3CommunityMessage] {
        messages.filter { $0.channel == channel }
    }

    func member(_ id: String) -> NSV3CommunityMember? {
        members[id]
    }

    func refresh(session: NSV3Session?, displayName: String, initial: Bool = false) async {
        guard let session else {
            if !isConnected {
                connectionError = NSV3CommunityText.s(
                    "Inicia sesión con tu licencia NS V3 para conectar Comunidad.",
                    "Sign in with your NS V3 license to connect Community."
                )
            }
            return
        }
        guard !isRefreshing, !isSending else { return }
        isRefreshing = true
        if initial || !isConnected {
            isConnecting = true
        }
        defer {
            isRefreshing = false
            isConnecting = false
        }
        do {
            let response = try await NSV3CommunityAPI.bootstrap(session: session, displayName: displayName)
            guard !isSending else { return }
            apply(response)
            saveCachedBootstrap(response)
            isConnected = true
            connectionError = nil
        } catch {
            connectionError = friendlyMessage(error)
        }
    }

    func sendMessage(session: NSV3Session?) async {
        let text = chatDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let attachments = chatChannel == .ideas ? [] : pendingAttachments
        guard (!text.isEmpty || !attachments.isEmpty), !isSending else { return }
        if chatChannel.isReadOnly && !canWriteReadOnlyChannels { return }
        guard let session else {
            sendError = NSV3CommunityText.s(
                "Inicia sesión con tu licencia NS V3 para enviar mensajes.",
                "Sign in with your NS V3 license to send messages."
            )
            return
        }
        let channel = chatChannel
        let replyTo = channel == .help ? replyTarget?.id.uuidString : nil
        var temporaryID: UUID?
        isSending = true
        sendError = nil
        defer { isSending = false }
        do {
            var uploaded: [[String: Any]] = []
            for attachment in attachments {
                let ticket = try await NSV3CommunityAPI.uploadChatAttachment(
                    session: session,
                    kind: attachment.kind,
                    fileName: attachment.fileName,
                    contentType: attachment.contentType,
                    bytes: attachment.data,
                    width: attachment.width,
                    height: attachment.height
                )
                uploaded.append(ticket)
            }
            let optimisticID = UUID()
            temporaryID = optimisticID
            let optimisticAttachments = attachments.map { attachment in
                NSV3CommunityAttachment(
                    id: attachment.id.uuidString,
                    kind: attachment.kind,
                    url: nil,
                    name: attachment.fileName,
                    mime: attachment.contentType,
                    bytes: attachment.data.count,
                    width: attachment.width,
                    height: attachment.height
                )
            }
            messages.append(
                NSV3CommunityMessage(
                    id: optimisticID,
                    channel: channel,
                    memberID: "me",
                    time: NSV3CommunityText.s("Ahora", "Now"),
                    text: text,
                    attachments: optimisticAttachments,
                    replyTo: replyTo
                )
            )
            if chatChannel == channel {
                chatDraft = ""
            }
            let response = try await NSV3CommunityAPI.sendMessage(
                session: session,
                channelID: channel.rawValue,
                message: text,
                clientNonce: UUID().uuidString.lowercased(),
                attachments: uploaded,
                replyTo: replyTo
            )
            let mapped = mapMessage(response.message)
            messages.removeAll { $0.id == optimisticID }
            if !messages.contains(where: { $0.id == mapped.id }) {
                messages.append(mapped)
            }
            pendingAttachments = []
            replyTarget = nil
            isConnected = true
            connectionError = nil
        } catch {
            if let temporaryID {
                messages.removeAll { $0.id == temporaryID }
            }
            if chatChannel == channel,
               chatDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                chatDraft = text
            }
            sendError = friendlyMessage(error)
        }
    }

    func toggleIdeaLike(messageID: UUID, session: NSV3Session?) async {
        guard let session, let index = messages.firstIndex(where: { $0.id == messageID }) else { return }
        do {
            let response = try await NSV3CommunityAPI.toggleIdeaLike(
                session: session,
                messageID: messageID.uuidString
            )
            guard index < messages.count, messages[index].id == messageID else { return }
            messages[index].likedByMe = response.liked
            messages[index].likesCount = response.likesCount
        } catch {
            sendError = friendlyMessage(error)
        }
    }

    func setIdeaStatus(messageID: UUID, status: String, session: NSV3Session?) async {
        guard let session, let index = messages.firstIndex(where: { $0.id == messageID }) else { return }
        do {
            let response = try await NSV3CommunityAPI.setIdeaStatus(
                session: session,
                messageID: messageID.uuidString,
                status: status
            )
            guard index < messages.count, messages[index].id == messageID else { return }
            messages[index].ideaStatus = response.status
        } catch {
            sendError = friendlyMessage(error)
        }
    }

    func updateDisplayName(session: NSV3Session?, displayName: String) async -> String? {
        guard let session else {
            return NSV3CommunityText.s(
                "Inicia sesión para cambiar tu nombre de Comunidad.",
                "Sign in to change your Community name."
            )
        }
        do {
            let response = try await NSV3CommunityAPI.updateProfile(
                session: session,
                displayName: displayName
            )
            ownProfileID = response.profile.id
            ownProfile = response.profile
            persistUsername(response.profile.username)
            members["me"] = makeMember(response.profile, key: "me")
            isConnected = true
            connectionError = nil
            return nil
        } catch {
            return friendlyMessage(error)
        }
    }

    func updateBio(session: NSV3Session?, bio: String) async -> String? {
        guard let session else {
            return NSV3CommunityText.s(
                "Inicia sesión para cambiar tu biografía.",
                "Sign in to change your bio."
            )
        }
        do {
            let response = try await NSV3CommunityAPI.updateProfile(
                session: session,
                bio: bio
            )
            ownProfile = response.profile
            ownProfileID = response.profile.id
            persistUsername(response.profile.username)
            members["me"] = makeMember(response.profile, key: "me")
            isConnected = true
            connectionError = nil
            return nil
        } catch {
            return friendlyMessage(error)
        }
    }

    func updateUsername(session: NSV3Session?, username: String) async -> String? {
        guard let session else {
            return NSV3CommunityText.s(
                "Inicia sesión para cambiar tu @usuario.",
                "Sign in to change your @username."
            )
        }
        do {
            let response = try await NSV3CommunityAPI.updateProfile(
                session: session,
                username: username
            )
            ownProfile = response.profile
            ownProfileID = response.profile.id
            persistUsername(response.profile.username)
            members["me"] = makeMember(response.profile, key: "me")
            isConnected = true
            connectionError = nil
            return nil
        } catch {
            return friendlyMessage(error)
        }
    }

    private func applyOwnProfile(_ profile: NSV3CommunityRemoteProfile) {
        ownProfileID = profile.id
        ownProfile = profile
        persistUsername(profile.username)
        members["me"] = makeMember(profile, key: "me")
        isConnected = true
        connectionError = nil
    }

    private func storedDouble(_ key: String, defaultValue: Double) -> Double {
        guard let value = UserDefaults.standard.object(forKey: key) as? NSNumber else {
            return defaultValue
        }
        return value.doubleValue
    }

    private func storedBool(_ key: String, defaultValue: Bool) -> Bool {
        guard let value = UserDefaults.standard.object(forKey: key) as? NSNumber else {
            return defaultValue
        }
        return value.boolValue
    }

    private func jpegForUpload(_ data: Data?, maxSide: CGFloat, quality: CGFloat = 0.82) -> Data? {
        guard let data, let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, maxSide / longest)
        let target = CGSize(
            width: max(1, image.size.width * scale),
            height: max(1, image.size.height * scale)
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        var compression = quality
        while compression >= 0.40 {
            if let jpeg = rendered.jpegData(compressionQuality: compression), jpeg.count <= 2_000_000 {
                return jpeg
            }
            compression -= 0.08
        }
        return nil
    }

    /// Sincroniza la presentación local con el perfil. Primero sube lo que el
    /// usuario tiene en este dispositivo; los demás miembros lo reciben en el
    /// siguiente bootstrap o sondeo. No borra una imagen remota por el simple
    /// hecho de que este dispositivo aún no la tenga en caché.
    func syncLocalPresentation(session: NSV3Session?) async {
        guard let session, isConnected, ownProfile != nil, !isSyncingPresentation else { return }
        isSyncingPresentation = true
        defer { isSyncingPresentation = false }
        let defaults = UserDefaults.standard

        // Avatar local -> perfil.
        let avatarRevision = defaults.double(forKey: "nsv3.avatarRevision")
        let syncedAvatarRevision = defaults.double(forKey: "nsv3.profileMedia.syncedAvatarRevision")
        if avatarRevision > syncedAvatarRevision + 0.0001,
           let avatar = jpegForUpload(NSV3ProfileStore.avatarData(), maxSide: 512),
           let response = try? await NSV3CommunityAPI.uploadProfileMedia(
               session: session,
               kind: "avatar",
               fileData: avatar,
               contentType: "image/jpeg"
            ) {
            applyOwnProfile(response.profile)
            defaults.set(avatarRevision, forKey: "nsv3.profileMedia.syncedAvatarRevision")
        }

        // Color y acabado de las burbujas.
        if let remote = ownProfile {
            let theme = defaults.string(forKey: "nsv3.community.bubbleTheme") ?? "mint"
            let glass = min(max(storedDouble("nsv3.community.bubbleGlass", defaultValue: 0.56), 0.20), 0.78)
            let glow = storedBool("nsv3.community.bubbleGlow", defaultValue: true)
            let style = defaults.string(forKey: "nsv3.community.bubbleStyle") ?? "glass"
            let remoteTheme = remote.bubbleTheme ?? "mint"
            let remoteGlass = remote.bubbleGlass ?? 0.56
            let remoteGlow = remote.bubbleGlow ?? true
            let remoteStyle = remote.bubbleStyle ?? "glass"
            if remoteTheme != theme || abs(remoteGlass - glass) > 0.001
                || remoteGlow != glow || remoteStyle != style {
                if let response = try? await NSV3CommunityAPI.updateProfile(
                    session: session,
                    bubbleTheme: theme,
                    bubbleGlass: glass,
                    bubbleGlow: glow,
                    bubbleStyle: style
                ) {
                    applyOwnProfile(response.profile)
                }
            }
        }

        // Banner: asset animado o imagen local con su encuadre.
        if let remote = ownProfile {
            let assetID = defaults.string(forKey: "nsv3.profileBanner.assetId") ?? ""
            let height = min(max(storedDouble("nsv3.profileBanner.height", defaultValue: 152), 80), 320)
            let zoom = min(max(storedDouble("nsv3.profileBanner.zoom", defaultValue: 1), 1), 2.6)
            let offsetX = min(max(storedDouble("nsv3.profileBanner.offsetX", defaultValue: 0), -0.8), 0.8)
            let offsetY = min(max(storedDouble("nsv3.profileBanner.offsetY", defaultValue: 0), -0.8), 0.8)
            let remoteHeight = remote.bannerHeight ?? 152
            let remoteZoom = remote.bannerZoom ?? 1
            let remoteOffsetX = remote.bannerOffsetX ?? 0
            let remoteOffsetY = remote.bannerOffsetY ?? 0
            let adjustmentsDiffer = abs(remoteHeight - height) > 0.001
                || abs(remoteZoom - zoom) > 0.001
                || abs(remoteOffsetX - offsetX) > 0.001
                || abs(remoteOffsetY - offsetY) > 0.001
            let localImageData: Data?
            let localImageType: String
            if let animated = NSV3ProfileStore.bannerAnimatedData() {
                localImageData = animated
                localImageType = "image/gif"
            } else if let staticData = NSV3ProfileStore.bannerData() {
                localImageData = staticData
                localImageType = "image/jpeg"
            } else {
                localImageData = nil
                localImageType = "image/jpeg"
            }
            let bannerRevision = defaults.double(forKey: "nsv3.bannerRevision")
            let syncedRevision = defaults.double(forKey: "nsv3.profileBanner.syncedRevision")
            let userCleared = defaults.bool(forKey: "nsv3.profileBanner.userCleared")

            if !assetID.isEmpty {
                if remote.bannerAssetId != assetID || remote.bannerURL != nil || adjustmentsDiffer {
                    if let response = try? await NSV3CommunityAPI.updateProfile(
                        session: session,
                        bannerAssetId: assetID,
                        bannerHeight: height,
                        bannerZoom: zoom,
                        bannerOffsetX: offsetX,
                        bannerOffsetY: offsetY
                    ) {
                        applyOwnProfile(response.profile)
                    }
                }
            } else if let rawLocalImage = localImageData {
                if remote.bannerURL == nil || remote.bannerAssetId != nil || bannerRevision > syncedRevision + 0.0001 {
                    let localImage = localImageType == "image/gif"
                        ? rawLocalImage
                        : jpegForUpload(rawLocalImage, maxSide: 1400, quality: 0.80)
                    if let localImage,
                       let response = try? await NSV3CommunityAPI.uploadProfileMedia(
                        session: session,
                        kind: "banner",
                        fileData: localImage,
                        contentType: localImageType,
                        bannerHeight: height,
                        bannerZoom: zoom,
                        bannerOffsetX: offsetX,
                        bannerOffsetY: offsetY
                    ) {
                        applyOwnProfile(response.profile)
                        defaults.set(bannerRevision, forKey: "nsv3.profileBanner.syncedRevision")
                    }
                } else if adjustmentsDiffer {
                    if let response = try? await NSV3CommunityAPI.updateProfile(
                        session: session,
                        bannerHeight: height,
                        bannerZoom: zoom,
                        bannerOffsetX: offsetX,
                        bannerOffsetY: offsetY
                    ) {
                        applyOwnProfile(response.profile)
                    }
                }
            } else if userCleared {
                if remote.bannerURL != nil || remote.bannerAssetId != nil {
                    if let response = try? await NSV3CommunityAPI.updateProfile(
                        session: session,
                        clearBanner: true,
                        bannerHeight: height,
                        bannerZoom: zoom,
                        bannerOffsetX: offsetX,
                        bannerOffsetY: offsetY
                    ) {
                        applyOwnProfile(response.profile)
                        defaults.set(false, forKey: "nsv3.profileBanner.userCleared")
                    }
                } else {
                    defaults.set(false, forKey: "nsv3.profileBanner.userCleared")
                }
            }
        }
    }

    func updateRole(
        session: NSV3Session?,
        profileID: String,
        role: String
    ) async -> String? {
        guard let session else {
            return NSV3CommunityText.s(
                "Inicia sesión para asignar roles.",
                "Sign in to assign roles."
            )
        }
        do {
            let response = try await NSV3CommunityAPI.setRole(
                session: session,
                profileID: profileID,
                role: role
            )
            let key = profileID == ownProfileID ? "me" : profileID
            members[key] = makeMember(response.profile, key: key)
            if profileID == ownProfileID {
                ownProfile = response.profile
            }
            isConnected = true
            connectionError = nil
            return nil
        } catch {
            return friendlyMessage(error)
        }
    }

    func setTutorial(_ id: String, completed: Bool, session: NSV3Session?) async {
        guard let session else {
            progressError = NSV3CommunityText.s(
                "Inicia sesión con tu licencia NS V3 para guardar el progreso.",
                "Sign in with your NS V3 license to save progress."
            )
            return
        }
        guard !updatingTutorialIDs.contains(id) else { return }
        var updating = updatingTutorialIDs
        updating.insert(id)
        updatingTutorialIDs = updating
        progressError = nil
        defer {
            var remaining = updatingTutorialIDs
            remaining.remove(id)
            updatingTutorialIDs = remaining
        }
        do {
            let response = try await NSV3CommunityAPI.completeTutorial(
                session: session,
                tutorialID: id,
                completed: completed
            )
            completedGuides = Set(response.progress.map { $0.tutorialId })
            ownProfile = response.profile
            let key = response.profile.id == ownProfileID ? "me" : response.profile.id
            members[key] = makeMember(response.profile, key: key)
            isConnected = true
            connectionError = nil
        } catch {
            progressError = friendlyMessage(error)
        }
    }

    private func apply(_ response: NSV3CommunityBootstrapResponse) {
        ownProfileID = response.profile.id
        ownProfile = response.profile
        persistUsername(response.profile.username)
        var mappedMembers: [String: NSV3CommunityMember] = [:]
        for remote in response.profiles {
            let key = remote.id == response.profile.id ? "me" : remote.id
            mappedMembers[key] = makeMember(remote, key: key)
        }
        mappedMembers["me"] = makeMember(response.profile, key: "me")
        members = mappedMembers
        messages = response.messages.map { mapMessage($0) }
        completedGuides = Set(response.progress.map { $0.tutorialId })
    }

    private func mapMessage(_ remote: NSV3CommunityRemoteMessage) -> NSV3CommunityMessage {
        let memberID: String
        if let authorID = remote.authorId {
            memberID = authorID == ownProfileID ? "me" : authorID
        } else {
            memberID = "system"
        }
        return NSV3CommunityMessage(
            id: UUID(uuidString: remote.id) ?? UUID(),
            channel: NSV3CommunityChannel(rawValue: remote.channelId) ?? .general,
            memberID: memberID,
            time: timeLabel(remote.createdAt),
            text: remote.body,
            fallbackName: remote.authorName,
            attachments: (remote.attachments ?? []).map { attachment in
                NSV3CommunityAttachment(
                    id: attachment.id,
                    kind: attachment.kind,
                    url: attachment.url,
                    name: attachment.name,
                    mime: attachment.mime,
                    bytes: attachment.bytes,
                    width: attachment.width,
                    height: attachment.height
                )
            },
            ideaStatus: remote.ideaStatus ?? "open",
            likesCount: remote.likesCount ?? 0,
            likedByMe: remote.likedByMe ?? false,
            replyTo: remote.replyTo
        )
    }

    private func makeMember(_ remote: NSV3CommunityRemoteProfile, key: String) -> NSV3CommunityMember {
        let defaultBio = NSV3CommunityText.s(
            "Miembro de la comunidad NS V3.",
            "NS V3 community member."
        )
        return NSV3CommunityMember(
            id: key,
            name: remote.displayName,
            role: roleLabel(remote.role),
            bio: remote.bio.isEmpty ? defaultBio : remote.bio,
            tint: tintFor(remote.id),
            messages: remote.messagesCount,
            guides: remote.guidesCount,
            achievements: 0,
            joined: joinedLabel(remote.createdAt),
            rawRole: remote.role,
            username: remote.username ?? "",
            avatarURL: remote.avatarURL ?? "",
            bannerURL: remote.bannerURL ?? "",
            bannerAssetId: remote.bannerAssetId ?? "",
            bannerHeight: remote.bannerHeight ?? 152,
            bannerZoom: remote.bannerZoom ?? 1,
            bannerOffsetX: remote.bannerOffsetX ?? 0,
            bannerOffsetY: remote.bannerOffsetY ?? 0,
            bubbleAppearance: NSV3BubbleAppearance(
                theme: NSV3BubbleTheme(rawValue: remote.bubbleTheme ?? "") ?? .mint,
                glass: remote.bubbleGlass ?? 0.56,
                glowing: remote.bubbleGlow ?? true,
                style: NSV3BubbleStyle(rawValue: remote.bubbleStyle ?? "") ?? .glass
            ),
            verified: remote.verified ?? false
        )
    }

    private func persistUsername(_ username: String?) {
        UserDefaults.standard.set(username ?? "", forKey: "nsv3.username")
    }

    private func roleLabel(_ role: String) -> String {
        switch role {
        case "founder": return "Dev"
        case "moderator": return "Admin"
        default: return NSV3CommunityText.s("Miembro", "Member")
        }
    }

    private func tintFor(_ id: String) -> Color {
        let palette: [Color] = [
            Color(red: 0.66, green: 0.49, blue: 1.0),
            Color(red: 0.30, green: 0.67, blue: 0.98),
            Color(red: 0.97, green: 0.48, blue: 0.78),
            Color(red: 1.00, green: 0.64, blue: 0.35),
            NSV3Theme.activeGreen,
            Color(red: 0.25, green: 0.78, blue: 0.92)
        ]
        var hash: UInt64 = 1469598103934665603
        for byte in id.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return palette[Int(hash % UInt64(palette.count))]
    }

    private func parseRemoteDate(_ value: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: value) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }

    private func timeLabel(_ value: String) -> String {
        guard let date = parseRemoteDate(value) else { return "" }
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = .current
        if calendar.isDateInToday(date) {
            formatter.dateFormat = "HH:mm"
        } else if calendar.isDate(date, equalTo: Date(), toGranularity: .year) {
            formatter.dateFormat = "dd MMM HH:mm"
        } else {
            formatter.dateFormat = "dd MMM yy HH:mm"
        }
        return formatter.string(from: date)
    }

    private func joinedLabel(_ value: String) -> String {
        guard let date = parseRemoteDate(value) else {
            return NSV3CommunityText.s("Miembro de NS V3", "NS V3 member")
        }
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return NSV3CommunityText.s("Miembro desde ", "Member since ") + formatter.string(from: date)
    }

    private func cacheFileURL() -> URL? {
        guard let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        let directory = base.appendingPathComponent("NSV3Community", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory.appendingPathComponent("bootstrap-cache.json")
    }

    private func cacheSignature(for response: NSV3CommunityBootstrapResponse) -> String {
        let lastMessage = response.messages.last
        let lastProgress = response.progress.last
        let mediaSignature = response.profiles.reduce(into: [String]()) { result, profile in
            result.append([
                profile.id,
                profile.avatarURL ?? "",
                profile.bannerURL ?? "",
                profile.bannerAssetId ?? "",
                profile.bubbleTheme ?? "",
                String(profile.bubbleGlass ?? 0)
            ].joined(separator: ":"))
        }.joined(separator: ";")
        var parts: [String] = [
            response.profile.id,
            response.profile.displayName,
            response.profile.username ?? "",
            String(response.profile.messagesCount),
            String(response.profile.guidesCount),
            String(response.messages.count),
            lastMessage?.id ?? "",
            String(response.progress.count),
            lastProgress?.tutorialId ?? "",
            String(response.profiles.count),
            response.profiles.compactMap { $0.username }.joined(separator: ","),
            response.profile.avatarURL ?? "",
            response.profile.bannerURL ?? "",
            response.profile.bannerAssetId ?? "",
            response.profile.bubbleTheme ?? ""
        ]
        parts.append(mediaSignature)
        return parts.joined(separator: "|")
    }

    private func loadCachedBootstrap() {
        guard let url = cacheFileURL(),
              let data = try? Data(contentsOf: url),
              let response = try? JSONDecoder().decode(
                  NSV3CommunityBootstrapResponse.self,
                  from: data
              ) else { return }
        apply(response)
        lastCacheSignature = cacheSignature(for: response)
    }

    private func saveCachedBootstrap(_ response: NSV3CommunityBootstrapResponse) {
        let signature = cacheSignature(for: response)
        guard signature != lastCacheSignature,
              let url = cacheFileURL(),
              let data = try? JSONEncoder().encode(response) else { return }
        if (try? data.write(to: url, options: .atomic)) != nil {
            lastCacheSignature = signature
        }
    }

    private func friendlyMessage(_ error: Error) -> String {
        if let apiError = error as? NSV3CommunityAPIError {
            return apiError.message
        }
        return NSV3CommunityText.s(
            "No se pudo conectar con Comunidad. Inténtalo de nuevo.",
            "Could not connect to Community. Please try again."
        )
    }
}

// MARK: - Preview data
enum NSV3CommunityDemo {
    static let members: [NSV3CommunityMember] = [
        NSV3CommunityMember(
            id: "me",
            name: "Jhona",
            role: "Dev",
            bio: NSV3CommunityText.s("Construyendo NS V3 y escuchando a la comunidad.", "Building NS V3 and listening to the community."),
            tint: NSV3Theme.activeGreen,
            messages: 128,
            guides: 5,
            achievements: 7,
            joined: NSV3CommunityText.s("Miembro desde dic 2026", "Member since Dec 2026")
        ),
        NSV3CommunityMember(
            id: "nova",
            name: "Nova",
            role: "Admin",
            bio: NSV3CommunityText.s("Ayuda, guías y buen ambiente por aquí.", "Help, guides and good vibes around here."),
            tint: Color(red: 0.66, green: 0.49, blue: 1.0),
            messages: 64,
            guides: 7,
            achievements: 7,
            joined: NSV3CommunityText.s("Miembro desde nov 2026", "Member since Nov 2026")
        ),
        NSV3CommunityMember(
            id: "kairo",
            name: "Kairo",
            role: NSV3CommunityText.s("Miembro", "Member"),
            bio: NSV3CommunityText.s("Me gusta probar cada novedad antes que nadie.", "I like trying every new thing first."),
            tint: Color(red: 0.30, green: 0.67, blue: 0.98),
            messages: 31,
            guides: 3,
            achievements: 4,
            joined: NSV3CommunityText.s("Miembro desde dic 2026", "Member since Dec 2026")
        ),
        NSV3CommunityMember(
            id: "luna",
            name: "Luna",
            role: NSV3CommunityText.s("Miembro", "Member"),
            bio: NSV3CommunityText.s("Fondos bonitos y música de fondo.", "Pretty wallpapers and background music."),
            tint: Color(red: 0.97, green: 0.48, blue: 0.78),
            messages: 18,
            guides: 2,
            achievements: 3,
            joined: NSV3CommunityText.s("Miembro desde dic 2026", "Member since Dec 2026")
        ),
        NSV3CommunityMember(
            id: "dex",
            name: "Dex",
            role: NSV3CommunityText.s("Miembro", "Member"),
            bio: NSV3CommunityText.s("Aprendiendo a personalizar mi iPhone.", "Learning to customize my iPhone."),
            tint: Color(red: 1.0, green: 0.64, blue: 0.35),
            messages: 12,
            guides: 1,
            achievements: 2,
            joined: NSV3CommunityText.s("Miembro desde dic 2026", "Member since Dec 2026")
        )
    ]

    static let tools: [NSV3KitTool] = [
        NSV3KitTool(
            id: "keypad",
            name: "Keypad Theme",
            icon: "circle.grid.3x3.fill",
            category: .keypad,
            summary: NSV3CommunityText.s("Cambia las imágenes del teclado de la app Teléfono por un tema propio.", "Replace the Phone app keypad images with your own theme."),
            requirement: NSV3CommunityText.s("Acceso al contenedor de la app Teléfono.", "Access to the Phone app container."),
            requiresSystemGroup: false
        ),
        NSV3KitTool(
            id: "appaudio",
            name: "App Audio Library",
            icon: "waveform",
            category: .sound,
            summary: NSV3CommunityText.s("Inspecciona, reproduce, reemplaza o añade sonidos en Library/Sounds de una app.", "Inspect, preview, replace or add custom sounds in an app's Library/Sounds."),
            requirement: NSV3CommunityText.s("Acceso al contenedor de la app. Formatos .caf, .wav, .aiff, .m4a y .mp3.", "Access to the app container. Formats .caf, .wav, .aiff, .m4a and .mp3."),
            requiresSystemGroup: false
        ),
        NSV3KitTool(
            id: "notifications",
            name: "Notification Sounds",
            icon: "bell.fill",
            category: .sound,
            summary: NSV3CommunityText.s("Cambia el sonido de notificación de una app por un audio propio.", "Replace an app notification sound with your own audio."),
            requirement: NSV3CommunityText.s("Acceso al contenedor de la app. Se guarda una copia del original.", "Access to the app container. A backup of the original is saved."),
            requiresSystemGroup: false
        ),
        NSV3KitTool(
            id: "mobilegestalt",
            name: "MobileGestalt",
            icon: "cpu",
            category: .system,
            summary: NSV3CommunityText.s("Ajustes del sistema: pantalla, cámara, audio, salud, iPad, inteligencia y avanzado.", "System settings: display, camera, audio, health, iPad, intelligence and advanced."),
            requirement: NSV3CommunityText.s("Kernel en iOS 17.0–18.7.1, o worse_query desde iOS 26.6.2 con App Group.", "Kernel on iOS 17.0–18.7.1, or worse_query from iOS 26.6.2 with an App Group."),
            requiresSystemGroup: true
        ),
        NSV3KitTool(
            id: "wallpapers",
            name: "Wallpapers & Themes",
            icon: "photo.fill",
            category: .wallpapers,
            summary: NSV3CommunityText.s("Añade fondos .tendies a PosterBoard y elige uno como fondo del sistema.", "Add .tendies wallpapers to PosterBoard and set one as your system wallpaper."),
            requirement: NSV3CommunityText.s("iOS 16 o posterior y acceso al almacén PosterBoard.", "iOS 16 or later and access to the PosterBoard store."),
            requiresSystemGroup: false
        ),
        NSV3KitTool(
            id: "launchartwork",
            name: "Launch Artwork",
            icon: "rectangle.on.rectangle",
            category: .wallpapers,
            summary: NSV3CommunityText.s("Sustituye la imagen de inicio de una app por una foto propia.", "Replace an app's launch snapshot with your own photo."),
            requirement: NSV3CommunityText.s("Acceso al contenedor de SpringBoard. Se crea una copia automática.", "Access to the SpringBoard container. An automatic backup is created."),
            requiresSystemGroup: false
        ),
        NSV3KitTool(
            id: "region",
            name: NSV3CommunityText.s("Región & Siri AI", "Region & Siri AI"),
            icon: "globe",
            category: .system,
            summary: NSV3CommunityText.s("Cambia región, modelo regulatorio y perfiles de Siri AI / Apple Intelligence.", "Change region, regulatory model and Siri AI / Apple Intelligence profiles."),
            requirement: NSV3CommunityText.s("Kernel o worse_query con acceso al SystemGroup.", "Kernel or worse_query with SystemGroup access."),
            requiresSystemGroup: true
        ),
        NSV3KitTool(
            id: "supervised",
            name: "Supervised Mode",
            icon: "lock.shield.fill",
            category: .system,
            summary: NSV3CommunityText.s("Activa o desactiva la supervisión y limpia restos falsos de supervisión.", "Enable or disable supervision and clear fake supervision residue."),
            requirement: NSV3CommunityText.s("Acceso al SystemGroup de ConfigurationProfiles. Nunca debe usarse con MDM real.", "Access to the ConfigurationProfiles SystemGroup. Never use it with real MDM."),
            requiresSystemGroup: true
        ),
        NSV3KitTool(
            id: "lockscreen",
            name: NSV3CommunityText.s("Lock Screen Text", "Lock Screen Text"),
            icon: "textformat",
            category: .system,
            summary: NSV3CommunityText.s("Escribe un texto personalizado al pie de la pantalla de bloqueo y un Asset Tag.", "Write custom text at the bottom of the lock screen and an Asset Tag."),
            requirement: NSV3CommunityText.s("Escritura en SharedDeviceConfiguration.plist, dentro de ConfigurationProfiles.", "Write access to SharedDeviceConfiguration.plist inside ConfigurationProfiles."),
            requiresSystemGroup: true
        )
    ]

    static let guides: [NSV3CommunityGuide] = [
        NSV3CommunityGuide(
            id: "keypad",
            toolID: "keypad",
            icon: "circle.grid.3x3.fill",
            colors: [Color(red: 0.22, green: 0.85, blue: 0.66), Color(red: 0.15, green: 0.40, blue: 1.0)],
            category: NSV3CommunityText.s("Teclado", "Keypad"),
            minutes: 3,
            title: NSV3CommunityText.s("Dale estilo a tu teclado", "Style your keypad"),
            subtitle: NSV3CommunityText.s("Cambia las teclas de la app Teléfono con Keypad Theme.", "Change the Phone app keys with Keypad Theme."),
            steps: [
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Abre Kit", "Open Kit"), body: NSV3CommunityText.s("Toca Comunidad, entra en Kit y busca Keypad Theme.", "Tap Community, open Kit and find Keypad Theme.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Elige un estilo", "Pick a style"), body: NSV3CommunityText.s("Abre la herramienta, selecciona tus imágenes y pulsa Aplicar.", "Open the tool, select your images and tap Apply.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Míralo en Teléfono", "See it in Phone"), body: NSV3CommunityText.s("Abre la app Teléfono y cambia de apariencia una vez para actualizar las teclas.", "Open the Phone app and switch its appearance once so the keys refresh."))
            ]
        ),
        NSV3CommunityGuide(
            id: "sounds",
            toolID: "appaudio",
            icon: "waveform",
            colors: [Color(red: 1.0, green: 0.67, blue: 0.35), Color(red: 1.0, green: 0.36, blue: 0.66)],
            category: NSV3CommunityText.s("Sonido", "Sound"),
            minutes: 4,
            title: NSV3CommunityText.s("Sonidos propios para tus apps", "Your own app sounds"),
            subtitle: NSV3CommunityText.s("Usa App Audio Library para añadir o reemplazar sonidos.", "Use App Audio Library to add or replace sounds."),
            steps: [
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Elige la app", "Pick the app"), body: NSV3CommunityText.s("En Kit → App Audio Library selecciona la app cuyo sonido quieres cambiar.", "In Kit → App Audio Library select the app whose sound you want to change.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Añade o reemplaza", "Add or replace"), body: NSV3CommunityText.s("Puedes añadir un sonido nuevo o reemplazar uno existente. Formatos .caf, .wav, .aiff, .m4a o .mp3.", "You can add a new sound or replace an existing one. Formats .caf, .wav, .aiff, .m4a or .mp3.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Guarda la copia", "Keep the backup"), body: NSV3CommunityText.s("Antes de escribir se guarda el original; puedes restaurarlo desde la misma ficha.", "The original is backed up before writing; you can restore it from the same sheet."))
            ]
        ),
        NSV3CommunityGuide(
            id: "wallpapers",
            toolID: "wallpapers",
            icon: "photo.fill",
            colors: [Color(red: 0.32, green: 0.84, blue: 1.0), Color(red: 0.48, green: 0.40, blue: 1.0)],
            category: NSV3CommunityText.s("Fondos", "Wallpapers"),
            minutes: 2,
            title: NSV3CommunityText.s("Fondos que sí puedes usar", "Wallpapers you can really use"),
            subtitle: NSV3CommunityText.s("Instala un fondo .tendies desde Kit y aplícalo en Ajustes.", "Install a .tendies wallpaper from Kit and apply it in Settings."),
            steps: [
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Abre Wallpapers", "Open Wallpapers"), body: NSV3CommunityText.s("Entra en Kit y abre Wallpapers & Themes.", "Open Kit and tap Wallpapers & Themes.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Elige y aplica", "Choose and apply"), body: NSV3CommunityText.s("Selecciona uno de los fondos y pulsa Aplicar. Se guarda una copia del estado anterior.", "Select one of the wallpapers and press Apply. A copy of the previous state is saved.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Actívalo en iOS", "Set it in iOS"), body: NSV3CommunityText.s("Si no aparece solo, ve a Ajustes → Fondo de pantalla → Añadir fondo y elige la colección.", "If it does not appear by itself, go to Settings → Wallpaper → Add New Wallpaper and pick the collection."))
            ]
        ),
        NSV3CommunityGuide(
            id: "gestalt",
            toolID: "mobilegestalt",
            icon: "cpu",
            colors: [Color(red: 0.55, green: 0.54, blue: 1.0), Color(red: 0.27, green: 0.35, blue: 1.0)],
            category: NSV3CommunityText.s("Sistema", "System"),
            minutes: 2,
            title: NSV3CommunityText.s("MobileGestalt y tu iOS", "MobileGestalt and your iOS"),
            subtitle: NSV3CommunityText.s("Por qué algunas mejoras aparecen bloqueadas en tu iPhone.", "Why some improvements are locked on your iPhone."),
            steps: [
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Mira el estado", "Check the status"), body: NSV3CommunityText.s("Abre Kit y toca MobileGestalt. La ficha te dice si tu iPhone puede usar la herramienta.", "Open Kit and tap MobileGestalt. The sheet tells you whether your iPhone can use the tool.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("Entiende el requisito", "Understand the requirement"), body: NSV3CommunityText.s("MobileGestalt necesita kernel o worse_query. hotd0g en iOS 18.7.10 solo llega a contenedores de apps.", "MobileGestalt needs kernel or worse_query. hotd0g on iOS 18.7.10 only reaches app containers.")),
                NSV3CommunityGuideStep(title: NSV3CommunityText.s("No fuerces nada", "Do not force it"), body: NSV3CommunityText.s("Si no es compatible, el botón de aplicar queda bloqueado. Así se evita un fallo que no se puede completar.", "If it is not compatible, the apply button stays locked. That avoids an operation that cannot complete."))
            ]
        )
    ]

    static let featured: [NSV3CommunityFeatured] = [
        NSV3CommunityFeatured(
            id: "featured-keypad",
            badge: NSV3CommunityText.s("NUEVO TUTORIAL", "NEW TUTORIAL"),
            title: NSV3CommunityText.s("Dale estilo a tu teclado", "Style your keypad"),
            desc: NSV3CommunityText.s("Aprende a usar Keypad Theme en tres pasos sencillos.", "Learn to use Keypad Theme in three simple steps."),
            cta: NSV3CommunityText.s("Abrir guía", "Open guide"),
            icon: "circle.grid.3x3.fill",
            colors: [Color(red: 0.09, green: 0.79, blue: 0.65), Color(red: 0.18, green: 0.41, blue: 1.0), Color(red: 0.55, green: 0.30, blue: 1.0)],
            guideID: "keypad",
            targetSection: nil
        ),
        NSV3CommunityFeatured(
            id: "featured-chat",
            badge: NSV3CommunityText.s("EN VIVO", "LIVE"),
            title: NSV3CommunityText.s("La comunidad está conversando", "The community is talking"),
            desc: NSV3CommunityText.s("Entra a #general y conversa con los miembros de NS V3.", "Open #general and talk with NS V3 members."),
            cta: NSV3CommunityText.s("Entrar al chat", "Open chat"),
            icon: "bubble.left.and.bubble.right.fill",
            colors: [Color(red: 0.43, green: 0.29, blue: 1.0), Color(red: 0.77, green: 0.30, blue: 1.0), Color(red: 1.0, green: 0.37, blue: 0.62)],
            guideID: nil,
            targetSection: .chat
        )
    ]

    static let initialMessages: [NSV3CommunityMessage] = [
        NSV3CommunityMessage(channel: .announcements, memberID: "me", time: "09:10", text: NSV3CommunityText.s("Bienvenidos a la Comunidad de NS V3. Aquí publicaremos versiones, novedades y tutoriales.", "Welcome to the NS V3 Community. We will post releases, news and tutorials here.")),
        NSV3CommunityMessage(channel: .announcements, memberID: "nova", time: NSV3CommunityText.s("Ayer", "Yesterday"), text: NSV3CommunityText.s("El tutorial de sonidos personalizados ya está disponible en Guías.", "The custom sounds tutorial is now available in Guides.")),
        NSV3CommunityMessage(channel: .general, memberID: "kairo", time: "10:12", text: NSV3CommunityText.s("¿Ya probasteis el nuevo Kit? Me gusta que las herramientas bloqueadas expliquen el motivo.", "Have you tried the new Kit yet? I like that blocked tools explain why.")),
        NSV3CommunityMessage(channel: .general, memberID: "luna", time: "10:14", text: NSV3CommunityText.s("Sí. En mi iOS 18.7.10 MobileGestalt sale bloqueado, pero sonidos y fondos funcionan.", "Yes. On my iOS 18.7.10 MobileGestalt is blocked, but sounds and wallpapers work.")),
        NSV3CommunityMessage(channel: .general, memberID: "nova", time: "10:15", text: NSV3CommunityText.s("Eso es justo lo que queremos: nada de botones que prometan algo que el iPhone no puede hacer.", "That is exactly the point: no buttons promising something the iPhone cannot do.")),
        NSV3CommunityMessage(channel: .general, memberID: "me", time: "10:18", text: NSV3CommunityText.s("En la próxima entrega añadimos más guías y pulimos el menú.", "In the next drop we will add more guides and polish the menu.")),
        NSV3CommunityMessage(channel: .help, memberID: "dex", time: "11:02", text: NSV3CommunityText.s("¿Cómo cambio el sonido de notificación de una app? No encuentro Library/Sounds.", "How do I change an app's notification sound? I cannot find Library/Sounds.")),
        NSV3CommunityMessage(channel: .help, memberID: "nova", time: "11:05", text: NSV3CommunityText.s("Entra en Kit → App Audio Library y elige la app. Si el sonido no aparece, pulsa Añadir sonido.", "Open Kit → App Audio Library and pick the app. If the sound does not appear, tap Add sound.")),
        NSV3CommunityMessage(channel: .help, memberID: "dex", time: "11:06", text: NSV3CommunityText.s("Encontrado. Muchas gracias.", "Found it. Thanks a lot.")),
        NSV3CommunityMessage(channel: .ideas, memberID: "luna", time: "12:20", text: NSV3CommunityText.s("Estaría bien poder ver capturas dentro de los tutoriales.", "It would be nice to see screenshots inside the tutorials.")),
        NSV3CommunityMessage(channel: .ideas, memberID: "kairo", time: "12:22", text: NSV3CommunityText.s("Y un perfil público con los tutoriales completados.", "And a public profile showing completed tutorials.")),
        NSV3CommunityMessage(channel: .ideas, memberID: "nova", time: "12:25", text: NSV3CommunityText.s("Apuntado para la siguiente ronda de ideas.", "Noted for the next round of ideas."))
    ]

    static func member(_ id: String) -> NSV3CommunityMember? {
        members.first { $0.id == id }
    }

    static func tool(_ id: String) -> NSV3KitTool? {
        tools.first { $0.id == id }
    }

    static func guide(_ id: String) -> NSV3CommunityGuide? {
        guides.first { $0.id == id }
    }
}

// MARK: - Small shared pieces
struct NSV3CommunityBadge: View {
    let text: String
    let tint: Color
    var dot: Bool = true

    var body: some View {
        HStack(spacing: 4) {
            if dot {
                Circle()
                    .fill(tint)
                    .frame(width: 5, height: 5)
            }
            Text(text)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Capsule().fill(tint.opacity(0.13)))
        .overlay(Capsule().strokeBorder(tint.opacity(0.26), lineWidth: 0.7))
    }
}

enum NSV3CommunityImageCache {
    static let cache = NSCache<NSString, UIImage>()
}

struct NSV3CommunityAvatar: View {
    let memberID: String
    let size: CGFloat
    var member: NSV3CommunityMember? = nil
    @State private var remoteImage: UIImage?

    private var remoteURLString: String {
        member?.avatarURL ?? ""
    }

    private func remoteAvatar(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Color.white.opacity(0.34), lineWidth: 0.8))
    }

    var body: some View {
        Group {
            if memberID == "me" {
                if NSV3ProfileStore.avatarData() != nil || remoteImage == nil {
                    NSV3ProfileAvatar(size: size)
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.38), lineWidth: 0.8))
                } else if let remoteImage {
                    remoteAvatar(remoteImage)
                }
            } else if let remoteImage {
                remoteAvatar(remoteImage)
            } else if let resolved = member ?? NSV3CommunityDemo.member(memberID) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [resolved.tint.opacity(0.95), resolved.tint.opacity(0.50)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text(resolved.initials)
                        .font(.system(size: max(9, size * 0.34), weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: size, height: size)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.28), lineWidth: 0.7))
            } else {
                ZStack {
                    Circle().fill(Color.white.opacity(0.12))
                    Text("NS")
                        .font(.system(size: max(9, size * 0.30), weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: size, height: size)
            }
        }
        .task(id: remoteURLString) {
            remoteImage = nil
            guard let url = URL(string: remoteURLString) else { return }
            if let cached = NSV3CommunityImageCache.cache.object(forKey: remoteURLString as NSString) {
                remoteImage = cached
                return
            }
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            request.cachePolicy = .returnCacheDataElseLoad
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let image = UIImage(data: data) else { return }
            NSV3CommunityImageCache.cache.setObject(image, forKey: remoteURLString as NSString)
            remoteImage = image
        }
    }
}

struct NSV3CommunityLabel: View {
    let title: String
    let trailing: String

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.35)
                .foregroundStyle(.white.opacity(0.50))
            Spacer(minLength: 4)
            Text(trailing)
                .font(.system(size: 9.5, weight: .semibold))
                .tracking(1.05)
                .foregroundStyle(.white.opacity(0.36))
        }
        .padding(.horizontal, 3)
        .padding(.top, 3)
    }
}

struct NSV3CommunityPageHeader: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    var onOpenProfile: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                if !eyebrow.isEmpty {
                    Text(eyebrow)
                        .font(.system(size: 9.5, weight: .semibold))
                        .tracking(1.25)
                        .foregroundStyle(.white.opacity(0.48))
                }
                Text(title)
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.56))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            if let onOpenProfile {
                Button(action: onOpenProfile) {
                    NSV3ProfileAvatar(size: 42)
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.44), lineWidth: 1))
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel(NSV3CommunityText.s("Abrir mi perfil", "Open my profile"))
            } else {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(tint.opacity(0.10))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(tint.opacity(0.18), lineWidth: 0.8)
                    )
            }
        }
    }
}

// MARK: - Community root
struct NSV3CommunityView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("nsv3.animations") private var animations = true
    @AppStorage("nsv3.profileName") private var profileName = ""
    @ObservedObject var model: NSV3CommunityModel
    let accent: Color
    @Binding var section: NSV3CommunitySection
    @State private var showMenu = false
    @State private var showBubbleSettings = false
    @State private var showProfileGuide = false
    @AppStorage("nsv3.community.profileGuide.v1") private var profileGuideSeen = false

    private var communityDisplayName: String {
        let value = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return String((value.isEmpty ? "YourName" : value).prefix(40))
    }

    private var sectionAnimation: Animation? {
        guard animations, !reduceMotion else { return nil }
        return .spring(response: 0.46, dampingFraction: 0.86)
    }

    private var sectionTransition: AnyTransition {
        guard animations, !reduceMotion else { return .identity }
        return .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            content
                .id(section)
                .transition(sectionTransition)
            if showMenu {
                menuOverlay
            }
        }
        .animation(sectionAnimation, value: section)
        .accessibilityIdentifier("nsv3.community.root")
        .onChange(of: section) { _ in
            if showMenu {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                    showMenu = false
                }
            }
        }
        .onAppear {
            if model.isConnected && !profileGuideSeen {
                showProfileGuide = true
            }
        }
        .onChange(of: model.isConnected) { connected in
            if connected && !profileGuideSeen {
                showProfileGuide = true
            }
        }
        .task(id: auth.session?.token) {
            guard let session = auth.session else { return }
            let displayName = communityDisplayName
            await model.refresh(session: session, displayName: displayName, initial: true)
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                guard !Task.isCancelled else { return }
                if model.isSending || model.isConnecting { continue }
                await model.refresh(session: auth.session, displayName: communityDisplayName)
            }
        }
        .sheet(item: $model.selectedGuide) { guide in
            let tool = NSV3CommunityDemo.tool(guide.toolID)
            NSV3CommunityGuideSheet(
                guide: guide,
                tool: tool,
                toolAvailable: tool?.availability(in: appState).isAvailable ?? false,
                model: model
            ) {
                if let tool {
                    openToolFromGuide(tool)
                }
            }
        }
        .sheet(item: $model.blockedTool) { tool in
            NSV3CommunityBlockedToolSheet(
                tool: tool,
                reason: tool.availability(in: appState).reason ?? ""
            )
        }
        .fullScreenCover(item: $model.activeTool) { tool in
            NSV3CommunityToolHost(tool: tool)
        }
        .sheet(item: $model.profile) { request in
            NSV3CommunityProfileSheet(
                memberID: request.id,
                remoteMember: model.member(request.id),
                accent: accent,
                viewerRole: model.ownRole,
                onSetRole: { role in
                    await model.updateRole(
                        session: auth.session,
                        profileID: request.id,
                        role: role
                    )
                },
                onBubbleSettings: {
                    showBubbleSettings = true
                }
            )
        }
        .sheet(isPresented: $showBubbleSettings) {
            NSV3BubbleAppearanceSheet(accent: accent)
        }
        .sheet(isPresented: $showProfileGuide) {
            NSV3CommunityProfileGuideSheet(
                model: model,
                accent: accent
            ) {
                profileGuideSeen = true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch section {
        case .summary:
            NSV3CommunitySummaryView(
                model: model,
                accent: accent,
                onOpenMenu: openMenu,
                onSelectSection: { newSection in
                    NSV3Haptics.light()
                    withAnimation(sectionAnimation) {
                        section = newSection
                    }
                },
                onSelectGuide: { model.selectedGuide = $0 },
                onOpenProfile: { model.profile = NSV3CommunityProfileRequest(id: $0) }
            )
        case .chat:
            NSV3CommunityChatView(
                model: model,
                accent: accent,
                onOpenMenu: openMenu,
                onOpenProfile: { model.profile = NSV3CommunityProfileRequest(id: $0) }
            )
        case .kit:
            NSV3CommunityKitView(
                model: model,
                accent: accent,
                onOpenMenu: openMenu,
                onOpenTool: openTool
            )
        case .guides:
            NSV3CommunityGuidesView(
                accent: accent,
                onOpenMenu: openMenu,
                onOpenGuide: { model.selectedGuide = $0 }
            )
        case .music:
            NSV3MusicView(accent: accent, onOpenMenu: openMenu)
        }
    }

    private var menuOverlay: some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.34)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    closeMenu()
                }
                .transition(.opacity)
            NSV3CommunityMenuDrawer(
                selected: section,
                accent: accent,
                onSelect: { newSection in
                    NSV3Haptics.light()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        section = newSection
                        showMenu = false
                    }
                },
                onClose: closeMenu,
                onProfile: {
                    closeMenu()
                    DispatchQueue.main.async {
                        model.profile = NSV3CommunityProfileRequest(id: "me")
                    }
                },
                onBubbleSettings: {
                    closeMenu()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                        showBubbleSettings = true
                    }
                }
            )
            .padding(.top, 12)
            .padding(.leading, 16)
            .transition(.move(edge: .leading).combined(with: .opacity))
        }
        .zIndex(20)
    }

    private func openMenu() {
        NSV3Haptics.light()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            showMenu = true
        }
    }

    private func closeMenu() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            showMenu = false
        }
    }

    private func openTool(_ tool: NSV3KitTool) {
        closeMenu()
        let availability = tool.availability(in: appState)
        if availability.isAvailable {
            model.activeTool = tool
        } else {
            model.blockedTool = tool
        }
    }

    private func openToolFromGuide(_ tool: NSV3KitTool) {
        model.selectedGuide = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            withAnimation(.easeInOut(duration: 0.22)) {
                section = .kit
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                openTool(tool)
            }
        }
    }
}

// MARK: - Summary
struct NSV3CommunitySummaryView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var music: NSV3MusicPlayer
    @ObservedObject var model: NSV3CommunityModel
    let accent: Color
    let onOpenMenu: () -> Void
    let onSelectSection: (NSV3CommunitySection) -> Void
    let onSelectGuide: (NSV3CommunityGuide) -> Void
    let onOpenProfile: (String) -> Void

    private var featured: NSV3CommunityFeatured {
        let items = NSV3CommunityDemo.featured
        guard !items.isEmpty else { return NSV3CommunityDemo.featured[0] }
        return items[min(max(model.featuredIndex, 0), items.count - 1)]
    }

    private var kitCounts: (available: Int, locked: Int) {
        let available = NSV3CommunityDemo.tools.filter { $0.availability(in: appState).isAvailable }.count
        return (available, NSV3CommunityDemo.tools.count - available)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                NSV3CommunityMenuRow(onOpenMenu: onOpenMenu)
                NSV3CommunityPageHeader(
                    eyebrow: NSV3CommunityText.s("NS V3 · TU COMUNIDAD", "NS V3 · YOUR COMMUNITY"),
                    title: NSV3CommunityText.s("Resumen", "Overview"),
                    subtitle: NSV3CommunityText.s(
                        "Todo lo que pasa en NS V3, de un vistazo.",
                        "Everything happening in NS V3, at a glance."
                    ),
                    icon: "sparkles",
                    tint: accent,
                    onOpenProfile: { onOpenProfile("me") }
                )
                featuredCard
                    .id(featured.id)
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
                featuredDots

                NSV3CommunityLabel(
                    title: NSV3CommunityText.s("EXPLORAR", "EXPLORE"),
                    trailing: NSV3CommunityText.s("ACCESOS RÁPIDOS", "QUICK ACCESS")
                )
                quickAccessGrid
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 132)
        }
        .scrollIndicators(.hidden)
    }

    private var quickAccessGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 9), GridItem(.flexible(), spacing: 9)],
            spacing: 9
        ) {
            quickAccessTile(
                icon: "bubble.left.and.bubble.right.fill",
                title: "Chat",
                subtitle: NSV3CommunityText.s(
                    "\(NSV3CommunityChannel.allCases.count) canales públicos",
                    "\(NSV3CommunityChannel.allCases.count) public channels"
                ),
                badge: model.isConnected
                    ? NSV3CommunityText.s("EN VIVO", "LIVE")
                    : NSV3CommunityText.s("SIN RED", "OFFLINE"),
                tint: Color(red: 0.30, green: 0.72, blue: 1.0)
            ) {
                onSelectSection(.chat)
            }
            quickAccessTile(
                icon: "book.fill",
                title: NSV3CommunityText.s("Guías", "Guides"),
                subtitle: NSV3CommunityText.s("Tutoriales paso a paso", "Step-by-step tutorials"),
                badge: "\(NSV3CommunityDemo.guides.count)",
                tint: Color(red: 1.0, green: 0.72, blue: 0.38)
            ) {
                onSelectSection(.guides)
            }
            quickAccessTile(
                icon: "wrench.and.screwdriver.fill",
                title: "Kit",
                subtitle: NSV3CommunityText.s("Mejoras para tu iPhone", "Upgrades for your iPhone"),
                badge: "\(kitCounts.available)/\(NSV3CommunityDemo.tools.count)",
                tint: NSV3Theme.activeGreen
            ) {
                onSelectSection(.kit)
            }
            quickAccessTile(
                icon: "music.note",
                title: NSV3CommunityText.s("Música", "Music"),
                subtitle: music.currentTrack?.title
                    ?? NSV3CommunityText.s("Catálogo de Zyron", "Zyron catalog"),
                badge: music.isPlaying
                    ? NSV3CommunityText.s("SONANDO", "PLAYING")
                    : NSV3CommunityText.s("EN PAUSA", "PAUSED"),
                tint: Color(red: 0.72, green: 0.56, blue: 1.0)
            ) {
                onSelectSection(.music)
            }
        }
    }

    private func quickAccessTile(
        icon: String,
        title: String,
        subtitle: String,
        badge: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [tint.opacity(0.90), tint.opacity(0.34)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.34), lineWidth: 0.8)
                        )
                        .shadow(color: tint.opacity(0.34), radius: 10, x: 0, y: 4)
                    Spacer(minLength: 2)
                    Text(badge)
                        .font(.system(size: 7.5, weight: .heavy))
                        .tracking(0.45)
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.black.opacity(0.18)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.15), lineWidth: 0.6))
                }
                Spacer(minLength: 13)
                Text(title)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Text(subtitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.54))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    tint.opacity(0.20),
                                    Color.white.opacity(0.035),
                                    tint.opacity(0.07)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [tint.opacity(0.26), Color.clear],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 125
                            )
                        )
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.34),
                                    tint.opacity(0.22),
                                    Color.white.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.8
                        )
                }
                .compositingGroup()
                .shadow(color: .black.opacity(0.16), radius: 15, x: 0, y: 8)
            }
            .contentShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .accessibilityLabel("\(title), \(subtitle), \(badge)")
    }

    private var featuredCard: some View {
        Button(action: openFeatured) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    Text(featured.badge)
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.white.opacity(0.94))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.ultraThinMaterial))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8))
                    Spacer(minLength: 4)
                    Image(systemName: featured.icon)
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.96))
                        .frame(width: 52, height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(.ultraThinMaterial)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.30), lineWidth: 0.9)
                        )
                        .shadow(color: .black.opacity(0.18), radius: 10, x: 0, y: 5)
                }
                Spacer(minLength: 50)
                Text(featured.title)
                    .font(.system(size: 29, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                Text(featured.desc)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 7) {
                    Text(featured.cta)
                        .font(.system(size: 12, weight: .bold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(Capsule().fill(.ultraThinMaterial))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.26), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.14), radius: 8, x: 0, y: 4)
            }
            .padding(17)
            .frame(maxWidth: .infinity, minHeight: 258, alignment: .leading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 29, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: featured.colors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 190, height: 190)
                        .blur(radius: 24)
                        .offset(x: 112, y: -102)
                    Circle()
                        .fill(featured.colors[0].opacity(0.52))
                        .frame(width: 170, height: 170)
                        .blur(radius: 28)
                        .offset(x: 104, y: 112)
                    Image(systemName: featured.icon)
                        .font(.system(size: 148, weight: .black))
                        .foregroundStyle(.white.opacity(0.08))
                        .offset(x: 112, y: 46)
                }
                .clipShape(RoundedRectangle(cornerRadius: 29, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 29, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.48),
                                Color.white.opacity(0.10),
                                featured.colors[0].opacity(0.42)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            )
            .shadow(color: .black.opacity(0.28), radius: 24, x: 0, y: 13)
            .shadow(color: featured.colors[0].opacity(0.22), radius: 22, x: 0, y: 4)
        }
        .buttonStyle(NSV3PressStyle())
        .accessibilityIdentifier("nsv3.community.summary.featured")
    }

    private var featuredDots: some View {
        HStack(spacing: 6) {
            ForEach(NSV3CommunityDemo.featured.indices, id: \.self) { index in
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        model.featuredIndex = index
                    }
                } label: {
                    Capsule()
                        .fill(index == model.featuredIndex ? Color.white : Color.white.opacity(0.28))
                        .frame(width: index == model.featuredIndex ? 22 : 7, height: 6)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(NSV3CommunityText.s("Destacado \(index + 1)", "Featured item \(index + 1)"))
            }
            Spacer()
        }
        .padding(.horizontal, 3)
    }

    private func openFeatured() {
        if let guideID = featured.guideID, let guide = NSV3CommunityDemo.guide(guideID) {
            onSelectGuide(guide)
        } else if let target = featured.targetSection {
            onSelectSection(target)
        }
    }

    private func curatedRow(
        icon: String,
        title: String,
        subtitle: String,
        trailing: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(tint.opacity(0.12))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(tint.opacity(0.18), lineWidth: 0.7)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    Text(subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Text(trailing)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.76))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.07)))
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.32))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 22)
    }
}

// MARK: - Chat
struct NSV3CommunityChatView: View {
    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("nsv3.profileName") private var profileName = ""
    @AppStorage("nsv3.community.bubbleTheme") private var bubbleThemeRaw = NSV3BubbleTheme.mint.rawValue
    @AppStorage("nsv3.community.bubbleGlass") private var bubbleGlass = 0.56
    @AppStorage("nsv3.community.bubbleGlow") private var bubbleGlow = true
    @AppStorage("nsv3.community.bubbleStyle") private var bubbleStyleRaw = NSV3BubbleStyle.glass.rawValue
    @AppStorage("nsv3.animations") private var appAnimations = true
    @Namespace private var channelSelection
    @ObservedObject var model: NSV3CommunityModel
    let accent: Color
    let onOpenMenu: () -> Void
    let onOpenProfile: (String) -> Void
    @State private var showDiagnostics = false
    @FocusState private var composerFocused: Bool
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var attachmentError: String?
    @State private var downloadingAttachmentID: String?

    private var motionEnabled: Bool { appAnimations && !reduceMotion }

    private var communityDisplayName: String {
        let value = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return String((value.isEmpty ? "YourName" : value).prefix(40))
    }

    private var bubbleAppearance: NSV3BubbleAppearance {
        NSV3BubbleAppearance(
            theme: NSV3BubbleTheme(rawValue: bubbleThemeRaw) ?? .mint,
            glass: bubbleGlass,
            glowing: bubbleGlow,
            style: NSV3BubbleStyle(rawValue: bubbleStyleRaw) ?? .glass
        )
    }

    private var channelTagline: String {
        switch model.chatChannel {
        case .announcements:
            return NSV3CommunityText.s("Avisos oficiales de NS Software", "Official NS Software announcements")
        case .general:
            return NSV3CommunityText.s("Conversación de la comunidad", "Community conversation")
        case .help:
            return NSV3CommunityText.s("Ayuda sobre NS V3", "Help with NS V3")
        case .ideas:
            return NSV3CommunityText.s("Ideas y propuestas", "Ideas and suggestions")
        }
    }

    private var canSend: Bool {
        let canWriteChannel = !model.chatChannel.isReadOnly || model.canWriteReadOnlyChannels
        let hasContent = !model.chatDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || (!model.pendingAttachments.isEmpty && model.chatChannel != .ideas)
        return hasContent
            && !model.isSending
            && canWriteChannel
    }

    private var canManageIdeas: Bool {
        model.ownRole == "moderator" || model.ownRole == "founder"
    }

    var body: some View {
        VStack(spacing: 10) {
            NSV3CommunityMenuRow {
                composerFocused = false
                dismissKeyboard()
                onOpenMenu()
            }
            chatHeader
            if let connectionError = model.connectionError {
                connectionBanner(connectionError)
            }
            channelPicker
            messagesArea
            composer
            if let sendError = model.sendError {
                Text(sendError)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(NSV3Theme.alertRed)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .accessibilityIdentifier("nsv3.community.chat.error")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 104)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onChange(of: model.chatChannel) { _ in
            composerFocused = false
            dismissKeyboard()
            model.sendError = nil
            model.pendingAttachments = []
            model.replyTarget = nil
            attachmentError = nil
        }
        .onAppear {
            composerFocused = false
            dismissKeyboard()
        }
        .sheet(isPresented: $showDiagnostics) {
            NSV3DiagnosticsSheet(accent: accent)
        }
        .onChange(of: selectedPhotoItems) { items in
            loadSelectedPhotos(items)
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.item],
            allowsMultipleSelection: true
        ) { result in
            handleFileImport(result)
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    private func sendDraft() {
        guard canSend else { return }
        composerFocused = false
        dismissKeyboard()
        Task { await model.sendMessage(session: auth.session) }
    }

    private func loadSelectedPhotos(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        Task { @MainActor in
            attachmentError = nil
            for item in items {
                guard model.pendingAttachments.count < 4 else {
                    attachmentError = NSV3CommunityText.s(
                        "Puedes adjuntar como máximo 4 archivos.",
                        "You can attach up to 4 files."
                    )
                    break
                }
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let attachment = makePhotoAttachment(data: data) else {
                    attachmentError = NSV3CommunityText.s(
                        "No se pudo preparar una de las fotos.",
                        "One of the photos could not be prepared."
                    )
                    continue
                }
                model.pendingAttachments.append(attachment)
            }
            selectedPhotoItems = []
        }
    }

    private func makePhotoAttachment(data: Data) -> NSV3PendingAttachment? {
        guard let image = UIImage(data: data) else { return nil }
        let maxSide: CGFloat = 1600
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, maxSide / longest)
        let target = CGSize(
            width: max(1, image.size.width * scale),
            height: max(1, image.size.height * scale)
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        var quality = 0.86
        var jpeg: Data?
        while quality >= 0.42 {
            if let candidate = rendered.jpegData(compressionQuality: quality),
               candidate.count <= 10 * 1024 * 1024 {
                jpeg = candidate
                break
            }
            quality -= 0.08
        }
        guard let jpeg else { return nil }
        return NSV3PendingAttachment(
            kind: "photo",
            data: jpeg,
            fileName: "foto-\(UUID().uuidString.prefix(8)).jpg",
            contentType: "image/jpeg",
            width: Int(target.width),
            height: Int(target.height)
        )
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        attachmentError = nil
        switch result {
        case .failure:
            attachmentError = NSV3CommunityText.s(
                "No se pudo abrir el selector de archivos.",
                "The file picker could not be opened."
            )
        case .success(let urls):
            for url in urls {
                guard model.pendingAttachments.count < 4 else {
                    attachmentError = NSV3CommunityText.s(
                        "Puedes adjuntar como máximo 4 archivos.",
                        "You can attach up to 4 files."
                    )
                    break
                }
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentTypeKey])
                let bytes = values?.fileSize ?? 0
                guard bytes > 0, bytes <= 20 * 1024 * 1024 else {
                    attachmentError = NSV3CommunityText.s(
                        "El archivo «\(url.lastPathComponent)» supera los 20 MB.",
                        "The file “\(url.lastPathComponent)” exceeds 20 MB."
                    )
                    continue
                }
                guard let data = try? Data(contentsOf: url) else {
                    attachmentError = NSV3CommunityText.s(
                        "No se pudo leer «\(url.lastPathComponent)».",
                        "“\(url.lastPathComponent)” could not be read."
                    )
                    continue
                }
                let mime = values?.contentType?.preferredMIMEType ?? "application/octet-stream"
                model.pendingAttachments.append(
                    NSV3PendingAttachment(
                        kind: "file",
                        data: data,
                        fileName: url.lastPathComponent,
                        contentType: mime
                    )
                )
            }
        }
    }

    private var chatHeader: some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.72),
                                Color(red: 0.42, green: 0.30, blue: 0.96).opacity(0.58)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image("NSV3Logo")
                    .resizable()
                    .scaledToFit()
                    .padding(6)
            }
            .frame(width: 46, height: 46)
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.32), lineWidth: 0.8)
            )
            .shadow(color: accent.opacity(0.34), radius: 13, x: 0, y: 6)

            VStack(alignment: .leading, spacing: 3) {
                Text("Chat")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                HStack(spacing: 5) {
                    Text("#\(model.chatChannel.title)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(NSV3Theme.activeGreen)
                    Text("·")
                        .foregroundStyle(.white.opacity(0.24))
                    Text(channelTagline)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.50))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 4)
            Button {
                onOpenProfile("me")
            } label: {
                NSV3ProfileAvatar(size: 40)
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.42), lineWidth: 1))
                    .shadow(color: accent.opacity(0.26), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(NSV3PressStyle())
            .accessibilityLabel(NSV3CommunityText.s("Abrir mi perfil", "Open my profile"))
        }
        .padding(.horizontal, 2)
    }

    private func connectionBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(NSV3Theme.alertRed)
                .padding(.top, 1)
            Text(message)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.74))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button {
                showDiagnostics = true
            } label: {
                Image(systemName: "stethoscope")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.80))
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Color.white.opacity(0.09)))
            }
            .buttonStyle(NSV3PressStyle())
            .accessibilityLabel(NSV3CommunityText.s("Ver diagnóstico", "View diagnostics"))
            Button {
                Task {
                    await model.refresh(
                        session: auth.session,
                        displayName: communityDisplayName,
                        initial: !model.isConnected
                    )
                }
            } label: {
                Text(NSV3CommunityText.s("Reintentar", "Retry"))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(model.isConnecting)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(NSV3Theme.alertRed.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(NSV3Theme.alertRed.opacity(0.26), lineWidth: 0.8)
        )
        .accessibilityIdentifier("nsv3.community.chat.connectionError")
    }

    private var channelPicker: some View {
        HStack(spacing: 7) {
            ForEach(NSV3CommunityChannel.allCases) { channel in
                let selected = channel == model.chatChannel
                Button {
                    guard model.chatChannel != channel else { return }
                    NSV3Haptics.light()
                    model.sendError = nil
                    if motionEnabled {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.80)) {
                            model.chatChannel = channel
                        }
                    } else {
                        model.chatChannel = channel
                    }
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: channel.icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(selected ? Color.white : channel.tint)
                            if channel.isReadOnly {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 6, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.68))
                                    .offset(x: 8, y: -3)
                            }
                        }
                        Text(channel.title.capitalized)
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(selected ? Color.white : Color.white.opacity(0.58))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background {
                        ZStack {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(.ultraThinMaterial)
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            channel.tint.opacity(selected ? 0.32 : 0.13),
                                            Color.white.opacity(0.025)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            if selected {
                                RoundedRectangle(cornerRadius: 17, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [channel.tint.opacity(0.90), accent.opacity(0.46)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .matchedGeometryEffect(id: "channelSelection", in: channelSelection)
                            }
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: selected
                                        ? [Color.white.opacity(0.58), channel.tint.opacity(0.32)]
                                        : [Color.white.opacity(0.14), channel.tint.opacity(0.12)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: selected ? 0.9 : 0.7
                            )
                    )
                    .shadow(color: selected ? channel.tint.opacity(0.30) : .clear, radius: 12, x: 0, y: 5)
                    .contentShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                }
                .buttonStyle(NSV3PressStyle())
                .accessibilityLabel(channel.title)
            }
        }
    }

    private var messagesArea: some View {
        let storedMessages = model.messages(for: model.chatChannel)
        let channelMessages = model.chatChannel == .ideas
            ? Array(storedMessages.reversed())
            : storedMessages
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    Color.clear.frame(height: 1).id("chat.top")
                if channelMessages.isEmpty && model.isConnecting {
                    VStack(spacing: 8) {
                        NSV3GlassSpinner(size: 18, lineWidth: 1.8, tint: .white.opacity(0.75))
                        Text(NSV3CommunityText.s("Cargando chat…", "Loading chat…"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.52))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 54)
                } else if channelMessages.isEmpty {
                    Text(
                        model.chatChannel == .help
                            ? NSV3CommunityText.s(
                                "¿Necesitas ayuda? Publica tu duda o necesidad y otros podrán responderte.",
                                "Need help? Post your question or need and others can reply."
                            )
                            : NSV3CommunityText.s(
                                "Aún no hay mensajes en este canal. Sé el primero en escribir.",
                                "There are no messages in this channel yet. Be the first to write."
                            )
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.46))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 26)
                    .padding(.top, 54)
                }

                ForEach(Array(channelMessages.enumerated()), id: \.element.id) { index, message in
                    Group {
                        if model.chatChannel == .ideas && message.memberID != "system" {
                            ideaCard(message)
                        } else {
                            messageRow(
                                message,
                                previous: index > 0 ? channelMessages[index - 1] : nil
                            )
                        }
                    }
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.86)
                                .combined(with: .opacity)
                                .combined(with: .offset(y: 10)),
                            removal: .scale(scale: 0.90).combined(with: .opacity)
                        )
                    )
                }
                    Color.clear.frame(height: 1).id("chat.bottom")
                }
                .padding(.horizontal, 1)
                .padding(.top, 2)
                .padding(.bottom, 7)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(
                motionEnabled ? .spring(response: 0.42, dampingFraction: 0.84) : nil,
                value: channelMessages.map(\.id)
            )
            .onAppear {
                DispatchQueue.main.async {
                    scrollChat(proxy, animated: false)
                }
            }
            .onChange(of: channelMessages.map(\.id)) { _ in
                scrollChat(proxy, animated: motionEnabled)
            }
            .onChange(of: model.chatChannel) { _ in
                DispatchQueue.main.async {
                    scrollChat(proxy, animated: false)
                }
            }
            .onChange(of: composerFocused) { focused in
                guard focused else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                    scrollChat(proxy, animated: motionEnabled)
                }
            }
        }
    }

    private func chatScrollTarget() -> String {
        model.chatChannel == .ideas ? "chat.top" : "chat.bottom"
    }

    private func chatScrollAnchor() -> UnitPoint {
        model.chatChannel == .ideas ? .top : .bottom
    }

    private func scrollChat(_ proxy: ScrollViewProxy, animated: Bool) {
        if animated {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                proxy.scrollTo(chatScrollTarget(), anchor: chatScrollAnchor())
            }
        } else {
            proxy.scrollTo(chatScrollTarget(), anchor: chatScrollAnchor())
        }
    }

    private func ideaCard(_ message: NSV3CommunityMessage) -> some View {
        let mine = message.memberID == "me"
        let member = model.member(message.memberID)
        let author = mine ? NSV3CommunityText.s("Tú", "You") : (member?.name ?? message.fallbackName ?? "NS V3")
        let role = member?.role ?? NSV3CommunityText.s("Miembro", "Member")
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.78, green: 0.54, blue: 1.0),
                                    Color(red: 0.40, green: 0.30, blue: 0.96)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    Image(systemName: "sparkle")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .offset(x: 4, y: -3)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(author)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.90))
                        .lineLimit(1)
                    Text("\(message.time) · \(role)")
                        .font(.system(size: 8.8, weight: .medium))
                        .foregroundStyle(.white.opacity(0.44))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Text("IDEA")
                    .font(.system(size: 8.5, weight: .heavy))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.76))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6))
            }
            Text(message.text)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.95))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button {
                    guard !model.isSending else { return }
                    NSV3Haptics.light()
                    Task { await model.toggleIdeaLike(messageID: message.id, session: auth.session) }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: message.likedByMe ? "heart.fill" : "heart")
                            .font(.system(size: 11, weight: .bold))
                        Text("\(message.likesCount)")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(message.likedByMe ? Color(red: 1.0, green: 0.45, blue: 0.58) : .white.opacity(0.66))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.06)))
                    .overlay(
                        Capsule().strokeBorder(
                            message.likedByMe ? Color(red: 1.0, green: 0.45, blue: 0.58).opacity(0.34) : Color.white.opacity(0.10),
                            lineWidth: 0.7
                        )
                    )
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(model.isSending)
                .accessibilityLabel(
                    message.likedByMe
                        ? NSV3CommunityText.s("Quitar me gusta", "Remove like")
                        : NSV3CommunityText.s("Me gusta esta idea", "Like this idea")
                )

                if message.ideaStatus == "in_progress" {
                    Text(NSV3CommunityText.s("EN PROCESO", "IN PROGRESS"))
                        .font(.system(size: 8, weight: .heavy))
                        .tracking(0.7)
                        .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.42))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(red: 1.0, green: 0.68, blue: 0.26).opacity(0.12)))
                        .overlay(Capsule().strokeBorder(Color(red: 1.0, green: 0.68, blue: 0.26).opacity(0.30), lineWidth: 0.6))
                }

                Spacer(minLength: 4)

                if canManageIdeas {
                    Button {
                        guard !model.isSending else { return }
                        NSV3Haptics.light()
                        let target = message.ideaStatus == "in_progress" ? "open" : "in_progress"
                        Task { await model.setIdeaStatus(messageID: message.id, status: target, session: auth.session) }
                    } label: {
                        Label(
                            message.ideaStatus == "in_progress"
                                ? NSV3CommunityText.s("Quitar", "Clear")
                                : NSV3CommunityText.s("En proceso", "In progress"),
                            systemImage: "arrow.triangle.2.circlepath"
                        )
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.76))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.06)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7))
                    }
                    .buttonStyle(NSV3PressStyle())
                    .disabled(model.isSending)
                }
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: mine
                                ? [
                                    Color(red: 0.53, green: 0.34, blue: 0.92).opacity(0.50),
                                    Color(red: 0.23, green: 0.18, blue: 0.58).opacity(0.28)
                                ]
                                : [
                                    Color.white.opacity(0.12),
                                    Color(red: 0.42, green: 0.30, blue: 0.84).opacity(0.10)
                                ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            }
            .compositingGroup()
            .shadow(color: Color(red: 0.52, green: 0.30, blue: 0.96).opacity(0.16), radius: 14, x: 0, y: 7)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Idea de \(author): \(message.text)")
    }

    @ViewBuilder
    private func messageRow(
        _ message: NSV3CommunityMessage,
        previous: NSV3CommunityMessage?
    ) -> some View {
        if message.memberID == "system" {
            systemMessageRow(message)
        } else {
            let mine = message.memberID == "me"
            let member = model.member(message.memberID)
            let startsGroup = previous?.memberID != message.memberID
            let name = member?.name ?? message.fallbackName ?? "NS V3"

            if mine {
                HStack(alignment: .bottom, spacing: 7) {
                    Spacer(minLength: 58)
                    VStack(alignment: .trailing, spacing: 3) {
                        messageBubble(message, mine: true)
                        if model.chatChannel == .help {
                            replyButton(for: message)
                        }
                    }
                }
                .padding(.top, startsGroup ? 7 : 1)
            } else {
                HStack(alignment: .bottom, spacing: 7) {
                    if startsGroup {
                        Button {
                            onOpenProfile(message.memberID)
                        } label: {
                            NSV3CommunityAvatar(
                                memberID: message.memberID,
                                size: 28,
                                member: member
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            NSV3CommunityText.s("Abrir perfil de \(name)", "Open \(name)'s profile")
                        )
                    } else {
                        Color.clear.frame(width: 28, height: 1)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        if startsGroup {
                            HStack(spacing: 5) {
                                Text(name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.86))
                                    .lineLimit(1)
                                if member?.rawRole == "moderator" {
                                    NSV3CommunityBadge(
                                        text: "ADMIN",
                                        tint: NSV3Theme.activeGreen,
                                        dot: false
                                    )
                                    .scaleEffect(0.80, anchor: .leading)
                                } else if member?.rawRole == "founder" {
                                    NSV3CommunityBadge(
                                        text: "DEV",
                                        tint: NSV3Theme.warm,
                                        dot: false
                                    )
                                    .scaleEffect(0.80, anchor: .leading)
                                }
                                if member?.verified == true {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color(red: 0.28, green: 0.72, blue: 1.0))
                                        .accessibilityLabel(NSV3CommunityText.s("Cuenta verificada", "Verified account"))
                                }
                            }
                            .padding(.leading, 4)
                        }
                        messageBubble(message, mine: false)
                        if model.chatChannel == .help {
                            replyButton(for: message)
                        }
                    }
                    Spacer(minLength: 44)
                }
                .padding(.top, startsGroup ? 8 : 1)
            }
        }
    }

    private func systemMessageRow(_ message: NSV3CommunityMessage) -> some View {
        HStack {
            Spacer(minLength: 34)
            VStack(spacing: 4) {
                Text(message.text)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.76))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(message.time)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.34))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.7)
                    )
            }
            Spacer(minLength: 34)
        }
        .padding(.vertical, 5)
    }

    private func messageBubble(_ message: NSV3CommunityMessage, mine: Bool) -> some View {
        let appearance: NSV3BubbleAppearance
        if mine {
            appearance = bubbleAppearance
        } else if let member = model.member(message.memberID) {
            appearance = member.bubbleAppearance
        } else {
            appearance = .standard
        }
        return NSV3ChatBubbleContent(
            text: message.text,
            time: message.time,
            mine: mine,
            appearance: appearance,
            badge: helpBadge(for: message),
            reply: replyPreview(of: message),
            attachments: message.attachments,
            downloadingAttachmentID: downloadingAttachmentID,
            onAttachmentTap: { attachment in
                openAttachment(attachment)
            }
        )
    }

    private func helpBadge(for message: NSV3CommunityMessage) -> String? {
        guard model.chatChannel == .help, message.memberID != "system" else { return nil }
        return message.replyTo == nil
            ? NSV3CommunityText.s("🆘 AYUDA", "🆘 HELP")
            : NSV3CommunityText.s("↳ RESPUESTA", "↳ REPLY")
    }

    private func replyPreview(of message: NSV3CommunityMessage) -> NSV3ChatReplyPreview? {
        guard let raw = message.replyTo, !raw.isEmpty else { return nil }
        guard let id = UUID(uuidString: raw),
              let parent = model.messages.first(where: { $0.id == id }) else {
            return NSV3ChatReplyPreview(
                author: NSV3CommunityText.s("Publicación anterior", "Earlier post"),
                text: NSV3CommunityText.s(
                    "La publicación original ya no está disponible.",
                    "The original post is no longer available."
                )
            )
        }
        let author = parent.memberID == "me"
            ? NSV3CommunityText.s("ti", "you")
            : (model.member(parent.memberID)?.name ?? parent.fallbackName ?? "NS V3")
        let excerpt = parent.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return NSV3ChatReplyPreview(
            author: author,
            text: excerpt.isEmpty ? NSV3CommunityText.s("Archivo adjunto", "Attachment") : excerpt
        )
    }

    private func replyButton(for message: NSV3CommunityMessage) -> some View {
        Button {
            startReply(to: message)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrowshape.turn.up.left")
                    .font(.system(size: 9, weight: .semibold))
                Text(NSV3CommunityText.s("Responder", "Reply"))
                    .font(.system(size: 9.5, weight: .semibold))
            }
            .foregroundStyle(.white.opacity(0.56))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.white.opacity(0.055)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6))
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(model.isSending)
        .accessibilityLabel(NSV3CommunityText.s("Responder a este mensaje", "Reply to this message"))
    }

    private func startReply(to message: NSV3CommunityMessage) {
        guard model.chatChannel == .help, !model.isSending else { return }
        NSV3Haptics.light()
        model.replyTarget = message
        composerFocused = true
    }

    private func openAttachment(_ attachment: NSV3CommunityAttachment) {
        guard downloadingAttachmentID == nil else { return }
        guard let rawURL = attachment.url, let url = URL(string: rawURL) else {
            attachmentError = NSV3CommunityText.s(
                "El adjunto aún no está disponible.",
                "The attachment is not available yet."
            )
            return
        }
        NSV3Haptics.light()
        attachmentError = nil
        downloadingAttachmentID = attachment.id
        Task { @MainActor in
            defer { downloadingAttachmentID = nil }
            do {
                var request = URLRequest(url: url)
                request.timeoutInterval = 60
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse,
                      (200..<300).contains(http.statusCode),
                      !data.isEmpty else {
                    attachmentError = NSV3CommunityText.s(
                        "No se pudo descargar el adjunto. Inténtalo de nuevo.",
                        "The attachment could not be downloaded. Please try again."
                    )
                    return
                }
                let folder = FileManager.default.temporaryDirectory
                    .appendingPathComponent("NSV3Comunidad", isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let fileName = attachment.name.isEmpty ? "archivo" : attachment.name
                let fileURL = folder.appendingPathComponent("\(attachment.id.prefix(8))-\(fileName)")
                try data.write(to: fileURL, options: .atomic)
                presentShareSheet(for: fileURL)
            } catch {
                attachmentError = NSV3CommunityText.s(
                    "No se pudo descargar el adjunto. Comprueba tu conexión.",
                    "The attachment could not be downloaded. Check your connection."
                )
            }
        }
    }

    private func presentShareSheet(for fileURL: URL) {
        let activity = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
              let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first,
              let root = window.rootViewController else {
            attachmentError = NSV3CommunityText.s(
                "No se pudo abrir el archivo.",
                "The file could not be opened."
            )
            return
        }
        var top = root
        while let presented = top.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        if let popover = activity.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        top.present(activity, animated: true)
    }

    @ViewBuilder
    private var composer: some View {
        if model.chatChannel == .ideas {
            ideaComposer
        } else if model.chatChannel.isReadOnly && !model.canWriteReadOnlyChannels {
            HStack(spacing: 7) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .bold))
                Text(NSV3CommunityText.s("Solo lectura", "Read only"))
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(.white.opacity(0.48))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(Color.white.opacity(0.035)))
            }
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7))
        } else {
            VStack(alignment: .leading, spacing: 8) {
                if let reply = model.replyTarget {
                    replyComposerBanner(reply)
                }
                if !model.pendingAttachments.isEmpty {
                    pendingAttachmentsStrip
                }
                if let attachmentError {
                    Text(attachmentError)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(NSV3Theme.warm)
                        .fixedSize(horizontal: false, vertical: true)
                }
            HStack(spacing: 8) {
                TextField(
                    composerPlaceholder,
                    text: $model.chatDraft
                )
                .font(.system(size: 12.5))
                .foregroundStyle(.white)
                .tint(accent)
                .focused($composerFocused)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.send)
                .onSubmit {
                    sendDraft()
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 11)
                .background {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(
                            Capsule().fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.12), Color.white.opacity(0.025)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                }
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.19), lineWidth: 0.8))

                Button {
                    NSV3Haptics.light()
                    sendDraft()
                } label: {
                    ZStack {
                        if model.isSending {
                            NSV3GlassSpinner(
                                size: 15,
                                lineWidth: 1.8,
                                tint: Color(red: 0.03, green: 0.09, blue: 0.07)
                            )
                        } else {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color(red: 0.03, green: 0.09, blue: 0.07))
                        }
                    }
                        .frame(width: 38, height: 38)
                        .background(
                            Circle().fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.62, green: 1.0, blue: 0.82),
                                        Color(red: 0.10, green: 0.80, blue: 0.52)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.42), lineWidth: 0.8))
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(!canSend)
                .opacity(canSend ? 1 : 0.55)
                .accessibilityLabel(NSV3CommunityText.s("Enviar mensaje", "Send message"))
            }
                attachmentBar
            }
        }
    }

    private func replyComposerBanner(_ reply: NSV3CommunityMessage) -> some View {
        let name = reply.memberID == "me"
            ? NSV3CommunityText.s("ti", "you")
            : (model.member(reply.memberID)?.name ?? reply.fallbackName ?? "NS V3")
        let excerpt = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return HStack(spacing: 8) {
            Image(systemName: "arrowshape.turn.up.left.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(NSV3CommunityText.s("Respondiendo a \(name)", "Replying to \(name)"))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(1)
                Text(excerpt.isEmpty ? NSV3CommunityText.s("Archivo adjunto", "Attachment") : excerpt)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.46))
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Button {
                model.replyTarget = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.62))
                    .frame(width: 24, height: 24)
                    .background(Color.white.opacity(0.07), in: Circle())
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(model.isSending)
            .accessibilityLabel(NSV3CommunityText.s("Cancelar respuesta", "Cancel reply"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
        )
    }

    private var pendingAttachmentsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(model.pendingAttachments) { attachment in
                    HStack(spacing: 7) {
                        if attachment.isPhoto, let image = attachment.image {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 38, height: 38)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        } else {
                            Image(systemName: "doc.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.76))
                                .frame(width: 30, height: 38)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(attachment.fileName)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.86))
                                .lineLimit(1)
                            Text(attachmentSize(attachment.data.count))
                                .font(.system(size: 8.5))
                                .foregroundStyle(.white.opacity(0.46))
                        }
                        .frame(maxWidth: 100, alignment: .leading)
                        if !model.isSending {
                            Button {
                                model.pendingAttachments.removeAll { $0.id == attachment.id }
                                NSV3Haptics.light()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.72))
                                    .frame(width: 21, height: 21)
                                    .background(Color.white.opacity(0.08), in: Circle())
                            }
                            .buttonStyle(NSV3PressStyle())
                            .accessibilityLabel(NSV3CommunityText.s("Quitar adjunto", "Remove attachment"))
                        }
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                    )
                }
            }
        }
    }

    private var attachmentBar: some View {
        HStack(spacing: 8) {
            PhotosPicker(
                selection: $selectedPhotoItems,
                maxSelectionCount: 4,
                matching: .images
            ) {
                attachmentButtonLabel(
                    title: NSV3CommunityText.s("Foto", "Photo"),
                    icon: "photo.fill"
                )
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(model.isSending || model.pendingAttachments.count >= 4)
            .opacity(model.isSending || model.pendingAttachments.count >= 4 ? 0.45 : 1)

            Button {
                showFileImporter = true
            } label: {
                attachmentButtonLabel(
                    title: NSV3CommunityText.s("Archivo", "File"),
                    icon: "paperclip"
                )
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(model.isSending || model.pendingAttachments.count >= 4)
            .opacity(model.isSending || model.pendingAttachments.count >= 4 ? 0.45 : 1)

            Spacer(minLength: 4)
            Text("\(model.pendingAttachments.count)/4")
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.38))
        }
    }

    private func attachmentButtonLabel(title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white.opacity(0.76))
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.06), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.11), lineWidth: 0.7))
    }

    private func attachmentSize(_ bytes: Int) -> String {
        if bytes >= 1_000_000 { return String(format: "%.1f MB", Double(bytes) / 1_000_000) }
        if bytes >= 1_000 { return String(format: "%.0f KB", Double(bytes) / 1_000) }
        return "\(bytes) B"
    }

    private var composerPlaceholder: String {
        if model.chatChannel == .help {
            return NSV3CommunityText.s("Describe tu duda o necesidad…", "Describe your question or need…")
        }
        return NSV3CommunityText.s("Escribe en #\(model.chatChannel.title)…", "Write in #\(model.chatChannel.title)…")
    }

    private var ideaComposer: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 29, height: 29)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.80, green: 0.56, blue: 1.0), Color(red: 0.40, green: 0.30, blue: 0.96)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(NSV3CommunityText.s("¿CUÁL ES TU IDEA?", "WHAT IS YOUR IDEA?"))
                        .font(.system(size: 9.5, weight: .heavy))
                        .tracking(0.9)
                        .foregroundStyle(.white.opacity(0.86))
                    Text(NSV3CommunityText.s("Se publica como tarjeta · 1 idea por día", "Published as a card · 1 idea per day"))
                        .font(.system(size: 8.8, weight: .medium))
                        .foregroundStyle(.white.opacity(0.44))
                }
                Spacer(minLength: 2)
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField(
                    NSV3CommunityText.s("Cuéntanos tu idea…", "Tell us your idea…"),
                    text: $model.chatDraft,
                    axis: .vertical
                )
                .lineLimit(2...4)
                .font(.system(size: 12.5))
                .foregroundStyle(.white)
                .tint(accent)
                .focused($composerFocused)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.send)
                .onSubmit {
                    sendDraft()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8)
                )

                Button {
                    NSV3Haptics.light()
                    sendDraft()
                } label: {
                    HStack(spacing: 5) {
                        if model.isSending {
                            NSV3GlassSpinner(
                                size: 13,
                                lineWidth: 1.7,
                                tint: Color(red: 0.03, green: 0.09, blue: 0.07)
                            )
                        } else {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 10, weight: .bold))
                        }
                        Text(NSV3CommunityText.s("Publicar", "Publish"))
                            .font(.system(size: 10.5, weight: .bold))
                    }
                    .foregroundStyle(Color(red: 0.03, green: 0.09, blue: 0.07))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 10)
                    .background(
                        Capsule().fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.85, green: 0.68, blue: 1.0),
                                    Color(red: 0.50, green: 0.36, blue: 0.98)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.38), lineWidth: 0.8))
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(!canSend)
                .opacity(canSend ? 1 : 0.54)
                .accessibilityLabel(NSV3CommunityText.s("Publicar idea", "Publish idea"))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.30), Color(red: 0.58, green: 0.38, blue: 0.98).opacity(0.22)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(color: Color(red: 0.47, green: 0.28, blue: 0.92).opacity(0.18), radius: 16, x: 0, y: 8)
    }
}

// MARK: - Bubble appearance
enum NSV3BubbleTheme: String, CaseIterable, Identifiable {
    case mint
    case sky
    case violet
    case rose
    case amber
    case ice
    case coral
    case emerald
    case gold
    case ocean
    case orchid
    case graphite

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mint: return NSV3CommunityText.s("Verde", "Green")
        case .sky: return NSV3CommunityText.s("Azul", "Blue")
        case .violet: return NSV3CommunityText.s("Violeta", "Violet")
        case .rose: return NSV3CommunityText.s("Rosa", "Rose")
        case .amber: return NSV3CommunityText.s("Ámbar", "Amber")
        case .ice: return NSV3CommunityText.s("Hielo", "Ice")
        case .coral: return NSV3CommunityText.s("Coral", "Coral")
        case .emerald: return NSV3CommunityText.s("Esmeralda", "Emerald")
        case .gold: return NSV3CommunityText.s("Dorado", "Gold")
        case .ocean: return NSV3CommunityText.s("Océano", "Ocean")
        case .orchid: return NSV3CommunityText.s("Orquídea", "Orchid")
        case .graphite: return NSV3CommunityText.s("Grafito", "Graphite")
        }
    }

    var top: Color {
        switch self {
        case .mint: return Color(red: 0.18, green: 0.86, blue: 0.61)
        case .sky: return Color(red: 0.18, green: 0.66, blue: 0.99)
        case .violet: return Color(red: 0.59, green: 0.41, blue: 1.0)
        case .rose: return Color(red: 0.98, green: 0.40, blue: 0.70)
        case .amber: return Color(red: 1.0, green: 0.66, blue: 0.26)
        case .ice: return Color(red: 0.51, green: 0.83, blue: 0.98)
        case .coral: return Color(red: 1.0, green: 0.48, blue: 0.42)
        case .emerald: return Color(red: 0.20, green: 0.80, blue: 0.56)
        case .gold: return Color(red: 1.0, green: 0.80, blue: 0.35)
        case .ocean: return Color(red: 0.11, green: 0.62, blue: 0.85)
        case .orchid: return Color(red: 0.82, green: 0.38, blue: 0.95)
        case .graphite: return Color(red: 0.42, green: 0.45, blue: 0.52)
        }
    }

    var bottom: Color {
        switch self {
        case .mint: return Color(red: 0.03, green: 0.42, blue: 0.33)
        case .sky: return Color(red: 0.05, green: 0.28, blue: 0.68)
        case .violet: return Color(red: 0.26, green: 0.14, blue: 0.64)
        case .rose: return Color(red: 0.55, green: 0.11, blue: 0.41)
        case .amber: return Color(red: 0.62, green: 0.26, blue: 0.06)
        case .ice: return Color(red: 0.22, green: 0.43, blue: 0.62)
        case .coral: return Color(red: 0.62, green: 0.14, blue: 0.19)
        case .emerald: return Color(red: 0.02, green: 0.38, blue: 0.27)
        case .gold: return Color(red: 0.56, green: 0.35, blue: 0.06)
        case .ocean: return Color(red: 0.02, green: 0.24, blue: 0.52)
        case .orchid: return Color(red: 0.38, green: 0.10, blue: 0.60)
        case .graphite: return Color(red: 0.14, green: 0.16, blue: 0.22)
        }
    }

    var glow: Color {
        switch self {
        case .mint: return Color(red: 0.10, green: 0.86, blue: 0.54)
        case .sky: return Color(red: 0.14, green: 0.62, blue: 1.0)
        case .violet: return Color(red: 0.56, green: 0.36, blue: 1.0)
        case .rose: return Color(red: 1.0, green: 0.32, blue: 0.66)
        case .amber: return Color(red: 1.0, green: 0.58, blue: 0.22)
        case .ice: return Color(red: 0.42, green: 0.78, blue: 1.0)
        case .coral: return Color(red: 1.0, green: 0.35, blue: 0.32)
        case .emerald: return Color(red: 0.12, green: 0.78, blue: 0.48)
        case .gold: return Color(red: 1.0, green: 0.68, blue: 0.20)
        case .ocean: return Color(red: 0.12, green: 0.54, blue: 0.94)
        case .orchid: return Color(red: 0.76, green: 0.30, blue: 0.94)
        case .graphite: return Color(red: 0.55, green: 0.60, blue: 0.72)
        }
    }
}

enum NSV3BubbleStyle: String, CaseIterable, Identifiable {
    case glass
    case solid
    case neon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .glass: return NSV3CommunityText.s("Cristal", "Glass")
        case .solid: return NSV3CommunityText.s("Sólida", "Solid")
        case .neon: return NSV3CommunityText.s("Neón", "Neon")
        }
    }
}

struct NSV3BubbleAppearance: Equatable {
    let theme: NSV3BubbleTheme
    let glass: Double
    let glowing: Bool
    let style: NSV3BubbleStyle

    init(
        theme: NSV3BubbleTheme,
        glass: Double,
        glowing: Bool,
        style: NSV3BubbleStyle = .glass
    ) {
        self.theme = theme
        self.glass = glass
        self.glowing = glowing
        self.style = style
    }

    static let standard = NSV3BubbleAppearance(theme: .mint, glass: 0.56, glowing: true, style: .glass)

    var strength: Double { min(max(glass, 0.20), 0.78) }
    var topOpacity: Double { strength }
    var bottomOpacity: Double { strength * 0.62 }
}

struct NSV3ChatBubbleBackground: View {
    let mine: Bool
    let appearance: NSV3BubbleAppearance
    let shape: NSV3ChatBubbleShape

    var body: some View {
        ZStack {
            switch appearance.style {
            case .glass:
                shape.fill(.ultraThinMaterial)
                shape.fill(
                    LinearGradient(
                        colors: [
                            appearance.theme.top.opacity(appearance.topOpacity),
                            appearance.theme.bottom.opacity(appearance.bottomOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            case .solid:
                shape.fill(
                    LinearGradient(
                        colors: [
                            appearance.theme.top.opacity(0.92),
                            appearance.theme.bottom.opacity(0.94)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            case .neon:
                shape.fill(Color.black.opacity(0.34))
                shape.fill(
                    LinearGradient(
                        colors: [
                            appearance.theme.top.opacity(0.30),
                            appearance.theme.bottom.opacity(0.18)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            shape.fill(
                RadialGradient(
                    colors: [
                        Color.white.opacity(
                            appearance.style == .solid ? 0.14 : (mine ? 0.18 : 0.12)
                        ),
                        Color.clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 120
                )
            )
            shape.stroke(
                appearance.style == .neon
                    ? AnyShapeStyle(appearance.theme.glow.opacity(0.86))
                    : AnyShapeStyle(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(
                                    appearance.style == .solid ? 0.34 : (mine ? 0.58 : 0.40)
                                ),
                                Color.white.opacity(0.07),
                                Color.white.opacity(0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    ),
                lineWidth: appearance.style == .neon ? 1.4 : 0.9
            )
        }
        .compositingGroup()
        .shadow(
            color: appearance.glowing || appearance.style == .neon
                ? appearance.theme.glow.opacity(appearance.style == .neon ? 0.46 : 0.22)
                : Color.black.opacity(0.20),
            radius: appearance.glowing || appearance.style == .neon ? 13 : 11,
            x: 0,
            y: 5
        )
    }
}

struct NSV3ChatReplyPreview: Equatable {
    let author: String
    let text: String
}

/// One chat bubble. Keeping the timestamp beside the text (instead of a
/// Spacer in a second row) lets short bubbles hug their content and stops
/// "Hola" from becoming a full-width bar.
struct NSV3ChatBubbleContent: View {
    let text: String
    let time: String
    let mine: Bool
    let appearance: NSV3BubbleAppearance
    let badge: String?
    let reply: NSV3ChatReplyPreview?
    let attachments: [NSV3CommunityAttachment]
    let downloadingAttachmentID: String?
    let onAttachmentTap: ((NSV3CommunityAttachment) -> Void)?

    init(
        text: String,
        time: String,
        mine: Bool,
        appearance: NSV3BubbleAppearance,
        badge: String? = nil,
        reply: NSV3ChatReplyPreview? = nil,
        attachments: [NSV3CommunityAttachment] = [],
        downloadingAttachmentID: String? = nil,
        onAttachmentTap: ((NSV3CommunityAttachment) -> Void)? = nil
    ) {
        self.text = text
        self.time = time
        self.mine = mine
        self.appearance = appearance
        self.badge = badge
        self.reply = reply
        self.attachments = attachments
        self.downloadingAttachmentID = downloadingAttachmentID
        self.onAttachmentTap = onAttachmentTap
    }

    private var photos: [NSV3CommunityAttachment] {
        attachments.filter(\.isPhoto)
    }

    private var files: [NSV3CommunityAttachment] {
        attachments.filter { !$0.isPhoto }
    }

    var body: some View {
        let shape = NSV3ChatBubbleShape(mine: mine)
        VStack(alignment: .leading, spacing: 6) {
            if let badge {
                Text(badge)
                    .font(.system(size: 8, weight: .heavy))
                    .tracking(0.6)
                    .foregroundStyle(appearance.theme.top.opacity(0.95))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
            }
            if let reply {
                replyCard(reply)
            }
            if !photos.isEmpty {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 5),
                        GridItem(.flexible(), spacing: 5)
                    ],
                    spacing: 5
                ) {
                    ForEach(photos) { attachment in
                        photoThumbnail(attachment)
                    }
                }
                .frame(width: 224)
            }
            ForEach(files) { attachment in
                fileCard(attachment)
            }
            if !text.isEmpty {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(text)
                        .font(.system(size: 13.5))
                        .foregroundStyle(.white.opacity(0.97))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .layoutPriority(1)
                    Text(time)
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundStyle(.white.opacity(mine ? 0.64 : 0.42))
                        .fixedSize(horizontal: true, vertical: false)
                }
            } else {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Text(time)
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundStyle(.white.opacity(mine ? 0.64 : 0.42))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 7)
        .background {
            NSV3ChatBubbleBackground(mine: mine, appearance: appearance, shape: shape)
        }
    }

    private func replyCard(_ reply: NSV3ChatReplyPreview) -> some View {
        HStack(alignment: .top, spacing: 6) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(appearance.theme.top.opacity(0.85))
                .frame(width: 2.5)
            VStack(alignment: .leading, spacing: 1) {
                Text("↳ \(reply.author)")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.76))
                    .lineLimit(1)
                Text(reply.text)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.56))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.white.opacity(0.07))
        )
        .frame(maxWidth: 224, alignment: .leading)
    }

    private func photoThumbnail(_ attachment: NSV3CommunityAttachment) -> some View {
        let url = attachment.url.flatMap { URL(string: $0) }
        return Button {
            onAttachmentTap?(attachment)
        } label: {
            ZStack {
                Color.white.opacity(0.07)
                if let url {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            Image(systemName: "photo")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.42))
                        case .empty:
                            ProgressView().tint(.white)
                        @unknown default:
                            Color.clear
                        }
                    }
                } else {
                    ProgressView().tint(.white)
                }
                if downloadingAttachmentID == attachment.id {
                    Color.black.opacity(0.32)
                    ProgressView().tint(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 112)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7)
            )
            .overlay(alignment: .bottomTrailing) {
                if downloadingAttachmentID != attachment.id {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.82))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .padding(6)
                }
            }
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(url == nil || downloadingAttachmentID != nil)
        .accessibilityLabel(NSV3CommunityText.s("Abrir foto \(attachment.name)", "Open photo \(attachment.name)"))
    }

    private func fileCard(_ attachment: NSV3CommunityAttachment) -> some View {
        let downloading = downloadingAttachmentID == attachment.id
        return Button {
            onAttachmentTap?(attachment)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: fileSymbol(attachment))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.86))
                    .frame(width: 32, height: 36)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(attachment.name)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(byteLabel(attachment.bytes))
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.46))
                }
                Spacer(minLength: 4)
                if downloading {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: attachment.url == nil ? "clock" : "arrow.down.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white.opacity(attachment.url == nil ? 0.35 : 0.72))
                }
            }
            .padding(8)
            .frame(width: 224, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color.white.opacity(0.065))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
            )
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(attachment.url == nil || downloadingAttachmentID != nil)
        .accessibilityLabel(NSV3CommunityText.s("Abrir archivo \(attachment.name)", "Open file \(attachment.name)"))
    }

    private func fileSymbol(_ attachment: NSV3CommunityAttachment) -> String {
        let mime = attachment.mime.lowercased()
        let ext = (attachment.name as NSString).pathExtension.lowercased()
        if mime.contains("pdf") || ext == "pdf" { return "doc.text.fill" }
        if mime.contains("spreadsheet") || mime.contains("ms-excel") || ["xls", "xlsx", "csv"].contains(ext) {
            return "tablecells.fill"
        }
        if mime.contains("presentation") || mime.contains("ms-powerpoint") || ["ppt", "pptx"].contains(ext) {
            return "play.rectangle.fill"
        }
        if mime.contains("zip") || ext == "zip" { return "archivebox.fill" }
        if mime.hasPrefix("image/") { return "photo.fill" }
        return "doc.fill"
    }

    private func byteLabel(_ bytes: Int) -> String {
        if bytes >= 1_000_000 { return String(format: "%.1f MB", Double(bytes) / 1_000_000) }
        if bytes >= 1_000 { return String(format: "%.0f KB", Double(bytes) / 1_000) }
        return "\(bytes) B"
    }
}

struct NSV3BubbleAppearanceSheet: View {
    var accent: Color = NSV3Theme.activeGreen
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nsv3.community.bubbleTheme") private var themeRaw = NSV3BubbleTheme.mint.rawValue
    @AppStorage("nsv3.community.bubbleGlass") private var glass = 0.56
    @AppStorage("nsv3.community.bubbleGlow") private var glowing = true
    @AppStorage("nsv3.community.bubbleStyle") private var styleRaw = NSV3BubbleStyle.glass.rawValue

    private var theme: NSV3BubbleTheme {
        NSV3BubbleTheme(rawValue: themeRaw) ?? .mint
    }

    private var appearance: NSV3BubbleAppearance {
        NSV3BubbleAppearance(
            theme: theme,
            glass: glass,
            glowing: glowing,
            style: NSV3BubbleStyle(rawValue: styleRaw) ?? .glass
        )
    }

    private let themeColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                NSV3LiquidSheetBackground(accent: accent)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(NSV3CommunityText.s("COMUNIDAD · TU ESTILO", "COMMUNITY · YOUR STYLE"))
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(accent)
                            Text(NSV3CommunityText.s("Apariencia de burbujas", "Bubble appearance"))
                                .font(.system(size: 28, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text(NSV3CommunityText.s(
                                "Tu estilo se guarda en tu perfil y los demás lo verán en tus mensajes.",
                                "Your style is saved to your profile and others will see it on your messages."
                            ))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.58))
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        preview
                        colorPicker
                        stylePicker
                        glassControls
                        resetRow
                    }
                    .padding(20)
                    .padding(.bottom, 26)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(NSV3CommunityText.s("Burbujas", "Bubbles"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSV3CommunityText.s("Listo", "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .nsv3GlassPresentation()
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(NSV3CommunityText.s("VISTA PREVIA", "PREVIEW"))
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.46))
            HStack {
                Spacer(minLength: 46)
                NSV3ChatBubbleContent(
                    text: NSV3CommunityText.s("Hola 👋", "Hello 👋"),
                    time: "10:24",
                    mine: true,
                    appearance: appearance
                )
            }
            HStack {
                NSV3ChatBubbleContent(
                    text: NSV3CommunityText.s(
                        "Así se verá un mensaje un poco más largo cuando uses este estilo.",
                        "This is how a longer message will look with this style."
                    ),
                    time: "10:24",
                    mine: true,
                    appearance: appearance
                )
                Spacer(minLength: 20)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7)
        )
    }

    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSV3CommunityText.s("COLOR", "COLOR"))
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.46))
            LazyVGrid(columns: themeColumns, spacing: 8) {
                ForEach(NSV3BubbleTheme.allCases) { item in
                    let selected = item == theme
                    Button {
                        themeRaw = item.rawValue
                        NSV3Haptics.light()
                    } label: {
                        VStack(spacing: 5) {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [item.top, item.bottom],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 34, height: 34)
                                .overlay(
                                    Circle().strokeBorder(
                                        Color.white.opacity(selected ? 0.92 : 0.26),
                                        lineWidth: selected ? 1.5 : 0.7
                                    )
                                )
                                .shadow(color: item.glow.opacity(selected ? 0.45 : 0.16), radius: selected ? 9 : 5)
                            Text(item.title)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(selected ? 0.95 : 0.60))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(Color.white.opacity(selected ? 0.14 : 0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .strokeBorder(Color.white.opacity(selected ? 0.34 : 0.08), lineWidth: 0.7)
                        )
                    }
                    .buttonStyle(NSV3PressStyle())
                    .accessibilityLabel(item.title)
                }
            }
        }
    }

    private var glassControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(NSV3CommunityText.s("INTENSIDAD DEL VIDRIO", "GLASS INTENSITY"))
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.46))
                Spacer()
                Text("\(Int((glass * 100).rounded()))%")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.72))
            }
            Slider(value: $glass, in: 0.22...0.78, step: 0.02)
                .tint(theme.top)
            HStack {
                Text(NSV3CommunityText.s("Más transparente", "More transparent"))
                Spacer()
                Text(NSV3CommunityText.s("Más color", "More color"))
            }
            .font(.system(size: 9.5))
            .foregroundStyle(.white.opacity(0.40))
            Toggle(isOn: $glowing) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(NSV3CommunityText.s("Brillo exterior", "Outer glow"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.86))
                    Text(NSV3CommunityText.s("Un halo suave del color elegido", "A soft halo in your chosen color"))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.44))
                }
            }
            .tint(theme.top)
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .fill(Color.white.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
        )
    }

    private var stylePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSV3CommunityText.s("TIPO DE BURBUJA", "BUBBLE TYPE"))
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.46))
            HStack(spacing: 8) {
                ForEach(NSV3BubbleStyle.allCases) { item in
                    let selected = (NSV3BubbleStyle(rawValue: styleRaw) ?? .glass) == item
                    Button {
                        styleRaw = item.rawValue
                        NSV3Haptics.light()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: bubbleStyleIcon(item))
                                .font(.system(size: 15, weight: .semibold))
                            Text(item.title)
                                .font(.system(size: 10.5, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.white.opacity(selected ? 0.96 : 0.62))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            Capsule().fill(selected ? theme.top.opacity(0.42) : Color.white.opacity(0.05))
                        )
                        .overlay(
                            Capsule().strokeBorder(Color.white.opacity(selected ? 0.34 : 0.09), lineWidth: 0.7)
                        )
                    }
                    .buttonStyle(NSV3PressStyle())
                    .accessibilityLabel(item.title)
                }
            }
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .fill(Color.white.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
        )
    }

    private func bubbleStyleIcon(_ style: NSV3BubbleStyle) -> String {
        switch style {
        case .glass: return "drop.fill"
        case .solid: return "circle.fill"
        case .neon: return "sparkles"
        }
    }

    private var resetRow: some View {
        Button {
            themeRaw = NSV3BubbleTheme.mint.rawValue
            glass = 0.56
            glowing = true
            styleRaw = NSV3BubbleStyle.glass.rawValue
            NSV3Haptics.light()
        } label: {
            Label(
                NSV3CommunityText.s("Restablecer apariencia", "Reset appearance"),
                systemImage: "arrow.counterclockwise"
            )
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.white.opacity(0.74))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
        }
        .buttonStyle(NSV3PressStyle())
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
        )
    }
}

struct NSV3ChatBubbleShape: Shape {
    let mine: Bool

    func path(in rect: CGRect) -> Path {
        let topLeading: CGFloat = 22
        let topTrailing: CGFloat = 22
        let bottomTrailing: CGFloat = mine ? 6 : 22
        let bottomLeading: CGFloat = mine ? 22 : 6
        let radiusTL = min(topLeading, min(rect.width, rect.height) / 2)
        let radiusTR = min(topTrailing, min(rect.width, rect.height) / 2)
        let radiusBR = min(bottomTrailing, min(rect.width, rect.height) / 2)
        let radiusBL = min(bottomLeading, min(rect.width, rect.height) / 2)

        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radiusTL, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radiusTR, y: rect.minY))
        path.addArc(
            center: CGPoint(x: rect.maxX - radiusTR, y: rect.minY + radiusTR),
            radius: radiusTR,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radiusBR))
        path.addArc(
            center: CGPoint(x: rect.maxX - radiusBR, y: rect.maxY - radiusBR),
            radius: radiusBR,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.minX + radiusBL, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + radiusBL, y: rect.maxY - radiusBL),
            radius: radiusBL,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radiusTL))
        path.addArc(
            center: CGPoint(x: rect.minX + radiusTL, y: rect.minY + radiusTL),
            radius: radiusTL,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

// MARK: - Kit
struct NSV3CommunityKitView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject var model: NSV3CommunityModel
    let accent: Color
    let onOpenMenu: () -> Void
    let onOpenTool: (NSV3KitTool) -> Void

    private var filteredTools: [NSV3KitTool] {
        let query = model.kitSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return NSV3CommunityDemo.tools.filter { tool in
            let categoryMatches = model.kitCategory == .all || tool.category == model.kitCategory
            let searchMatches = query.isEmpty
                || tool.name.lowercased().contains(query)
                || tool.summary.lowercased().contains(query)
            return categoryMatches && searchMatches
        }
    }

    private var counts: (available: Int, locked: Int) {
        let available = NSV3CommunityDemo.tools.filter { $0.availability(in: appState).isAvailable }.count
        return (available, NSV3CommunityDemo.tools.count - available)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                NSV3CommunityMenuRow(onOpenMenu: onOpenMenu)
                NSV3CommunityPageHeader(
                    eyebrow: "",
                    title: "Kit",
                    subtitle: NSV3CommunityText.s(
                        "Mejoras para tu iPhone, con compatibilidad real.",
                        "Upgrades for your iPhone, with real compatibility."
                    ),
                    icon: "wrench.and.screwdriver.fill",
                    tint: accent
                )
                deviceStatusCard
                searchBox
                categoryChips
                NSV3CommunityLabel(
                    title: NSV3CommunityText.s("HERRAMIENTAS", "TOOLS"),
                    trailing: NSV3CommunityText.s("\(filteredTools.count) RESULTADOS", "\(filteredTools.count) RESULTS")
                )
                if filteredTools.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 9) {
                        ForEach(filteredTools) { tool in
                            toolRow(tool)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 132)
        }
        .scrollIndicators(.hidden)
    }

    private var deviceStatusCard: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "iphone")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 34, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(accent.opacity(0.14))
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text("iPhone · iOS \(AppInfo.osVersion)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(SandboxAccess.backend.displayName) · \(AppInfo.machineName)")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.50))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                NSV3CommunityBadge(text: "\(counts.available) OK", tint: NSV3Theme.activeGreen)
                NSV3CommunityBadge(text: "\(counts.locked) \(NSV3CommunityText.s("BLOQUEADAS", "BLOCKED"))", tint: NSV3Theme.alertRed)
            }
            Text(NSV3CommunityText.s(
                "Los estados se calculan con el acceso real de esta build. Las herramientas compatibles abren su configuración; las bloqueadas explican el motivo y no permiten aplicar cambios.",
                "States come from this build's real access. Compatible tools open their configuration; blocked tools explain why and cannot apply changes."
            ))
            .font(.system(size: 9.5))
            .foregroundStyle(.white.opacity(0.42))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .nsv3Glass(radius: 22)
    }

    private var searchBox: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.42))
            TextField(
                NSV3CommunityText.s("Buscar herramienta…", "Search tools…"),
                text: $model.kitSearch
            )
            .font(.system(size: 12.5))
            .foregroundStyle(.white)
            .tint(accent)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            if !model.kitSearch.isEmpty {
                Button {
                    model.kitSearch = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.40))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(NSV3CommunityText.s("Limpiar búsqueda", "Clear search"))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(
            Capsule().fill(Color.black.opacity(0.18))
        )
        .overlay(
            Capsule().strokeBorder(Color.white.opacity(0.11), lineWidth: 0.8)
        )
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(NSV3KitCategory.allCases) { category in
                    let selected = category == model.kitCategory
                    Button {
                        NSV3Haptics.light()
                        model.kitCategory = category
                    } label: {
                        Text(category.title)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected ? Color.white : Color.white.opacity(0.52))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Capsule().fill(selected ? accent.opacity(0.82) : Color.white.opacity(0.055))
                            )
                            .overlay(
                                Capsule().strokeBorder(Color.white.opacity(selected ? 0.26 : 0.09), lineWidth: 0.7)
                            )
                    }
                    .buttonStyle(NSV3PressStyle())
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white.opacity(0.30))
            Text(NSV3CommunityText.s("No hay herramientas con ese filtro.", "No tools match that filter."))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.60))
            Button {
                model.kitSearch = ""
                model.kitCategory = .all
            } label: {
                Text(NSV3CommunityText.s("Limpiar filtros", "Clear filters"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(accent.opacity(0.14)))
            }
            .buttonStyle(NSV3PressStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .nsv3Glass(radius: 22)
    }

    private func toolRow(_ tool: NSV3KitTool) -> some View {
        let availability = tool.availability(in: appState)
        let tint = availability.isAvailable ? NSV3Theme.activeGreen : NSV3Theme.alertRed
        return Button {
            NSV3Haptics.light()
            onOpenTool(tool)
        } label: {
            HStack(spacing: 11) {
                Image(systemName: tool.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(availability.isAvailable ? Color.white.opacity(0.86) : tint)
                    .frame(width: 42, height: 42)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(availability.isAvailable ? Color.white.opacity(0.07) : tint.opacity(0.10))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(tool.name)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    Text(tool.summary)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    NSV3CommunityBadge(text: availability.label, tint: tint)
                        .padding(.top, 1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.28))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 22)
        .accessibilityIdentifier("nsv3.community.kit.tool.\(tool.id)")
    }
}

// MARK: - Guides
struct NSV3CommunityGuidesView: View {
    let accent: Color
    let onOpenMenu: () -> Void
    let onOpenGuide: (NSV3CommunityGuide) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                NSV3CommunityMenuRow(onOpenMenu: onOpenMenu)
                NSV3CommunityPageHeader(
                    eyebrow: "",
                    title: NSV3CommunityText.s("Guías", "Guides"),
                    subtitle: NSV3CommunityText.s(
                        "Aprende a usar Kit y Comunidad paso a paso.",
                        "Learn to use Kit and Community step by step."
                    ),
                    icon: "book.fill",
                    tint: Color(red: 1.0, green: 0.75, blue: 0.45)
                )
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(NSV3Theme.activeGreen)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSV3CommunityText.s("Contenido práctico", "Practical content"))
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text(NSV3CommunityText.s(
                            "Cada guía enlaza con su herramienta en Kit.",
                            "Every guide links to its tool in Kit."
                        ))
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.52))
                    }
                    Spacer(minLength: 4)
                    NSV3CommunityBadge(
                        text: NSV3CommunityText.s("\(NSV3CommunityDemo.guides.count) guías", "\(NSV3CommunityDemo.guides.count) guides"),
                        tint: .white.opacity(0.65),
                        dot: false
                    )
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .nsv3Glass(radius: 22)
                NSV3CommunityLabel(
                    title: NSV3CommunityText.s("APRENDE", "LEARN"),
                    trailing: NSV3CommunityText.s("PASO A PASO", "STEP BY STEP")
                )
                VStack(spacing: 10) {
                    ForEach(NSV3CommunityDemo.guides) { guide in
                        guideCard(guide)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 132)
        }
        .scrollIndicators(.hidden)
    }

    private func guideCard(_ guide: NSV3CommunityGuide) -> some View {
        Button {
            NSV3Haptics.light()
            onOpenGuide(guide)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: guide.icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: guide.colors,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.26), lineWidth: 0.8)
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(guide.category.uppercased()) · \(guide.minutes) MIN")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(NSV3Theme.activeGreen)
                    Text(guide.title)
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(guide.subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 4) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 8.5, weight: .semibold))
                        Text(NSV3CommunityText.s("Paso a paso", "Step by step"))
                            .font(.system(size: 9.5))
                    }
                    .foregroundStyle(.white.opacity(0.36))
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.28))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 22)
        .accessibilityIdentifier("nsv3.community.guide.\(guide.id)")
    }
}

struct NSV3CommunityGuideSheet: View {
    let guide: NSV3CommunityGuide
    let tool: NSV3KitTool?
    let toolAvailable: Bool
    @ObservedObject var model: NSV3CommunityModel
    let onOpenTool: () -> Void
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: NSV3AuthSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(NSV3CommunityText.s("GUÍA DE NS V3", "NS V3 GUIDE"))
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.25)
                        .foregroundStyle(.white.opacity(0.50))
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.72))
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(NSV3PressStyle())
                    .accessibilityLabel(NSV3CommunityText.s("Cerrar guía", "Close guide"))
                }
                hero
                VStack(alignment: .leading, spacing: 4) {
                    Text(guide.title)
                        .font(.system(size: 27, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(guide.subtitle)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white.opacity(0.58))
                        .fixedSize(horizontal: false, vertical: true)
                }
                NSV3CommunityLabel(
                    title: NSV3CommunityText.s("PASOS", "STEPS"),
                    trailing: NSV3CommunityText.s("\(guide.steps.count) PASOS", "\(guide.steps.count) STEPS")
                )
                VStack(spacing: 9) {
                    ForEach(Array(guide.steps.enumerated()), id: \.element.id) { index, step in
                        HStack(alignment: .top, spacing: 11) {
                            Text("\(index + 1)")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(guide.colors[0].opacity(0.82)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.title)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                                Text(step.body)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(.white.opacity(0.60))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 2)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .nsv3Glass(radius: 20)
                    }
                }
                completionButton
                if let progressError = model.progressError {
                    Text(progressError)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(NSV3Theme.alertRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("nsv3.community.guide.error")
                }
                if let tool {
                    toolCard(tool)
                }
                Button {
                    dismiss()
                } label: {
                    Text(NSV3CommunityText.s("Cerrar", "Close"))
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color.white.opacity(0.07)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.7))
                }
                .buttonStyle(NSV3PressStyle())
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(NSV3LiquidSheetBackground(accent: guide.colors[0]))
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .nsv3GlassPresentation()
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: guide.colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 142)
            Image(systemName: guide.icon)
                .font(.system(size: 67, weight: .semibold))
                .foregroundStyle(.white.opacity(0.16))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("\(guide.category.uppercased()) · \(guide.minutes) MIN")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.9)
                }
                .foregroundStyle(.white.opacity(0.82))
                Text(guide.title)
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
            .padding(16)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.9)
        )
    }

    private var completionButton: some View {
        let completed = model.completedGuides.contains(guide.id)
        let updating = model.updatingTutorialIDs.contains(guide.id)
        return Button {
            NSV3Haptics.light()
            Task {
                await model.setTutorial(guide.id, completed: !completed, session: auth.session)
            }
        } label: {
            HStack(spacing: 7) {
                if updating {
                    NSV3GlassSpinner(size: 14, lineWidth: 1.8, tint: .white)
                } else {
                    Image(systemName: completed ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(completed
                     ? NSV3CommunityText.s("Guía completada", "Guide completed")
                     : NSV3CommunityText.s("Marcar como completada", "Mark as completed"))
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(completed ? NSV3Theme.activeGreen : Color.white.opacity(0.72))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Capsule().fill(Color.white.opacity(0.055)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7))
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(updating)
        .opacity(updating ? 0.65 : 1)
    }

    private func toolCard(_ tool: NSV3KitTool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: tool.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(toolAvailable ? NSV3Theme.activeGreen : NSV3Theme.alertRed)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(tool.name)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                    Text(toolAvailable
                         ? NSV3CommunityText.s("Compatible con tu iPhone", "Compatible with your iPhone")
                         : NSV3CommunityText.s("No disponible en tu iPhone", "Not available on your iPhone"))
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.48))
                }
                Spacer(minLength: 4)
                NSV3CommunityBadge(
                    text: toolAvailable
                        ? NSV3CommunityText.s("Compatible", "Compatible")
                        : NSV3CommunityText.s("Bloqueada", "Blocked"),
                    tint: toolAvailable ? NSV3Theme.activeGreen : NSV3Theme.alertRed
                )
            }
            Text(tool.requirement)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.52))
                .fixedSize(horizontal: false, vertical: true)
            Button {
                dismiss()
                onOpenTool()
            } label: {
                HStack(spacing: 6) {
                    Text(toolAvailable
                         ? NSV3CommunityText.s("Abrir en Kit", "Open in Kit")
                         : NSV3CommunityText.s("Ver en Kit", "View in Kit"))
                        .font(.system(size: 12, weight: .bold))
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(Capsule().fill(NSV3Theme.activeGreen.opacity(toolAvailable ? 0.24 : 0.10)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.13), lineWidth: 0.7))
            }
            .buttonStyle(NSV3PressStyle())
        }
        .padding(12)
        .nsv3Glass(radius: 22)
    }
}

// MARK: - Blocked tool details
struct NSV3CommunityBlockedToolSheet: View {
    let tool: NSV3KitTool
    let reason: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    Text("KIT · \(tool.category.title.uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.15)
                        .foregroundStyle(NSV3Theme.activeGreen)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.72))
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(NSV3PressStyle())
                    .accessibilityLabel(NSV3CommunityText.s("Cerrar", "Close"))
                }
                Text(tool.name)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                HStack(alignment: .top, spacing: 11) {
                    Image(systemName: tool.icon)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(Color.white.opacity(0.07))
                        )
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tool.summary)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.84))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(tool.requirement)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.48))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 2)
                }
                .padding(12)
                .nsv3Glass(radius: 22)

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 7) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 13, weight: .bold))
                        Text(NSV3CommunityText.s("Bloqueado en tu iPhone", "Locked on your iPhone"))
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(NSV3Theme.alertRed)
                    Text(reason)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.74))
                        .fixedSize(horizontal: false, vertical: true)
                    if SandboxAccess.backend != .unsupported, !SandboxAccess.systemGroupWritable {
                        Text(NSV3CommunityText.s(
                            "Tu iPhone está en iOS \(AppInfo.osVersion) con \(SandboxAccess.backend.displayName). Ese acceso solo llega a contenedores de apps.",
                            "Your iPhone runs iOS \(AppInfo.osVersion) with \(SandboxAccess.backend.displayName). That access only reaches app containers."
                        ))
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.44))
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 21, style: .continuous)
                        .fill(NSV3Theme.alertRed.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 21, style: .continuous)
                        .strokeBorder(NSV3Theme.alertRed.opacity(0.28), lineWidth: 0.8)
                )

                Text(NSV3CommunityText.s("OPCIONES BLOQUEADAS", "LOCKED OPTIONS"))
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.38))
                HStack(spacing: 7) {
                    ForEach(lockedOptionNames, id: \.self) { option in
                        Text(option)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.36))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.white.opacity(0.045)))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6))
                    }
                }

                Text(NSV3CommunityText.s("No disponible en tu iOS", "Not available on your iOS"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.46))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(Color.white.opacity(0.06)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.7))

                Button {
                    dismiss()
                } label: {
                    Text(NSV3CommunityText.s("Cerrar", "Close"))
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(Color.white.opacity(0.05)))
                }
                .buttonStyle(NSV3PressStyle())
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(NSV3LiquidSheetBackground(accent: NSV3Theme.activeGreen))
        .preferredColorScheme(.dark)
        .presentationDetents([.fraction(0.78)])
        .presentationDragIndicator(.visible)
        .nsv3GlassPresentation()
    }

    private var lockedOptionNames: [String] {
        switch tool.id {
        case "mobilegestalt":
            return NSV3CommunityText.isSpanish
                ? ["Pantalla", "Cámara", "Salud", "Inteligencia", "Avanzado"]
                : ["Display", "Camera", "Health", "Intelligence", "Advanced"]
        case "region":
            return NSV3CommunityText.isSpanish
                ? ["Región", "Modelo", "Siri AI"]
                : ["Region", "Model", "Siri AI"]
        case "supervised":
            return NSV3CommunityText.isSpanish
                ? ["Activar", "Desactivar", "Limpiar"]
                : ["Enable", "Disable", "Clean"]
        case "lockscreen":
            return NSV3CommunityText.isSpanish
                ? ["Texto de bloqueo", "Asset Tag"]
                : ["Lock screen text", "Asset Tag"]
        default:
            return [NSV3CommunityText.s("Aplicar", "Apply")]
        }
    }
}

// MARK: - Real tool host
struct NSV3CommunityToolHost: View {
    let tool: NSV3KitTool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if tool.id == "wallpapers" {
                WallpaperLabView()
                    .safeAreaInset(edge: .bottom) {
                        Button {
                            dismiss()
                        } label: {
                            Label(NSV3CommunityText.s("Cerrar", "Close"), systemImage: "xmark.circle.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.white.opacity(0.10)))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.8))
                        }
                        .buttonStyle(NSV3PressStyle())
                        .padding(.vertical, 7)
                        .padding(.horizontal, 20)
                    }
            } else {
                NavigationStack {
                    destination
                        .navigationTitle(tool.name)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(NSV3CommunityText.s("Cerrar", "Close")) {
                                    dismiss()
                                }
                                .font(.system(size: 13, weight: .semibold))
                            }
                        }
                    }
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var destination: some View {
        switch tool.id {
        case "keypad":
            KeypadThemeView()
        case "appaudio", "notifications":
            NotificationSoundView()
        case "wallpapers":
            WallpaperLabView()
        case "launchartwork":
            LaunchArtworkView()
        case "mobilegestalt":
            MobileGestaltEditorView()
        case "region":
            GestaltRegionView()
        case "supervised":
            SupervisedModeView()
        case "lockscreen":
            NSV3LockScreenTextView()
        default:
            VStack(spacing: 10) {
                Image(systemName: "wrench.and.screwdriver")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.50))
                Text(NSV3CommunityText.s("Herramienta no disponible", "Tool unavailable"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Lock Screen Text tool
struct NSV3LockScreenTextView: View {
    @State private var footnote = ""
    @State private var assetTag = ""
    @State private var isLoading = true
    @State private var isWorking = false
    @State private var message: String?
    @State private var messageIsError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(NSV3CommunityText.s("Texto de bloqueo", "Lock screen text"))
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(NSV3CommunityText.s(
                        "Escribe un texto de una línea al pie de la pantalla de bloqueo y, si quieres, un Asset Tag. Se guarda una copia del archivo antes de escribir.",
                        "Write a single-line footnote at the bottom of the lock screen and, optionally, an Asset Tag. A backup of the file is saved before writing."
                    ))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.56))
                    .fixedSize(horizontal: false, vertical: true)
                }
                field(title: "LockScreenFootnote", text: $footnote)
                field(title: "Asset Tag", text: $assetTag)
                if let message {
                    Text(message)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(messageIsError ? NSV3Theme.alertRed : NSV3Theme.activeGreen)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    apply()
                } label: {
                    HStack(spacing: 7) {
                        if isWorking {
                            NSV3GlassSpinner(size: 15, lineWidth: 1.8, tint: .white)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        Text(NSV3CommunityText.s("Aplicar cambios", "Apply changes"))
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        Capsule().fill(
                            LinearGradient(
                                colors: [NSV3Theme.activeGreen.opacity(0.86), NSV3Theme.activeGreen.opacity(0.50)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.24), lineWidth: 0.8))
                }
                .buttonStyle(NSV3PressStyle())
                .disabled(isWorking || isLoading)
                .opacity(isWorking || isLoading ? 0.6 : 1)
                Text(NSV3CommunityText.s(
                    "El texto puede tardar en verse hasta el siguiente bloqueo/desbloqueo o un respring.",
                    "The text may not appear until the next lock/unlock or a respring."
                ))
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.40))
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            DispatchQueue.main.async {
                footnote = (try? SystemSettingsService.currentFootnote()) ?? ""
                assetTag = SystemSettingsService.currentAssetTag() ?? ""
                isLoading = false
            }
        }
    }

    private func field(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(.white.opacity(0.42))
            TextField(title, text: text)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .tint(NSV3Theme.activeGreen)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.055)))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8))
        }
    }

    private func apply() {
        isWorking = true
        message = nil
        messageIsError = false
        let footnoteValue = footnote.trimmingCharacters(in: .whitespacesAndNewlines)
        let assetValue = assetTag.trimmingCharacters(in: .whitespacesAndNewlines)
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try SystemSettingsService.apply(footnoteValue.isEmpty ? nil : footnoteValue)
                try SystemSettingsService.applyAssetTag(assetValue.isEmpty ? nil : assetValue)
                DispatchQueue.main.async {
                    isWorking = false
                    message = NSV3CommunityText.s("Cambios aplicados.", "Changes applied.")
                    messageIsError = false
                }
            } catch {
                DispatchQueue.main.async {
                    isWorking = false
                    message = NSV3CommunityText.s(
                        "No se pudo escribir el archivo del sistema. Comprueba el acceso e inténtalo de nuevo.",
                        "Could not write the system file. Check access and try again."
                    )
                    messageIsError = true
                }
            }
        }
    }
}

// MARK: - Public profile
struct NSV3CommunityProfileGuideSheet: View {
    @EnvironmentObject private var auth: NSV3AuthSession
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model: NSV3CommunityModel
    let accent: Color
    let onComplete: () -> Void

    @AppStorage("nsv3.profileName") private var profileName = ""
    @AppStorage("nsv3.avatarRevision") private var avatarRevision = 0.0
    @State private var name = ""
    @State private var username = ""
    @State private var avatarItem: PhotosPickerItem?
    @State private var pickedAvatar: Data?
    @State private var showBannerEditor = false
    @State private var busy = false
    @State private var errorMessage: String?

    private var previewAvatarData: Data? {
        pickedAvatar ?? NSV3ProfileStore.avatarData()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NSV3LiquidSheetBackground(accent: accent)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(NSV3CommunityText.s("TU PERFIL DE COMUNIDAD", "YOUR COMMUNITY PROFILE"))
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(accent)
                            Text(NSV3CommunityText.s("Que te conozcan", "Let people know you"))
                                .font(.system(size: 31, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text(NSV3CommunityText.s(
                                "Elige tu nombre, tu @usuario, tu foto y tu banner. Puedes usar los valores actuales y cambiarlos después.",
                                "Choose your name, @username, photo and banner. You can keep the current values and change them later."
                            ))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.60))
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        bannerPicker
                        avatarPicker

                        VStack(alignment: .leading, spacing: 6) {
                            Text(NSV3CommunityText.s("NOMBRE VISIBLE", "DISPLAY NAME"))
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(.white.opacity(0.46))
                            TextField(NSV3CommunityText.s("Tu nombre", "Your name"), text: $name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .tint(accent)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()
                                .padding(.horizontal, 13)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                                        .fill(Color.white.opacity(0.065))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.13), lineWidth: 0.7)
                                )
                            Text(NSV3CommunityText.s(
                                "Los nombres oficiales y las variantes parecidas están reservados en la comunidad.",
                                "Official names and similar variants are reserved in the community."
                            ))
                            .font(.system(size: 9.5))
                            .foregroundStyle(.white.opacity(0.42))
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(NSV3CommunityText.s("@USUARIO", "@USERNAME"))
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(.white.opacity(0.46))
                            TextField(NSV3CommunityText.s("tu_usuario", "your_username"), text: $username)
                                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white)
                                .tint(accent)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.asciiCapable)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                                        .fill(Color.white.opacity(0.065))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.13), lineWidth: 0.7)
                                )
                            Text(NSV3CommunityText.s(
                                "De 3 a 20 letras minúsculas, números o guion bajo. Es único y sirve para identificar tu cuenta en los roles.",
                                "3 to 20 lowercase letters, numbers or underscores. It is unique and identifies your account for roles."
                            ))
                            .font(.system(size: 9.5))
                            .foregroundStyle(.white.opacity(0.42))
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(NSV3Theme.alertRed)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Button {
                            saveAndContinue()
                        } label: {
                            HStack(spacing: 8) {
                                if busy {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "checkmark.circle.fill")
                                }
                                Text(NSV3CommunityText.s("Guardar y entrar", "Save and continue"))
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                LinearGradient(
                                    colors: [accent.opacity(0.86), Color(red: 0.39, green: 0.30, blue: 0.95).opacity(0.72)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: Capsule()
                            )
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.30), lineWidth: 0.8))
                        }
                        .buttonStyle(NSV3PressStyle())
                        .disabled(busy || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Button {
                            useDefaults()
                        } label: {
                            Text(NSV3CommunityText.s("Entrar con los valores por defecto", "Continue with defaults"))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.76))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                        }
                        .buttonStyle(NSV3PressStyle())
                        .disabled(busy)
                    }
                    .padding(20)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSV3CommunityText.s("Más tarde", "Later")) { useDefaults() }
                        .disabled(busy)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .nsv3GlassPresentation()
        .interactiveDismissDisabled()
        .sheet(isPresented: $showBannerEditor) {
            NSV3ProfileBannerEditorSheet(accent: accent)
                .environmentObject(auth)
        }
        .onAppear {
            if name.isEmpty {
                name = model.ownDisplayName
            }
            if username.isEmpty {
                username = model.ownUsername
            }
        }
        .onChange(of: avatarItem) { item in
            guard let item else { return }
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self),
                   UIImage(data: data) != nil {
                    pickedAvatar = data
                }
                avatarItem = nil
            }
        }
    }

    private var bannerPicker: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(NSV3CommunityText.s("BANNER", "BANNER"))
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.46))
            ZStack(alignment: .topTrailing) {
                NSV3ProfileBannerView(
                    accent: accent,
                    colors: [accent, Color(red: 0.32, green: 0.36, blue: 0.96)],
                    cornerRadius: 24
                )
                Button {
                    showBannerEditor = true
                    NSV3Haptics.light()
                } label: {
                    Label(
                        NSV3CommunityText.s("Editar banner", "Edit banner"),
                        systemImage: "slider.horizontal.3"
                    )
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.26), lineWidth: 0.7))
                }
                .buttonStyle(NSV3PressStyle())
                .padding(10)
            }
        }
    }

    private var avatarPicker: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let data = previewAvatarData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        NSV3ProfileAvatar(size: 68)
                    }
                }
                .frame(width: 68, height: 68)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.60), lineWidth: 1.3))
                .shadow(color: accent.opacity(0.34), radius: 12, x: 0, y: 5)
                PhotosPicker(selection: $avatarItem, matching: .images) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 27, height: 27)
                        .background(accent, in: Circle())
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.52), lineWidth: 0.7))
                }
                .buttonStyle(NSV3PressStyle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(NSV3CommunityText.s("FOTO DE PERFIL", "PROFILE PHOTO"))
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.46))
                Text(NSV3CommunityText.s("Toca la cámara para cambiarla.", "Tap the camera to change it."))
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.60))
            }
        }
    }

    private func saveAndContinue() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = NSV3CommunityText.s("Escribe un nombre para continuar.", "Enter a name to continue.")
            return
        }
        busy = true
        errorMessage = nil
        Task { @MainActor in
            if trimmed != model.ownDisplayName {
                if let message = await model.updateDisplayName(session: auth.session, displayName: trimmed) {
                    errorMessage = message
                    busy = false
                    return
                }
            }
            let normalizedUsername = username
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "@", with: "")
                .lowercased()
            if !normalizedUsername.isEmpty, normalizedUsername != model.ownUsername {
                if let message = await model.updateUsername(
                    session: auth.session,
                    username: normalizedUsername
                ) {
                    errorMessage = message
                    busy = false
                    return
                }
            }
            do {
                if let pickedAvatar {
                    try NSV3ProfileStore.saveAvatar(pickedAvatar)
                    NSV3ProfileStore.markAvatarManual()
                    avatarRevision = Date().timeIntervalSince1970
                }
            } catch {
                errorMessage = NSV3CommunityText.s(
                    "No se pudieron guardar tus imágenes. Inténtalo de nuevo.",
                    "Your images could not be saved. Try again."
                )
                busy = false
                return
            }
            profileName = trimmed
            busy = false
            onComplete()
            dismiss()
        }
    }

    private func useDefaults() {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = model.ownDisplayName
        }
        profileName = name
        onComplete()
        dismiss()
    }
}

struct NSV3CommunityProfileSheet: View {
    let memberID: String
    let remoteMember: NSV3CommunityMember?
    var accent: Color = NSV3Theme.activeGreen
    var viewerRole: String = "member"
    var onSetRole: ((String) async -> String?)? = nil
    var onBubbleSettings: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: NSV3AuthSession
    @AppStorage("nsv3.profileName") private var profileName = ""
    @AppStorage("nsv3.discord.verified") private var discordVerified = false
    @AppStorage("nsv3.bannerRevision") private var bannerRevision = 0.0
    @State private var effectiveRole = "member"
    @State private var roleBusy = false
    @State private var roleError: String?
    @State private var showBannerEditor = false

    private var isMe: Bool { memberID == "me" }

    private var member: NSV3CommunityMember {
        remoteMember ?? NSV3CommunityDemo.member(memberID) ?? NSV3CommunityDemo.members[0]
    }

    private var displayName: String {
        guard isMe else { return member.name }
        let trimmed = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "YourName" : trimmed
    }

    private var role: String {
        switch effectiveRole {
        case "founder": return "Dev"
        case "moderator": return "Admin"
        default: return NSV3CommunityText.s("Miembro", "Member")
        }
    }

    private var bannerColors: [Color] {
        switch memberID {
        case "nova":
            return [Color(red: 0.16, green: 0.70, blue: 0.58), Color(red: 0.30, green: 0.38, blue: 0.93)]
        case "kairo":
            return [Color(red: 0.20, green: 0.58, blue: 0.95), Color(red: 0.52, green: 0.32, blue: 0.92)]
        case "luna":
            return [Color(red: 0.94, green: 0.36, blue: 0.70), Color(red: 0.48, green: 0.30, blue: 0.93)]
        case "dex":
            return [Color(red: 1.0, green: 0.58, blue: 0.28), Color(red: 0.66, green: 0.28, blue: 0.63)]
        default:
            return [Color(red: 0.18, green: 0.82, blue: 0.63), Color(red: 0.32, green: 0.42, blue: 0.98)]
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(NSV3CommunityText.s("COMUNIDAD · PERFIL PÚBLICO", "COMMUNITY · PUBLIC PROFILE"))
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.15)
                            .foregroundStyle(NSV3Theme.activeGreen)
                        Text(NSV3CommunityText.s("Perfil de \(displayName)", "\(displayName)'s profile"))
                            .font(.system(size: 25, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer(minLength: 4)
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.72))
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(NSV3PressStyle())
                    .accessibilityLabel(NSV3CommunityText.s("Cerrar perfil", "Close profile"))
                }

                VStack(alignment: .leading, spacing: 0) {
                    ZStack(alignment: .bottomLeading) {
                        if isMe {
                            NSV3ProfileBannerView(
                                accent: accent,
                                colors: bannerColors,
                                cornerRadius: 24
                            )
                            .id(bannerRevision)
                            .overlay(alignment: .topTrailing) {
                                Button {
                                    showBannerEditor = true
                                    NSV3Haptics.light()
                                } label: {
                                    Label(
                                        NSV3CommunityText.s("Editar banner", "Edit banner"),
                                        systemImage: "slider.horizontal.3"
                                    )
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 7)
                                    .background(.ultraThinMaterial, in: Capsule())
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.24), lineWidth: 0.7))
                                }
                                .buttonStyle(NSV3PressStyle())
                                .padding(10)
                            }
                        } else {
                            NSV3CommunityMemberBannerView(
                                member: member,
                                accent: accent,
                                colors: bannerColors,
                                cornerRadius: 24
                            )
                        }
                        NSV3CommunityAvatar(memberID: memberID, size: 76, member: member)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.72), lineWidth: 1.5))
                            .shadow(color: .black.opacity(0.30), radius: 13, x: 0, y: 7)
                            .padding(.leading, 16)
                            .offset(y: 38)
                    }
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .firstTextBaseline, spacing: 7) {
                            Text(displayName)
                                .font(.system(size: 23, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)
                            Text(role)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(NSV3Theme.activeGreen)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(NSV3Theme.activeGreen.opacity(0.13)))
                                .overlay(Capsule().strokeBorder(NSV3Theme.activeGreen.opacity(0.26), lineWidth: 0.6))
                            if (isMe && discordVerified) || member.verified {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color(red: 0.28, green: 0.72, blue: 1.0))
                            }
                            Spacer(minLength: 2)
                        }
                        .padding(.top, 43)
                        if !member.username.isEmpty {
                            Text("@\(member.username)")
                                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(accent.opacity(0.90))
                                .lineLimit(1)
                        }
                        Text(member.bio)
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.62))
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 8) {
                            statBox(value: "\(member.messages)", label: NSV3CommunityText.s("MENSAJES", "MESSAGES"))
                            statBox(value: "\(member.guides)", label: NSV3CommunityText.s("GUÍAS", "GUIDES"))
                            statBox(value: "\(member.achievements)", label: NSV3CommunityText.s("LOGROS", "ACHIEVEMENTS"))
                        }
                        HStack(spacing: 12) {
                            Label(member.joined, systemImage: "calendar")
                            Label(
                                NSV3CommunityText.s("Licencia NS V3 verificada", "NS V3 license verified"),
                                systemImage: "checkmark.seal.fill"
                            )
                        }
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.42))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 15)
                    .padding(.bottom, 14)
                }
                .nsv3Glass(radius: 24)

                if !isMe, viewerRole == "founder" {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 6) {
                            Image(systemName: "person.badge.key.fill")
                                .font(.system(size: 12, weight: .semibold))
                            Text(NSV3CommunityText.s("ROL EN LA COMUNIDAD", "COMMUNITY ROLE"))
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(1.05)
                            Spacer(minLength: 4)
                            if !member.username.isEmpty {
                                Text("@\(member.username)")
                                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.56))
                                    .lineLimit(1)
                            }
                        }
                        .foregroundStyle(.white.opacity(0.50))
                        HStack(spacing: 7) {
                            roleButton("member", title: NSV3CommunityText.s("Miembro", "Member"))
                            roleButton("moderator", title: "Admin")
                        }
                        if let roleError {
                            Text(roleError)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(NSV3Theme.alertRed)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.white.opacity(0.045))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                    )
                }

                if isMe, let onBubbleSettings {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                            onBubbleSettings()
                        }
                    } label: {
                        Label(
                            NSV3CommunityText.s("Apariencia de mis burbujas", "My bubble appearance"),
                            systemImage: "paintpalette.fill"
                        )
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                colors: [accent.opacity(0.60), Color(red: 0.42, green: 0.30, blue: 0.95).opacity(0.44)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: Capsule()
                        )
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8))
                    }
                    .buttonStyle(NSV3PressStyle())
                }

                Button {
                    dismiss()
                } label: {
                    Text(NSV3CommunityText.s("Cerrar", "Close"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Capsule().fill(Color.white.opacity(0.09)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7))
                }
                .buttonStyle(NSV3PressStyle())
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(NSV3LiquidSheetBackground(accent: accent))
        .preferredColorScheme(.dark)
        .presentationDetents([.fraction(0.78)])
        .presentationDragIndicator(.visible)
        .nsv3GlassPresentation()
        .sheet(isPresented: $showBannerEditor) {
            NSV3ProfileBannerEditorSheet(accent: accent)
                .environmentObject(auth)
        }
        .onAppear {
            effectiveRole = member.rawRole
        }
    }

    private func roleButton(_ raw: String, title: String) -> some View {
        let selected = effectiveRole == raw
        return Button {
            guard !roleBusy, !selected else { return }
            roleBusy = true
            roleError = nil
            Task { @MainActor in
                if let onSetRole, let error = await onSetRole(raw) {
                    roleError = error
                } else if onSetRole != nil {
                    effectiveRole = raw
                    NSV3Haptics.success()
                }
                roleBusy = false
            }
        } label: {
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(selected ? Color.white : Color.white.opacity(0.62))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    Capsule().fill(
                        selected
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [accent.opacity(0.80), accent.opacity(0.38)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            : AnyShapeStyle(Color.white.opacity(0.055))
                    )
                )
                .overlay(
                    Capsule().strokeBorder(Color.white.opacity(selected ? 0.30 : 0.09), lineWidth: 0.7)
                )
        }
        .buttonStyle(NSV3PressStyle())
        .disabled(roleBusy)
        .accessibilityLabel(title)
    }

    private func statBox(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 7.5, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(.white.opacity(0.42))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.white.opacity(0.045)))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6))
    }
}

// MARK: - Home mini player
struct NSV3HomeMiniPlayer: View {
    @EnvironmentObject private var music: NSV3MusicPlayer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let accent: Color
    let onOpenMusic: () -> Void

    private var progress: CGFloat {
        guard music.duration > 0 else { return 0 }
        return CGFloat(min(max(music.elapsed / music.duration, 0), 1))
    }

    private var status: String {
        if music.isLoadingTrack {
            return NSV3CommunityText.s("Cargando pista…", "Loading track…")
        }
        if music.isPlaying {
            return NSV3CommunityText.s("Sonando · toca para abrir Música", "Playing · tap to open Music")
        }
        if music.isAvailable {
            return NSV3CommunityText.s("En pausa · toca para abrir Música", "Paused · tap to open Music")
        }
        return NSV3CommunityText.s("Toca para abrir Música", "Tap to open Music")
    }

    var body: some View {
        HStack(spacing: 9) {
            Button(action: onOpenMusic) {
                HStack(spacing: 9) {
                    Image("NSV3Hero")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 36, height: 36)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.34), lineWidth: 0.8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(music.currentTrack?.title ?? NSV3CommunityText.s("Música", "Music"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(status)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.48))
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(NSV3CommunityText.s("Abrir el reproductor de Música", "Open the Music player"))
            .accessibilityIdentifier("nsv3.home.mini.open")

            Button {
                NSV3Haptics.light()
                if reduceMotion {
                    music.togglePlayback()
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        music.togglePlayback()
                    }
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.58, green: 1.0, blue: 0.83), accent],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    if music.isLoadingTrack {
                        NSV3GlassSpinner(size: 14, lineWidth: 1.8, tint: Color(red: 0.03, green: 0.09, blue: 0.07))
                    } else {
                        Image(systemName: music.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(red: 0.03, green: 0.09, blue: 0.07))
                            .id(music.isPlaying)
                            .transition(.scale(scale: 0.72).combined(with: .opacity))
                    }
                }
                .frame(width: 34, height: 34)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.38), lineWidth: 0.7))
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(!music.isAvailable || music.isLoadingTrack)
            .opacity(!music.isAvailable || music.isLoadingTrack ? 0.6 : 1)
            .accessibilityLabel(music.isPlaying
                                ? NSV3CommunityText.s("Pausar música", "Pause music")
                                : NSV3CommunityText.s("Reproducir música", "Play music"))
            .accessibilityIdentifier("nsv3.home.mini.toggle")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.22),
                                Color.white.opacity(0.045),
                                Color(red: 0.30, green: 0.20, blue: 0.78).opacity(0.16)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Capsule()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.18), Color.clear],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: 140
                        )
                    )
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.52), accent.opacity(0.28), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.28), radius: 16, x: 0, y: 8)
            .shadow(color: accent.opacity(0.16), radius: 18, x: 0, y: 3)
        )
        .overlay(alignment: .bottom) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(accent)
                        .frame(width: max(2, proxy.size.width * progress))
                }
            }
            .frame(height: 2)
            .padding(.horizontal, 18)
            .padding(.bottom, 3)
        }
        .accessibilityIdentifier("nsv3.home.mini")
    }
}
