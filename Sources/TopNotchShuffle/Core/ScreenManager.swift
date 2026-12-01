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
    
    private var debounceWorkItem: DispatchWorkItem?
    
    var hasValidScreens: Bool {
        !screens.isEmpty && screens.allSatisfy { $0.pixelWidth > 0 && $0.pixelHeight > 0 }
    }
    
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
        debounceWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.refreshScreens()
            self?.onScreensChanged?()
        }
        debounceWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }
    
    /// Finds the currently active NSScreen corresponding to the provided ScreenInfo ID or frame.
    func findLiveScreen(for screenInfo: ScreenInfo) -> NSScreen? {
        // 1. Match by direct display ID
        for screen in NSScreen.screens {
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
               CGDirectDisplayID(num.uint32Value) == screenInfo.id {
                return screen
            }
        }
        // 2. Match by frame
        if let match = NSScreen.screens.first(where: { $0.frame == screenInfo.frame }) {
            return match
        }
        // 3. Match by unique localized name
        let matchingName = NSScreen.screens.filter { $0.localizedName == screenInfo.name }
        if matchingName.count == 1 {
            return matchingName.first
        }
        // 4. Fallback only if there is a single screen connected
        if NSScreen.screens.count == 1 {
            return NSScreen.screens.first
        }
        return nil
    }
    
    func refreshScreens() {
        var result: [ScreenInfo] = []
        for screen in NSScreen.screens {
            guard screen.frame.width > 0 && screen.frame.height > 0 else { continue }
            
            let directID: CGDirectDisplayID
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
                directID = CGDirectDisplayID(num.uint32Value)
            } else {
                directID = 0
            }
            
            let scale = screen.backingScaleFactor
            let pxW = Int(screen.frame.width * scale)
            let pxH = Int(screen.frame.height * scale)
            
            // Only built-in laptop displays can have a physical camera notch. External monitors never do.
            let isBuiltin = directID != 0 && (CGDisplayIsBuiltin(directID) != 0)
            
            let safeTop: CGFloat
            let hasPhysicalNotch: Bool
            if isBuiltin, #available(macOS 12.0, *) {
                hasPhysicalNotch = (screen.auxiliaryTopLeftArea != nil)
                safeTop = screen.safeAreaInsets.top
            } else {
                hasPhysicalNotch = false
                safeTop = 0
            }
            
            // Menu bar difference in points
            let topDifference = screen.frame.maxY - screen.visibleFrame.maxY
            let defaultMenuBarHeight: CGFloat = isBuiltin ? 32.0 : 25.0
            let menuBarHeight = max(safeTop, topDifference > 0 ? topDifference : defaultMenuBarHeight)
            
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
