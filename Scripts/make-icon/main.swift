// Draws the app icon in every size Xcode needs, from the same shape the app uses.
import AppKit
import SwiftUI

struct Icon: View {
    let size: CGFloat

    var body: some View {
        // macOS icons leave an empty edge of about a tenth around the shape.
        let body = size * 0.805
        TireMarks()
            .stroke(.black, lineWidth: TireMarks.lineWidth(for: body))
            .frame(width: body, height: body)
            .background(Color.paint)
            .clipShape(RoundedRectangle(cornerRadius: body * 0.225, style: .continuous))
            .frame(width: size, height: size)
    }
}

@MainActor func drawIcons() throws {
    let folder = URL(fileURLWithPath: CommandLine.arguments[1])
    var images: [[String: String]] = []
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let renderer = ImageRenderer(content: Icon(size: CGFloat(points)))
            renderer.scale = CGFloat(scale)
            guard let image = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
            else { fatalError("Could not draw \(points)@\(scale)x") }
            let name = "icon-\(points)@\(scale)x.png"
            try png.write(to: folder.appendingPathComponent(name))
            images.append(["filename": name, "idiom": "mac", "scale": "\(scale)x", "size": "\(points)x\(points)"])
        }
    }
    let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
    try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
        .write(to: folder.appendingPathComponent("Contents.json"))
}

try MainActor.assumeIsolated { try drawIcons() }
