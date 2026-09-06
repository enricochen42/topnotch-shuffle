import AppKit
import SwiftUI

final class MenuBarController: NSObject, NSMenuDelegate, NSWindowDelegate {
    static let shared = MenuBarController()
    
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!
    private var settingsWindow: NSWindow?
    
    private let preferences = Preferences.shared
    private let wallpaperManager = WallpaperManager.shared
    private let launchAtLogin = LaunchAtLoginManager.shared
    
    // Cached menu item references
    private var notchMenuItem: NSMenuItem!
    private var roundMenuItem: NSMenuItem!
    private var shuffleMenuItem: NSMenuItem!
    private var wakeMenuItem: NSMenuItem!
    private var currentWallpaperItem: NSMenuItem!
    private var intervalSubmenu: NSMenu!
    private var orderSubmenu: NSMenu!
    private var loginMenuItem: NSMenuItem!
    
    override private init() {
        super.init()
    }
    
    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.image = createMenuBarIcon()
            button.imagePosition = .imageLeft
            button.toolTip = "TopNotch Shuffle"
        }
        
        menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        
        buildMenu()
        statusItem.menu = menu
    }
    
    private func createMenuBarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            
            // Outer laptop screen frame
            let screenRect = CGRect(x: 1.5, y: 3.5, width: 15, height: 11)
            let path = CGPath(roundedRect: screenRect, cornerWidth: 2, cornerHeight: 2, transform: nil)
            
            context.setLineWidth(1.2)
            context.addPath(path)
            context.strokePath()
            
            // Notch bar at the top
            let notchRect = CGRect(x: 6.0, y: 11.5, width: 6.0, height: 3.0)
            let notchPath = CGPath(roundedRect: notchRect, cornerWidth: 1.0, cornerHeight: 1.0, transform: nil)
            context.addPath(notchPath)
            context.fillPath()
            
            // Laptop base line
            context.move(to: CGPoint(x: 0.5, y: 2.5))
            context.addLine(to: CGPoint(x: 17.5, y: 2.5))
            context.setLineWidth(1.2)
            context.strokePath()
            
            return true
        }
        image.isTemplate = true
        return image
    }
    
    func buildMenu() {
        menu.removeAllItems()
        
        // App Title Item
        let titleItem = NSMenuItem(title: "TopNotch Shuffle", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)
        
        // Next Wallpaper item
        let nextItem = NSMenuItem(title: "Prossimo Sfondo", action: #selector(nextWallpaperClicked), keyEquivalent: String(utf16CodeUnits: [unichar(NSRightArrowFunctionKey)], count: 1))
        nextItem.keyEquivalentModifierMask = [.option, .command]
        nextItem.target = self
        menu.addItem(nextItem)
        
        // Previous Wallpaper item
        let prevItem = NSMenuItem(title: "Sfondo Precedente", action: #selector(previousWallpaperClicked), keyEquivalent: String(utf16CodeUnits: [unichar(NSLeftArrowFunctionKey)], count: 1))
        prevItem.keyEquivalentModifierMask = [.option, .command]
        prevItem.target = self
        menu.addItem(prevItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Notch Toggle
        notchMenuItem = NSMenuItem(title: "Nascondi Notch (Barra Nera)", action: #selector(toggleNotch), keyEquivalent: "")
        notchMenuItem.target = self
        notchMenuItem.state = preferences.isNotchCamouflageEnabled ? .on : .off
        menu.addItem(notchMenuItem)
        
        // Rounded Corners Toggle
        roundMenuItem = NSMenuItem(title: "Arrotonda Angoli Schermo", action: #selector(toggleRoundedCorners), keyEquivalent: "")
        roundMenuItem.target = self
        roundMenuItem.state = preferences.isRoundedCornersEnabled ? .on : .off
        roundMenuItem.isEnabled = preferences.isNotchCamouflageEnabled
        menu.addItem(roundMenuItem)
        
        // Shuffle Toggle
        shuffleMenuItem = NSMenuItem(title: "Auto-Shuffle Sfondi", action: #selector(toggleShuffle), keyEquivalent: "")
        shuffleMenuItem.target = self
        shuffleMenuItem.state = preferences.isShuffleEnabled ? .on : .off
        menu.addItem(shuffleMenuItem)
        
        // Shuffle On Wake Toggle
        wakeMenuItem = NSMenuItem(title: "Cambia a ogni Risveglio (Wake Up)", action: #selector(toggleShuffleOnWake), keyEquivalent: "")
        wakeMenuItem.target = self
        wakeMenuItem.state = preferences.shuffleOnWake ? .on : .off
        menu.addItem(wakeMenuItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Interval Submenu
        intervalSubmenu = NSMenu(title: "Intervallo Shuffle")
        for option in Preferences.availableIntervals {
            let item = NSMenuItem(title: option.label, action: #selector(intervalSelected(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = option.seconds
            item.state = (preferences.shuffleInterval == option.seconds) ? .on : .off
            intervalSubmenu.addItem(item)
        }
        let intervalParent = NSMenuItem(title: "Intervallo Shuffle", action: nil, keyEquivalent: "")
        intervalParent.submenu = intervalSubmenu
        menu.addItem(intervalParent)
        
        // Order Submenu
        orderSubmenu = NSMenu(title: "Ordine Sfondi")
        for order in ShuffleOrder.allCases {
            let item = NSMenuItem(title: order.displayName, action: #selector(orderSelected(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = order
            item.state = (preferences.shuffleOrder == order) ? .on : .off
            orderSubmenu.addItem(item)
        }
        let orderParent = NSMenuItem(title: "Ordine Sfondi", action: nil, keyEquivalent: "")
        orderParent.submenu = orderSubmenu
        menu.addItem(orderParent)
        
        menu.addItem(NSMenuItem.separator())
        
        // Current wallpaper item
        let currentName = wallpaperManager.currentWallpaperURL?.deletingPathExtension().lastPathComponent ?? "Nessuno"
        currentWallpaperItem = NSMenuItem(title: "Sfondo: \(currentName)", action: #selector(revealCurrentInFinder), keyEquivalent: "")
        currentWallpaperItem.target = self
        currentWallpaperItem.toolTip = "Fai clic per mostrare nel Finder"
        menu.addItem(currentWallpaperItem)
        
        // Choose folder
        let folderItem = NSMenuItem(title: "Scegli Cartella Sfondi...", action: #selector(chooseFolderClicked), keyEquivalent: "")
        folderItem.target = self
        menu.addItem(folderItem)
        
        // Settings Window
        let settingsItem = NSMenuItem(title: "Galleria Sfondi & Impostazioni...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.keyEquivalentModifierMask = .command
        settingsItem.target = self
        menu.addItem(settingsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Launch at login
        loginMenuItem = NSMenuItem(title: "Avvia al Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginMenuItem.target = self
        loginMenuItem.state = launchAtLogin.isEnabled ? .on : .off
        menu.addItem(loginMenuItem)
        
        // Quit
        let quitItem = NSMenuItem(title: "Esci da TopNotch Shuffle", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = .command
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    // MARK: - NSMenuDelegate
    
    func menuWillOpen(_ menu: NSMenu) {
        notchMenuItem.state = preferences.isNotchCamouflageEnabled ? .on : .off
        roundMenuItem.state = preferences.isRoundedCornersEnabled ? .on : .off
        roundMenuItem.isEnabled = preferences.isNotchCamouflageEnabled
        shuffleMenuItem.state = preferences.isShuffleEnabled ? .on : .off
        wakeMenuItem.state = preferences.shuffleOnWake ? .on : .off
        
        let currentName = wallpaperManager.currentWallpaperURL?.deletingPathExtension().lastPathComponent ?? "Nessuno"
        currentWallpaperItem.title = "Sfondo: \(currentName)"
        
        for item in intervalSubmenu.items {
            if let seconds = item.representedObject as? TimeInterval {
                item.state = (preferences.shuffleInterval == seconds) ? .on : .off
            }
        }
        
        for item in orderSubmenu.items {
            if let order = item.representedObject as? ShuffleOrder {
                item.state = (preferences.shuffleOrder == order) ? .on : .off
            }
        }
        
        loginMenuItem.state = launchAtLogin.isEnabled ? .on : .off
    }
    
    // MARK: - Actions
    
    @objc private func nextWallpaperClicked() {
        wallpaperManager.nextWallpaper()
    }
    
    @objc private func previousWallpaperClicked() {
        wallpaperManager.previousWallpaper()
    }
    
    @objc private func toggleNotch() {
        preferences.isNotchCamouflageEnabled.toggle()
        wallpaperManager.reapplyCurrentWallpaper()
    }
    
    @objc private func toggleRoundedCorners() {
        preferences.isRoundedCornersEnabled.toggle()
        wallpaperManager.reapplyCurrentWallpaper()
    }
    
    @objc private func toggleShuffle() {
        preferences.isShuffleEnabled.toggle()
    }
    
    @objc private func toggleShuffleOnWake() {
        preferences.shuffleOnWake.toggle()
    }
    
    @objc private func intervalSelected(_ sender: NSMenuItem) {
        if let seconds = sender.representedObject as? TimeInterval {
            preferences.shuffleInterval = seconds
        }
    }
    
    @objc private func orderSelected(_ sender: NSMenuItem) {
        if let order = sender.representedObject as? ShuffleOrder {
            preferences.shuffleOrder = order
        }
    }
    
    @objc private func revealCurrentInFinder() {
        if let url = wallpaperManager.currentWallpaperURL {
            NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
        }
    }
    
    @objc private func chooseFolderClicked() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Seleziona Cartella Sfondi"
        panel.directoryURL = URL(fileURLWithPath: preferences.wallpaperFolderPath)
        
        if panel.runModal() == .OK, let url = panel.url {
            preferences.wallpaperFolderPath = url.path
            wallpaperManager.reloadWallpapers()
            wallpaperManager.nextWallpaper()
        }
        
        if settingsWindow == nil || !settingsWindow!.isVisible {
            NSApp.setActivationPolicy(.accessory)
        }
    }
    
    @objc func openSettings() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 840, height: 620),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.center()
            window.title = "TopNotch Shuffle — Impostazioni"
            window.contentView = NSHostingView(rootView: SettingsView())
            window.isReleasedWhenClosed = false
            window.delegate = self
            settingsWindow = window
        }
        
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()
    }
    
    // MARK: - NSWindowDelegate
    
    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window == settingsWindow {
            NSApp.setActivationPolicy(.accessory)
        }
    }
    
    @objc private func toggleLaunchAtLogin() {
        launchAtLogin.toggleLaunchAtLogin()
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
