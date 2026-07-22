import AppKit
import CoreGraphics

func createIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }
    
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    let cornerRadius = size * 0.223
    
    // 背景深色阴影渐变
    let backgroundPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.addPath(backgroundPath)
    ctx.clip()
    
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        NSColor(red: 0.10, green: 0.11, blue: 0.15, alpha: 1.0).cgColor,
        NSColor(red: 0.05, green: 0.05, blue: 0.08, alpha: 1.0).cgColor
    ] as CFArray
    if let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(bgGradient, start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: [])
    }
    
    // 靛蓝 (Indigo) 强调光环
    let center = CGPoint(x: size / 2, y: size / 2)
    let glowRadius = size * 0.40
    let glowColors = [
        NSColor(red: 0.39, green: 0.40, blue: 0.95, alpha: 0.35).cgColor,
        NSColor(red: 0.39, green: 0.40, blue: 0.95, alpha: 0.0).cgColor
    ] as CFArray
    if let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(glowGradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: glowRadius, options: [])
    }
    
    // 内边缘高亮线条
    ctx.addPath(backgroundPath)
    ctx.setLineWidth(size * 0.02)
    ctx.setStrokeColor(NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.15).cgColor)
    ctx.strokePath()
    
    // 中心 "µ" / "u" 文字
    let fontSize = size * 0.45
    let font = NSFont.systemFont(ofSize: fontSize, weight: .bold)
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor(red: 0.45, green: 0.48, blue: 0.98, alpha: 1.0)
    ]
    let string = NSString(string: "µ")
    let strSize = string.size(withAttributes: attributes)
    let strRect = CGRect(
        x: (size - strSize.width) / 2,
        y: (size - strSize.height) / 2 - size * 0.02,
        width: strSize.width,
        height: strSize.height
    )
    string.draw(in: strRect, withAttributes: attributes)
    
    image.unlockFocus()
    return image
}

let fileManager = FileManager.default
let projectDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let iconsetDir = "\(projectDir)/Resources/AppIcon.iconset"
let resourcesDir = "\(projectDir)/Resources"

try? fileManager.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

let sizes: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, dim) in sizes {
    let img = createIcon(size: dim)
    if let tiff = img.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiff),
       let png = bitmap.representation(using: .png, properties: [:]) {
        let url = URL(fileURLWithPath: "\(iconsetDir)/\(name)")
        try? png.write(to: url)
    }
}

print("Iconset created at \(iconsetDir)")
