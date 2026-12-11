import AppKit
import SwiftUI

@MainActor
enum ProviderIcons {
    private static var cache: [String: NSImage] = [:]
    private static var resourceDirs: [String] {
        var dirs: [String] = []
        if let resURL = Bundle.main.resourceURL {
            dirs.append(resURL.appendingPathComponent("Icons").path)
            dirs.append(resURL.path)
        }
        dirs.append("/Applications/CodexBar.app/Contents/Resources")
        return dirs
    }

    static func image(for providerID: String) -> NSImage? {
        let key = providerID.lowercased()
        if let cached = cache[key] {
            return cached
        }

        let candidates = [
            "ProviderIcon-\(key).svg",
            "ProviderIcon-\(key).png",
        ]

        for dir in resourceDirs {
            for file in candidates {
                let path = (dir as NSString).appendingPathComponent(file)
                if FileManager.default.fileExists(atPath: path),
                   let img = NSImage(contentsOfFile: path)
                {
                    img.isTemplate = true
                    cache[key] = img
                    return img
                }
            }
        }
        return nil
    }
}

struct ProviderIconView: View {
    let providerID: String
    let size: CGFloat
    let color: Color

    var body: some View {
        if let nsImage = ProviderIcons.image(for: providerID) {
            Image(nsImage: nsImage)
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .foregroundStyle(color)
        } else {
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.85, weight: .medium))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        }
    }
}
