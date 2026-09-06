import AppKit
import SwiftUI

final class MenuBarController: NSObject, NSMenuDelegate {
    static let shared = MenuBarController()
    
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!
    private var settingsWindow: NSWindow?
    
    private let preferences = Preferences.shared
    private let wallpaperManager = WallpaperManager.shared
    private let launchAtLogin = LaunchAtLoginManager.shared
    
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
        let notchItem = NSMenuItem(title: "Nascondi Notch (Barra Nera)", action: #selector(toggleNotch), keyEquivalent: "")
        notchItem.target = self
        notchItem.state = preferences.isNotchCamouflageEnabled ? .on : .off
        menu.addItem(notchItem)
        
        // Rounded Corners Toggle
        let roundItem = NSMenuItem(title: "Arrotonda Angoli Schermo", action: #selector(toggleRoundedCorners), keyEquivalent: "")
        roundItem.target = self
        roundItem.state = preferences.isRoundedCornersEnabled ? .on : .off
        roundItem.isEnabled = preferences.isNotchCamouflageEnabled
        menu.addItem(roundItem)
        
        // Shuffle Toggle
        let shuffleItem = NSMenuItem(title: "Auto-Shuffle Sfondi", action: #selector(toggleShuffle), keyEquivalent: "")
        shuffleItem.target = self
        shuffleItem.state = preferences.isShuffleEnabled ? .on : .off
        menu.addItem(shuffleItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Interval Submenu
        let intervalMenu = NSMenu(title: "Intervallo Shuffle")
        for option in Preferences.availableIntervals {
            let item = NSMenuItem(title: option.label, action: #selector(intervalSelected(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = option.seconds
            item.state = (preferences.shuffleInterval == option.seconds) ? .on : .off
            intervalMenu.addItem(item)
        }
        let intervalParent = NSMenuItem(title: "Intervallo Shuffle", action: nil, keyEquivalent: "")
        intervalParent.submenu = intervalMenu
        menu.addItem(intervalParent)
        
        // Order Submenu
        let orderMenu = NSMenu(title: "Ordine Sfondi")
        for order in ShuffleOrder.allCases {
            let item = NSMenuItem(title: order.displayName, action: #selector(orderSelected(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = order
            item.state = (preferences.shuffleOrder == order) ? .on : .off
            orderMenu.addItem(item)
        }
        let orderParent = NSMenuItem(title: "Ordine Sfondi", action: nil, keyEquivalent: "")
        orderParent.submenu = orderMenu
        menu.addItem(orderParent)
        
        menu.addItem(NSMenuItem.separator())
        
        // Current wallpaper item
        let currentName = wallpaperManager.currentWallpaperURL?.deletingPathExtension().lastPathComponent ?? "Nessuno"
        let currentItem = NSMenuItem(title: "Sfondo: \(currentName)", action: #selector(revealCurrentInFinder), keyEquivalent: "")
        currentItem.target = self
        currentItem.toolTip = "Fai clic per mostrare nel Finder"
        menu.addItem(currentItem)
        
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
        let loginItem = NSMenuItem(title: "Avvia al Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginItem.target = self
        loginItem.state = launchAtLogin.isEnabled ? .on : .off
        menu.addItem(loginItem)
        
        // Quit
        let quitItem = NSMenuItem(title: "Esci da TopNotch Shuffle", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = .command
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    // MARK: - NSMenuDelegate
    
    func menuWillOpen(_ menu: NSMenu) {
        buildMenu()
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
    }
    
    @objc private func toggleRoundedCorners() {
        preferences.isRoundedCornersEnabled.toggle()
    }
    
    @objc private func toggleShuffle() {
        preferences.isShuffleEnabled.toggle()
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
    }
    
    @objc func openSettings() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.center()
            window.title = "TopNotch Shuffle — Impostazioni"
            window.contentView = NSHostingView(rootView: SettingsView())
            window.isReleasedWhenClosed = false
            settingsWindow = window
        }
        
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
    
    @objc private func toggleLaunchAtLogin() {
        launchAtLogin.toggleLaunchAtLogin()
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
