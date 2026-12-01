import AppKit
import CoreGraphics
import UniformTypeIdentifiers
import ImageIO

final class WallpaperProcessor {
    static let shared = WallpaperProcessor()
    
    private let fileManager = FileManager.default
    
    var cacheDirectory: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("TopNotchShuffle/cache", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
    
    private struct CacheKey: Hashable {
        let sourceURL: URL
        let screenID: CGDirectDisplayID
        let pixelWidth: Int
        let pixelHeight: Int
        let hasNotch: Bool
        let isNotchCamouflageEnabled: Bool
        let isRoundedCornersEnabled: Bool
        let cornerRadius: Double
        let applyToAllDisplays: Bool
        let scalingMode: ScalingMode
    }
    
    private var processedCache: [CacheKey: URL] = [:]
    private let cacheLock = NSLock()
    
    private init() {}
    
    /// Clears both in-memory cache and on-disk processed cache files.
    func clearCache() {
        cacheLock.lock()
        processedCache.removeAll()
        cacheLock.unlock()
        let dir = cacheDirectory
        if let files = try? fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for file in files {
                try? fileManager.removeItem(at: file)
            }
        }
    }
    
    /// Processes a wallpaper for a specific screen with TopNotch camouflage and rounded corners.
    func processWallpaper(
        sourceURL: URL,
        screenInfo: ScreenInfo,
        isNotchCamouflageEnabled: Bool,
        isRoundedCornersEnabled: Bool,
        cornerRadius: Double,
        applyToAllDisplays: Bool,
        scalingMode: ScalingMode
    ) -> URL? {
        let cacheKey = CacheKey(
            sourceURL: sourceURL,
            screenID: screenInfo.id,
            pixelWidth: screenInfo.pixelWidth,
            pixelHeight: screenInfo.pixelHeight,
            hasNotch: screenInfo.hasNotch,
            isNotchCamouflageEnabled: isNotchCamouflageEnabled,
            isRoundedCornersEnabled: isRoundedCornersEnabled,
            cornerRadius: cornerRadius,
            applyToAllDisplays: applyToAllDisplays,
            scalingMode: scalingMode
        )
        
        cacheLock.lock()
        if let cachedURL = processedCache[cacheKey], fileManager.fileExists(atPath: cachedURL.path) {
            cacheLock.unlock()
            return cachedURL
        }
        cacheLock.unlock()
        
        guard let sourceCG = loadCGImage(from: sourceURL) else {
            return nil
        }
        
        let screenWidthPx = CGFloat(screenInfo.pixelWidth)
        let screenHeightPx = CGFloat(screenInfo.pixelHeight)
        
        let shouldApplyNotch = isNotchCamouflageEnabled && (screenInfo.hasNotch || applyToAllDisplays)
        let topBarHeightPx = shouldApplyNotch ? (CGFloat(screenInfo.menuBarHeight) * screenInfo.scale) : 0
        let radiusPx = (shouldApplyNotch && isRoundedCornersEnabled) ? CGFloat(cornerRadius * screenInfo.scale) : 0
        
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: Int(screenWidthPx),
            height: Int(screenHeightPx),
            bitsPerComponent: 8,
            bytesPerRow: Int(screenWidthPx) * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            return nil
        }
        
        // Fill background with black only if notch camouflage is active or scaling mode is fit/center
        if shouldApplyNotch || scalingMode != .fill {
            context.setFillColor(CGColor.black)
            context.fill(CGRect(x: 0, y: 0, width: screenWidthPx, height: screenHeightPx))
        }
        
        // In CoreGraphics bottom-left is (0,0). Top bar is at y: [screenHeightPx - topBarHeightPx ... screenHeightPx]
        let contentHeightPx = screenHeightPx - topBarHeightPx
        
        context.saveGState()
        
        // Apply clipping for the notch & rounded corners
        if shouldApplyNotch {
            if radiusPx > 0 {
                let path = CGMutablePath()
                // Bottom-left
                path.move(to: CGPoint(x: 0, y: 0))
                // Bottom-right
                path.addLine(to: CGPoint(x: screenWidthPx, y: 0))
                // Up to top-right curve start
                path.addLine(to: CGPoint(x: screenWidthPx, y: contentHeightPx - radiusPx))
                // Top-right rounded arc
                path.addArc(
                    tangent1End: CGPoint(x: screenWidthPx, y: contentHeightPx),
                    tangent2End: CGPoint(x: screenWidthPx - radiusPx, y: contentHeightPx),
                    radius: radiusPx
                )
                // Top edge towards top-left
                path.addLine(to: CGPoint(x: radiusPx, y: contentHeightPx))
                // Top-left rounded arc
                path.addArc(
                    tangent1End: CGPoint(x: 0, y: contentHeightPx),
                    tangent2End: CGPoint(x: 0, y: contentHeightPx - radiusPx),
                    radius: radiusPx
                )
                path.closeSubpath()
                context.addPath(path)
                context.clip()
            } else {
                context.clip(to: CGRect(x: 0, y: 0, width: screenWidthPx, height: contentHeightPx))
            }
        }
        
        // Calculate image placement rect based on scaling mode
        let imgW = CGFloat(sourceCG.width)
        let imgH = CGFloat(sourceCG.height)
        
