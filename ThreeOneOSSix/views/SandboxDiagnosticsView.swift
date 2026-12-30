import SwiftUI
import UniformTypeIdentifiers

/// Settings-page diagnostics surface for the sandbox grant chain (spec
/// 02-00-ios27-grant-hardening, F-01/D-06): real-time probe, the recent
/// grant ring, and a paste-ready export for remote attribution. Modeled
/// after LogView's share/copy pattern.
struct SandboxDiagnosticsView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    @State private var probeRunning = false
    @State private var probeResult: Bool?
    @State private var copied = false
    @State private var clearTick = 0
    @State private var resetRunning = false
    @State private var resetSummary: String?
    @State private var hotd0gStatus = ""
    @State private var hotd0gSummary: String?
    @State private var hotd0gRunning = false
    @State private var showCarrierPicker = false

    var body: some View {
        List {
            Section(language.text("sandbox.diag.section_backend")) {
                LabeledContent(language.text("settings.access_backend"), value: SandboxAccess.backend.displayName)
                LabeledContent(language.text("settings.app_group"), value: SandboxAccess.appGroup ?? "(none)")
                LabeledContent(
                    language.text("sandbox.diag.probe_state"),
                    value: probeResult.map { $0 ? "OK" : "FAILED" } ?? language.text("sandbox.diag.probe_not_run")
                )
                Button {
                    runProbe()
                } label: {
                    if probeRunning {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text(language.text("sandbox.diag.probe_running"))
                        }
                    } else {
                        Label(language.text("sandbox.diag.probe_run"), systemImage: "stethoscope")
                    }
                }
                .disabled(probeRunning)
            }

            if SandboxAccess.backend == .hotd0g {
                hotd0gSection
            }

            Section {
                Button {
                    runReset()
                } label: {
                    if resetRunning {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text(language.text("sandbox.diag.reset_running"))
                        }
                    } else {
                        Label(
                            language.text("sandbox.diag.reset_access_cache"),
                            systemImage: "arrow.counterclockwise"
                        )
                    }
                }
                .disabled(resetRunning)
                if let resetSummary {
                    Text(resetSummary)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text(language.text("sandbox.diag.reset_footer"))
            }

            Section {
                ForEach(SandboxDiagnostics.recentGrants.reversed()) { record in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(Self.timeText(record.at))
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(record.code >= 0 ? "OK" : "FAIL \(record.code)")
                                .font(.caption.monospaced().weight(.semibold))
                                .foregroundStyle(record.code >= 0 ? .green : .red)
                        }
                        Text(record.path)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .textSelection(.enabled)
                    }
                }
            } header: {
                Text(language.text("sandbox.diag.section_grants"))
            } footer: {
                Text(language.text("sandbox.diag.grants_footer"))
            }

            Section {
                Button {
                    copyReport()
                } label: {
                    Label(
                        copied ? language.text("sandbox.diag.copied") : language.text("sandbox.diag.copy"),
                        systemImage: copied ? "checkmark.circle" : "doc.on.doc"
                    )
                }
            } footer: {
                Text(language.text("sandbox.diag.export_footer"))
            }
        }
        .navigationTitle(language.text("sandbox.diag.title"))
        .navigationBarTitleDisplayMode(.inline)
        .id(clearTick)
        .onAppear {
            refreshHotd0gStatus()
        }
        .fileImporter(
            isPresented: $showCarrierPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            handleCarrierPicker(result)
        }
    }

    private var hotd0gSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 3) {
                Text("Estado real")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(hotd0gStatus.isEmpty ? SandboxAccess.hotd0gDiagnosticSummary() : hotd0gStatus)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
            }
            Button {
                runHotd0gCheck()
            } label: {
                if hotd0gRunning {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Probando hotd0g…")
                    }
                } else {
                    Label("Probar acceso a contenedores", systemImage: "externaldrive.badge.checkmark")
                }
            }
            .disabled(hotd0gRunning)
            Button {
                showCarrierPicker = true
            } label: {
                Label("Elegir carpeta carrier (En mi iPhone)…", systemImage: "folder.badge.plus")
            }
            .disabled(hotd0gRunning)
            if let hotd0gSummary {
                Text(hotd0gSummary)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        } header: {
            Text("hotd0g · iOS 18.7.2–18.7.10")
        } footer: {
            Text("hotd0g necesita un carrier de FileProvider en iOS 18. Si el automático falla, elige una carpeta en «En mi iPhone». La prueba muestra el motivo real cuando no hay acceso; el permiso de Fotos no sustituye este paso.")
        }
    }

    private func runProbe() {
        probeRunning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = SandboxAccess.probe()
            DispatchQueue.main.async {
                probeResult = result
                probeRunning = false
            }
        }
    }

    /// Repair path for the "all containers unidentified" state: the App
    /// Group's Library/Caches is put back to a plain folder (nothing deleted),
    /// then the probe runs again so the user sees the result immediately.
    private func runReset() {
        resetRunning = true
        resetSummary = nil
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = worse_query_reset_access_cache()
            SandboxAccess.invalidateProbeCache()
            let result = SandboxAccess.probe()
            DispatchQueue.main.async {
                resetSummary = language.text(
                    ok ? "sandbox.diag.reset_ok" : "sandbox.diag.reset_failed"
                )
                probeResult = result
                resetRunning = false
                clearTick += 1
            }
        }
    }

    private func refreshHotd0gStatus() {
        guard SandboxAccess.backend == .hotd0g else { return }
        hotd0gStatus = SandboxAccess.hotd0gDiagnosticSummary()
    }

    private func runHotd0gCheck() {
        hotd0gRunning = true
        hotd0gSummary = nil
        DispatchQueue.global(qos: .userInitiated).async {
            let result = SandboxAccess.runHotd0gCheck()
            let status = SandboxAccess.hotd0gDiagnosticSummary()
            DispatchQueue.main.async {
                hotd0gSummary = result.message
                hotd0gStatus = status
                probeResult = result.ok
                hotd0gRunning = false
                clearTick += 1
            }
        }
    }

    private func handleCarrierPicker(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            hotd0gSummary = "Guardando carrier…"
            DispatchQueue.global(qos: .userInitiated).async {
                let saved = SandboxAccess.setHotd0gCarrier(url: url)
                let status = SandboxAccess.hotd0gDiagnosticSummary()
                DispatchQueue.main.async {
                    hotd0gSummary = saved.message
                    hotd0gStatus = status
                    clearTick += 1
                }
            }
        case .failure(let error):
            hotd0gSummary = "No se pudo elegir la carpeta: \(error.localizedDescription)"
        }
    }

    private func copyReport() {
        UIPasteboard.general.string = SandboxDiagnostics.exportText(
            probeResult: probeResult,
            lsLayoutHit: Self.lsLayoutSummary()
        )
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            copied = false
        }
    }

    /// LS-store layout hit + mapped container count + worse_query index
    /// size (spec F-07): a 27.3 device reporting this line lets an off-site
    /// calibration distinguish a layout miss from a query-side failure.
    static func lsLayoutSummary() -> String? {
        guard let snapshot = ContainerStore.launchServicesSnapshot() else { return nil }
        let indexCount = worse_query_identifier_paths().count
        return "layout=\(snapshot.layoutLabel) "
            + "mapped=\(snapshot.mappedContainerCount) "
            + "wq-index=\(indexCount)"
    }

    private static func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}
