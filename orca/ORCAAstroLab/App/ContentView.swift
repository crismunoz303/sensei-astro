import SwiftUI
import UniformTypeIdentifiers
import ImageIO
import AVFoundation

private enum ImportedKind: String {
    case still = "Finished image"
    case video = "Original video"
    case unknown = "Unsupported"
}

private struct ImportedSource: Identifiable {
    let id = UUID()
    let name: String
    let kind: ImportedKind
    let dimensions: String
    let details: String
    let byteCount: Int64
}

@MainActor
private final class ImportStore: ObservableObject {
    @Published private(set) var sources: [ImportedSource] = []
    @Published var status = "Import a Seestar video or finished image to begin."
    @Published var isWorking = false

    func importFiles(_ urls: [URL]) async {
        isWorking = true
        defer { isWorking = false }
        for selectedURL in urls {
            let access = selectedURL.startAccessingSecurityScopedResource()
            defer { if access { selectedURL.stopAccessingSecurityScopedResource() } }
            do {
                let folder = try importDirectory()
                let destination = folder.appendingPathComponent(UUID().uuidString + "-" + selectedURL.lastPathComponent)
                try FileManager.default.copyItem(at: selectedURL, to: destination)
                let record = try inspect(destination)
                sources.insert(record, at: 0)
                status = "Imported \(record.name)"
            } catch {
                status = "Could not import \(selectedURL.lastPathComponent): \(error.localizedDescription)"
            }
        }
    }

    private func importDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let folder = base.appendingPathComponent("ORCAAstroLab/Originals", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func inspect(_ url: URL) throws -> ImportedSource {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let bytes = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        let ext = url.pathExtension.lowercased()
        let stillExtensions: Set<String> = ["jpg", "jpeg", "png", "heic", "tif", "tiff"]
        let videoExtensions: Set<String> = ["mov", "mp4", "m4v"]

        if stillExtensions.contains(ext), let source = CGImageSourceCreateWithURL(url as CFURL, nil) {
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
            let width = properties[kCGImagePropertyPixelWidth] as? Int ?? 0
            let height = properties[kCGImagePropertyPixelHeight] as? Int ?? 0
            let depth = properties[kCGImagePropertyDepth] as? Int
            let depthText = depth.map { "\($0)-bit reported depth" } ?? "Bit depth unavailable"
            return ImportedSource(
                name: url.lastPathComponent,
                kind: .still,
                dimensions: width > 0 && height > 0 ? "\(width) × \(height)" : "Dimensions unavailable",
                details: "\(ext.uppercased()) · \(depthText)",
                byteCount: bytes
            )
        }

        if videoExtensions.contains(ext) {
            let asset = AVURLAsset(url: url)
            let duration = asset.duration.seconds
            let track = asset.tracks(withMediaType: .video).first
            let size = track.map { $0.naturalSize.applying($0.preferredTransform) } ?? .zero
            let dimensions = size == .zero ? "Video dimensions unavailable" : "\(Int(abs(size.width))) × \(Int(abs(size.height)))"
            let durationText = duration.isFinite ? String(format: "%.1f seconds", duration) : "Duration unavailable"
            return ImportedSource(
                name: url.lastPathComponent,
                kind: .video,
                dimensions: dimensions,
                details: "Video · \(durationText) · frame analysis not yet enabled",
                byteCount: bytes
            )
        }

        return ImportedSource(
            name: url.lastPathComponent,
            kind: .unknown,
            dimensions: "Not inspected",
            details: "This file type is not supported in this build.",
            byteCount: bytes
        )
    }
}

struct ContentView: View {
    @StateObject private var store = ImportStore()
    @State private var showingImporter = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    importButton
                    engineStatus
                    if store.sources.isEmpty {
                        emptyState
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("IMPORTED SOURCES")
                                    .font(.caption.weight(.bold))
                                    .tracking(1.2)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(store.sources.count)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(store.sources) { source in sourceCard(source) }
                        }
                    }
                    Text(store.status)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(18)
            }
            .background(Color(red: 0.035, green: 0.035, blue: 0.045))
            .navigationBarHidden(true)
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.image, .movie],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    Task { await store.importFiles(urls) }
                case .failure(let error):
                    store.status = "Import cancelled or failed: \(error.localizedDescription)"
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(Color.red)
                    .font(.title2)
                Text("ORCA ASTROLAB")
                    .font(.system(.headline, design: .rounded).weight(.heavy))
                    .tracking(1.5)
            }
            Text("Lunar processing laboratory")
                .font(.title2.weight(.bold))
            Text("Precision-first astrophotography. Your originals remain untouched.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }

    private var importButton: some View {
        Button { showingImporter = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.square.on.square").font(.title2)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Import source files").font(.headline)
                    Text("Seestar videos · JPEG · PNG · HEIC · TIFF")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .foregroundStyle(.white)
            .padding(16)
            .background(Color(red: 0.48, green: 0.055, blue: 0.075))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .disabled(store.isWorking)
    }

    private var engineStatus: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("ENGINE STATUS", systemImage: "scope")
                .font(.caption.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            statusRow("Original-video pipeline", "Import foundation", "video")
            statusRow("Finished-stack pipeline", "Import foundation", "photo")
            statusRow("Registration core", "Global translation prototype", "scope")
            statusRow("Adaptive local alignment", "Not yet implemented", "square.grid.3x3")
            statusRow("Validated stacking", "Not yet implemented", "square.stack.3d.up")
            Text("This alpha establishes source handling and a testable registration core. Full lunar stacking is not yet complete.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 3)
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func statusRow(_ title: String, _ value: String, _ symbol: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol).frame(width: 20).foregroundStyle(Color.red.opacity(0.9))
            Text(title).font(.subheadline)
            Spacer(minLength: 6)
            Text(value).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 9) {
            Image(systemName: "moon").font(.system(size: 34)).foregroundStyle(.secondary)
            Text("No source files yet").font(.headline)
            Text("Import an original Seestar video or finished lunar images. ORCA stores working copies and leaves the selected originals unchanged.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private func sourceCard(_ source: ImportedSource) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: source.kind == .video ? "film" : "photo").foregroundStyle(Color.red)
                Text(source.kind.rawValue.uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(ByteCountFormatter.string(fromByteCount: source.byteCount, countStyle: .file))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(source.name).font(.subheadline.weight(.semibold)).lineLimit(2)
            Text(source.dimensions).font(.headline.monospacedDigit())
            Text(source.details).font(.caption).foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