        let drawRect: CGRect
        switch scalingMode {
        case .fill:
            // Match macOS standard wallpaper Fill Screen with a 4px bleed to eliminate any edge interpolation fringes
            let widthRatio = screenWidthPx / imgW
            let heightRatio = screenHeightPx / imgH
            let fillRatio = max(widthRatio, heightRatio)
            let drawW = ceil(imgW * fillRatio)
            let drawH = ceil(imgH * fillRatio)
            let drawX = floor((screenWidthPx - drawW) / 2.0)
            let drawY = floor((screenHeightPx - drawH) / 2.0)
            let bleed: CGFloat = 4.0
            drawRect = CGRect(x: drawX - bleed, y: drawY - bleed, width: drawW + bleed * 2, height: drawH + bleed * 2)
            
        case .fit:
            let availableH = contentHeightPx > 0 ? contentHeightPx : screenHeightPx
            let widthRatio = screenWidthPx / imgW
            let heightRatio = availableH / imgH
            let fitRatio = min(widthRatio, heightRatio)
            let drawW = imgW * fitRatio
            let drawH = imgH * fitRatio
            let drawX = (screenWidthPx - drawW) / 2.0
            let drawY = (availableH - drawH) / 2.0
            drawRect = CGRect(x: drawX, y: drawY, width: drawW, height: drawH)
            
        case .center:
            let drawX = (screenWidthPx - imgW) / 2.0
            let drawY = (screenHeightPx - imgH) / 2.0
            drawRect = CGRect(x: drawX, y: drawY, width: imgW, height: imgH)
        }
        
        context.interpolationQuality = .high
        context.draw(sourceCG, in: drawRect)
        context.restoreGState()
        
        guard let outputCG = context.makeImage() else {
            return nil
        }
        
        // Generate destination cache file with unique UUID to guarantee macOS updates the wallpaper
        let uniqueID = UUID().uuidString
        let filename = "screen_\(screenInfo.id)_\(uniqueID).png"
        let outputURL = cacheDirectory.appendingPathComponent(filename)
        
        guard saveCGImage(outputCG, scale: screenInfo.scale, to: outputURL) else {
            return nil
        }
        
        // Clean up old cache files for this screen in the background
        cleanupOldCache(screenID: screenInfo.id, keeping: outputURL)
        
        cacheLock.lock()
        processedCache[cacheKey] = outputURL
        cacheLock.unlock()
        
        return outputURL
    }
    
    private func cleanupOldCache(screenID: CGDirectDisplayID, keeping currentURL: URL) {
        let prefix = "screen_\(screenID)_"
        let dir = cacheDirectory
        DispatchQueue.global(qos: .background).async {
            guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }
            for file in files {
                if file.lastPathComponent.hasPrefix(prefix) && file != currentURL {
                    try? FileManager.default.removeItem(at: file)
                }
            }
        }
    }
    
    /// Renders a thumbnail/preview image of how the wallpaper appears with notch and corners.
    func renderPreview(
        sourceURL: URL,
        targetSize: CGSize,
        isNotchCamouflageEnabled: Bool,
        isRoundedCornersEnabled: Bool,
        cornerRadius: Double
    ) -> NSImage? {
        guard let sourceCG = loadCGImage(from: sourceURL) else {
            return nil
        }
        
        let width = targetSize.width
        let height = targetSize.height
        
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: Int(width),
            height: Int(height),
            bitsPerComponent: 8,
            bytesPerRow: Int(width) * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        
        context.setFillColor(CGColor.black)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        
        let notchHeight: CGFloat = isNotchCamouflageEnabled ? (height * (38.0 / 956.0)) : 0
        let radius: CGFloat = (isNotchCamouflageEnabled && isRoundedCornersEnabled) ? CGFloat(cornerRadius * (height / 956.0) * 1.5) : 0
        let contentH = height - notchHeight
        
        context.saveGState()
        if isNotchCamouflageEnabled {
            if radius > 0 {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: width, y: 0))
                path.addLine(to: CGPoint(x: width, y: contentH - radius))
                path.addArc(
                    tangent1End: CGPoint(x: width, y: contentH),
                    tangent2End: CGPoint(x: width - radius, y: contentH),
                    radius: radius
                )
                path.addLine(to: CGPoint(x: radius, y: contentH))
                path.addArc(
                    tangent1End: CGPoint(x: 0, y: contentH),
                    tangent2End: CGPoint(x: 0, y: contentH - radius),
                    radius: radius
                )
                path.closeSubpath()
                context.addPath(path)
                context.clip()
            } else {
                context.clip(to: CGRect(x: 0, y: 0, width: width, height: contentH))
            }
        }
        
        let imgW = CGFloat(sourceCG.width)
        let imgH = CGFloat(sourceCG.height)
        let fillRatio = max(width / imgW, height / imgH)
        let drawW = imgW * fillRatio
        let drawH = imgH * fillRatio
        let drawX = (width - drawW) / 2.0
        let drawY = (height - drawH) / 2.0
        
        context.interpolationQuality = .high
        context.draw(sourceCG, in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))
        context.restoreGState()
        
        guard let outputCG = context.makeImage() else {
            return nil
        }
        
        return NSImage(cgImage: outputCG, size: NSSize(width: width, height: height))
    }
    
    // MARK: - Helpers
    
    private func loadCGImage(from url: URL) -> CGImage? {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: true,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        return CGImageSourceCreateImageAtIndex(imageSource, 0, options as CFDictionary)
    }
    
    private func saveCGImage(_ cgImage: CGImage, scale: CGFloat, to destinationURL: URL) -> Bool {
        guard let destination = CGImageDestinationCreateWithURL(
            destinationURL as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            return false
        }
        
        let dpi = 72.0 * max(scale, 1.0)
        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 1.0,
            kCGImagePropertyDPIWidth: dpi,
            kCGImagePropertyDPIHeight: dpi,
            kCGImagePropertyPixelWidth: cgImage.width,
            kCGImagePropertyPixelHeight: cgImage.height
        ]
        
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        return CGImageDestinationFinalize(destination)
    }
}
