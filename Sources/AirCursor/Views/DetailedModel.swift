import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Apple's own AirPods Pro 3D model, which the user can add to replace the app's drawing.
///
/// Apple owns the model, so it is never in this repository or a release. The user downloads it from Apple
/// and picks the file; the app keeps a copy in Application Support and never downloads it itself.
@MainActor
enum DetailedModel {
    /// The file behind the AR view on Apple's AirPods Pro page.
    static let appleURL = URL(string: "https://www.apple.com/105/media/us/airpods-pro/2025/7acffb13-4adb-40b1-9393-8f1c99bc6c90/ar/airpods-pro.usdz")!
    static let bundledURL = Bundle.main.url(forResource: "AirPodsPro", withExtension: "usdz")
    static let addedURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("AirCursor Plus/AirPodsPro.usdz")
    /// Changes whenever the model does, so open 3D views rebuild.
    static let revisionKey = "detailedModelRevision"

    static var isAdded: Bool { FileManager.default.fileExists(atPath: addedURL.path) }

    /// Copies the file in and checks that the app can use it. On failure the previous model stays.
    static func add(_ file: URL) -> Bool {
        let manager = FileManager.default
        let previous = try? Data(contentsOf: addedURL)
        guard let data = try? Data(contentsOf: file) else { return false }
        do {
            try manager.createDirectory(at: addedURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: addedURL, options: .atomic)
        } catch { return false }
        RealisticAirPods.resetCache()
        let usable = RealisticAirPods.load() != nil
        if !usable {
            if let previous { try? previous.write(to: addedURL, options: .atomic) } else { try? manager.removeItem(at: addedURL) }
            RealisticAirPods.resetCache()
        }
        bump()
        return usable
    }

    static func remove() {
        try? FileManager.default.removeItem(at: addedURL)
        RealisticAirPods.resetCache()
        bump()
    }

    private static func bump() {
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: revisionKey) + 1, forKey: revisionKey)
    }
}

struct DetailedModelSection: View {
    @AppStorage(DetailedModel.revisionKey) private var revision = 0
    @State private var choosing = false
    @State private var failed = false

    var body: some View {
        Section("3D model") {
            LabeledContent("AirPods Pro model", value: status)
            if DetailedModel.isAdded {
                Button("Remove Added Model") { failed = false; DetailedModel.remove() }
            } else if DetailedModel.bundledURL == nil {
                Text("Want the detailed version? Download Apple’s own 3D model, then add the file here. Apple owns it, so it can’t come with the app.")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Link("Download from Apple (6 MB)", destination: DetailedModel.appleURL)
                    Spacer()
                    Button("Add File…") { choosing = true }
                }
            }
            if failed {
                Text("AirCursor Plus can’t use that file. Choose the airpods-pro.usdz file from Apple’s link.")
                    .font(.caption).foregroundStyle(.red)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.usdz]) { result in
            guard case .success(let file) = result else { return }
            failed = !DetailedModel.add(file)
        }
    }

    private var status: String {
        _ = revision
        return DetailedModel.isAdded || DetailedModel.bundledURL != nil ? "Detailed, by Apple" : "Drawn by AirCursor Plus"
    }
}
