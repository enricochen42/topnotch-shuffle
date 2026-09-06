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
    let inset = size * 0.08
    let squircleRect = rect.insetBy(dx: inset, dy: inset)
    let cornerRadius = size * 0.22
    
    // Background squircle shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.04), blur: size * 0.08, color: CGColor(gray: 0, alpha: 0.35))
    let path = CGPath(roundedRect: squircleRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.addPath(path)
    ctx.setFillColor(CGColor(gray: 0.12, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()
    
    // Squircle background gradient
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 1.0),
        CGColor(red: 0.06, green: 0.07, blue: 0.09, alpha: 1.0)
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: squircleRect.maxY), end: CGPoint(x: 0, y: squircleRect.minY), options: [])
    }
    
    // MacBook Screen inside squircle
    let screenInset = size * 0.18
    let screenRect = rect.insetBy(dx: screenInset, dy: screenInset)
    let screenRadius = size * 0.06
    let screenPath = CGPath(roundedRect: screenRect, cornerWidth: screenRadius, cornerHeight: screenRadius, transform: nil)
    
    ctx.saveGState()
    ctx.addPath(screenPath)
    ctx.clip()
    
    // Vibrant Wallpaper Gradient on Screen
    let wallColors = [
        CGColor(red: 0.35, green: 0.25, blue: 0.85, alpha: 1.0),
        CGColor(red: 0.85, green: 0.35, blue: 0.65, alpha: 1.0),
        CGColor(red: 0.95, green: 0.65, blue: 0.25, alpha: 1.0)
    ] as CFArray
    if let wallGrad = CGGradient(colorsSpace: colorSpace, colors: wallColors, locations: [0.0, 0.5, 1.0]) {
        ctx.drawLinearGradient(wallGrad, start: CGPoint(x: screenRect.minX, y: screenRect.minY), end: CGPoint(x: screenRect.maxX, y: screenRect.maxY), options: [])
    }
    
    // Top Black Notch Bar
    let notchBarHeight = screenRect.height * 0.18
    let notchBarRect = CGRect(x: screenRect.minX, y: screenRect.maxY - notchBarHeight, width: screenRect.width, height: notchBarHeight)
    ctx.setFillColor(CGColor.black)
    ctx.fill(notchBarRect)
    
    // Rounded corners below notch bar
    let innerCornerRadius = screenRadius * 0.8
    ctx.setFillColor(CGColor.black)
    // Left corner cutout
    let leftCorner = CGRect(x: screenRect.minX, y: screenRect.maxY - notchBarHeight - innerCornerRadius, width: innerCornerRadius, height: innerCornerRadius)
    let leftCutout = CGMutablePath()
    leftCutout.move(to: CGPoint(x: leftCorner.minX, y: leftCorner.maxY))
    leftCutout.addLine(to: CGPoint(x: leftCorner.minX, y: leftCorner.minY))
    leftCutout.addArc(tangent1End: CGPoint(x: leftCorner.minX, y: leftCorner.maxY), tangent2End: CGPoint(x: leftCorner.maxX, y: leftCorner.maxY), radius: innerCornerRadius)
    leftCutout.closeSubpath()
    ctx.addPath(leftCutout)
    ctx.fillPath()
    
    // Right corner cutout
    let rightCorner = CGRect(x: screenRect.maxX - innerCornerRadius, y: screenRect.maxY - notchBarHeight - innerCornerRadius, width: innerCornerRadius, height: innerCornerRadius)
    let rightCutout = CGMutablePath()
    rightCutout.move(to: CGPoint(x: rightCorner.maxX, y: rightCorner.maxY))
    rightCutout.addLine(to: CGPoint(x: rightCorner.maxX, y: rightCorner.minY))
    rightCutout.addArc(tangent1End: CGPoint(x: rightCorner.maxX, y: rightCorner.maxY), tangent2End: CGPoint(x: rightCorner.minX, y: rightCorner.maxY), radius: innerCornerRadius)
    rightCutout.closeSubpath()
    ctx.addPath(rightCutout)
    ctx.fillPath()
    
    // Screen bezel stroke
    ctx.restoreGState()
    ctx.setLineWidth(size * 0.015)
    ctx.setStrokeColor(CGColor(gray: 0.35, alpha: 0.8))
    ctx.addPath(screenPath)
    ctx.strokePath()
    
    // Physical Notch Cutout at Top Center
    let notchW = screenRect.width * 0.28
    let notchH = notchBarHeight * 0.75
    let notchX = screenRect.midX - notchW / 2.0
    let notchY = screenRect.maxY - notchH
    let notchShape = CGPath(roundedRect: CGRect(x: notchX, y: notchY, width: notchW, height: notchH), cornerWidth: notchH * 0.3, cornerHeight: notchH * 0.3, transform: nil)
    ctx.setFillColor(CGColor(gray: 0.03, alpha: 1.0))
    ctx.addPath(notchShape)
    ctx.fillPath()
    
    // Center Shuffle Symbol (white with shadow)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.01), blur: size * 0.03, color: CGColor(gray: 0, alpha: 0.5))
    if let shuffleImage = NSImage(systemSymbolName: "shuffle", accessibilityDescription: nil) {
        let symConfig = NSImage.SymbolConfiguration(pointSize: size * 0.28, weight: .bold)
        if let configured = shuffleImage.withSymbolConfiguration(symConfig) {
            let symW = size * 0.32
            let symH = size * 0.24
            let symRect = CGRect(x: screenRect.midX - symW / 2.0, y: (screenRect.midY - notchBarHeight * 0.3) - symH / 2.0, width: symW, height: symH)
            
            // Tint white
            let tinted = NSImage(size: configured.size)
            tinted.lockFocus()
            NSColor.white.set()
            let r = NSRect(origin: .zero, size: configured.size)
            configured.draw(in: r)
            r.fill(using: .sourceIn)
            tinted.unlockFocus()
            
            tinted.draw(in: symRect)
        }
    }
    ctx.restoreGState()
    
    // Outer Squircle Rim Highlight
    ctx.restoreGState()
    ctx.setLineWidth(size * 0.012)
    ctx.setStrokeColor(CGColor(gray: 1.0, alpha: 0.15))
    ctx.addPath(path)
    ctx.strokePath()
    
    image.unlockFocus()
    return image
}

let iconsetDir = "AppIcon.iconset"
try? FileManager.default.removeItem(atPath: iconsetDir)
try? FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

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

for (name, size) in sizes {
    let img = createIcon(size: size)
    if let tiff = img.tiffRepresentation,
       let rep = NSBitmapImageRep(data: tiff),
       let png = rep.representation(using: .png, properties: [:]) {
        let dest = "\(iconsetDir)/\(name)"
        try? png.write(to: URL(fileURLWithPath: dest))
    }
}

print("Iconset generated!")
