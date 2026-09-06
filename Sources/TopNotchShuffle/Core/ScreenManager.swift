import AppKit
import Foundation
import Combine

struct ScreenInfo: Identifiable {
    let id: CGDirectDisplayID
    let name: String
    let frame: CGRect
    let scale: CGFloat
    let pixelWidth: Int
    let pixelHeight: Int
    let safeAreaTop: CGFloat
    let menuBarHeight: CGFloat
    let hasNotch: Bool
    let screen: NSScreen
    
    var resolutionDescription: String {
        "\(pixelWidth) × \(pixelHeight) (\(Int(scale))x)"
    }
}

final class ScreenManager: ObservableObject {
    static let shared = ScreenManager()
    
    @Published var screens: [ScreenInfo] = []
    
    var onScreensChanged: (() -> Void)?
    
    private init() {
        refreshScreens()
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensDidChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }
    
    @objc private func screensDidChange() {
        DispatchQueue.main.async { [weak self] in
            self?.refreshScreens()
            self?.onScreensChanged?()
        }
    }
    
    func refreshScreens() {
        var result: [ScreenInfo] = []
        for screen in NSScreen.screens {
            let directID: CGDirectDisplayID
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
                directID = CGDirectDisplayID(num.uint32Value)
            } else {
                directID = 0
            }
            
            let scale = screen.backingScaleFactor
            let pxW = Int(screen.frame.width * scale)
            let pxH = Int(screen.frame.height * scale)
            
            let safeTop: CGFloat
            let hasPhysicalNotch: Bool
            if #available(macOS 12.0, *) {
                safeTop = screen.safeAreaInsets.top
                hasPhysicalNotch = (screen.safeAreaInsets.top > 0) || (screen.auxiliaryTopLeftArea != nil)
            } else {
                safeTop = 0
                hasPhysicalNotch = false
            }
            
            // Menu bar difference in points
            let topDifference = screen.frame.maxY - screen.visibleFrame.maxY
            let menuBarHeight = max(safeTop, topDifference, 32.0)
            
            let info = ScreenInfo(
                id: directID,
                name: screen.localizedName,
                frame: screen.frame,
                scale: scale,
                pixelWidth: pxW,
                pixelHeight: pxH,
                safeAreaTop: safeTop,
                menuBarHeight: menuBarHeight,
                hasNotch: hasPhysicalNotch,
                screen: screen
            )
            result.append(info)
        }
        self.screens = result
    }
}
