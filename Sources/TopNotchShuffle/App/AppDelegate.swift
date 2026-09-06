import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize managers
        _ = ScreenManager.shared
        _ = Preferences.shared
        _ = WallpaperManager.shared
        
        // Setup status bar item
        MenuBarController.shared.setupMenuBar()
        
        // Setup local key monitor for hotkeys when windows are focused
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Option + Command + Right Arrow: Next Wallpaper
            if event.modifierFlags.contains([.option, .command]) && event.keyCode == 124 {
                WallpaperManager.shared.nextWallpaper()
                return nil
            }
            // Option + Command + Left Arrow: Previous Wallpaper
            if event.modifierFlags.contains([.option, .command]) && event.keyCode == 123 {
                WallpaperManager.shared.previousWallpaper()
                return nil
            }
            return event
        }
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MenuBarController.shared.openSettings()
        return true
    }
}
