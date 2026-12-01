import AppKit
import Foundation
import Combine

final class WallpaperManager: ObservableObject {
    static let shared = WallpaperManager()
    
    private let preferences = Preferences.shared
    private let screenManager = ScreenManager.shared
    private let processor = WallpaperProcessor.shared
    private let fileManager = FileManager.default
    private let loc = LocalizationManager.shared
    
    @Published var availableWallpapers: [URL] = []
    @Published var currentWallpaperURL: URL?
    @Published var isProcessing: Bool = false
    @Published var secondsRemaining: Int = 0
    @Published var errorMessage: String?
    
    private var shuffleTimer: Timer?
    private var countdownTimer: Timer?
    private var shuffleDeck: [URL] = []
    private var historyStack: [URL] = []
    private var cancellables = Set<AnyCancellable>()
    
    private var isApplying: Bool = false
    private var pendingURL: URL?
    
    private var isSystemSleeping: Bool = false
    private var isWakeShufflePending: Bool = false
    private var lastWakeShuffleTime: Date = Date.distantPast
    private var wakeDebounceWorkItem: DispatchWorkItem?
    private var wakeRetryCount: Int = 0
    private var inProgressWallpaperURL: URL?
    
    private let supportedExtensions = Set(["jpg", "jpeg", "png", "webp", "heic", "tif", "tiff"])
    
    private init() {
        setupBindings()
        setupNotifications()
        reloadWallpapers()
        
        // Restore current wallpaper from preferences if available
        if !preferences.currentWallpaperPath.isEmpty {
            let url = URL(fileURLWithPath: preferences.currentWallpaperPath)
            if fileManager.fileExists(atPath: url.path) {
                currentWallpaperURL = url
            }
        }
        
        // Setup initial timer
        resetShuffleTimer()
        
        // Trigger on launch if requested, or apply initial wallpaper
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self else { return }
            if self.preferences.shuffleOnLaunch {
                self.nextWallpaper()
            } else if let current = self.currentWallpaperURL {
                self.applyWallpaper(current)
            } else if !self.availableWallpapers.isEmpty {
                self.nextWallpaper()
            }
        }
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Observe preference changes to restart timer or reapply settings
        preferences.$isShuffleEnabled
            .dropFirst()
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.resetShuffleTimer()
                }
            }
            .store(in: &cancellables)
        
        preferences.$shuffleInterval
            .dropFirst()
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.resetShuffleTimer()
                }
            }
            .store(in: &cancellables)
        
        preferences.$wallpaperFolderPath
            .dropFirst()
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.reloadWallpapers()
                    self?.nextWallpaper()
                }
            }
            .store(in: &cancellables)
        
        preferences.$includeSubfolders
            .dropFirst()
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.reloadWallpapers()
                }
            }
            .store(in: &cancellables)
        
        // Changes that affect rendering of current wallpaper
        Publishers.Merge4(
            preferences.$isNotchCamouflageEnabled.map { _ in () },
            preferences.$isRoundedCornersEnabled.map { _ in () },
            preferences.$cornerRadius.map { _ in () },
            preferences.$applyToAllDisplays.map { _ in () }
        )
        .dropFirst(4)
        .debounce(for: .milliseconds(150), scheduler: RunLoop.main)
        .sink { [weak self] _ in
            self?.processor.clearCache()
            self?.reapplyCurrentWallpaper()
        }
        .store(in: &cancellables)
        
        preferences.$scalingMode
            .dropFirst()
            .debounce(for: .milliseconds(150), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.processor.clearCache()
                self?.reapplyCurrentWallpaper()
            }
            .store(in: &cancellables)
        
        screenManager.onScreensChanged = { [weak self] in
            guard let self = self else { return }
            guard !self.isSystemSleeping else { return }
            
            if self.isWakeShufflePending {
                // Displays just reconnected or turned on after wake/clamshell!
                // Trigger the pending wake shuffle now that screens are available.
                self.scheduleWakeShuffle(delay: 0.3)
            } else {
                // Normal screen change while awake (e.g. resolution change or external monitor)
                self.reapplyCurrentWallpaper()
            }
        }
    }
    
    private func setupNotifications() {
        let wsCenter = NSWorkspace.shared.notificationCenter
        
        // 1. Sleep notifications
        wsCenter.addObserver(
            self,
            selector: #selector(handleSystemSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )
        wsCenter.addObserver(
            self,
            selector: #selector(handleSystemSleep),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        
        // 2. Wake notifications
        wsCenter.addObserver(
            self,
            selector: #selector(handleWakeEvent),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        wsCenter.addObserver(
            self,
            selector: #selector(handleWakeEvent),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
        wsCenter.addObserver(
            self,
            selector: #selector(handleWakeEvent),
            name: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil
        )
        
        // 3. Screen Unlock notification (system-wide distributed)
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleScreenUnlocked),
            name: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )
        
        // 4. Active Space Changed (switching Mission Control spaces or unlocking into desktop)
        wsCenter.addObserver(
            self,
            selector: #selector(handleSpaceChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
    }
    
    @objc private func handleSystemSleep() {
        isSystemSleeping = true
        wakeDebounceWorkItem?.cancel()
        wakeDebounceWorkItem = nil
        spaceChangeDebounceWorkItem?.cancel()
    }
    
    @objc private func handleWakeEvent() {
        isSystemSleeping = false
        
        guard preferences.shuffleOnWake else { return }
        
        let now = Date()
        guard now.timeIntervalSince(lastWakeShuffleTime) > 4.0 else { return }
        
        wakeRetryCount = 0
        isWakeShufflePending = true
        scheduleWakeShuffle(delay: 0.8)
    }
    
    @objc private func handleScreenUnlocked() {
        isSystemSleeping = false
        
        // In macOS Sonoma and Sequoia, setDesktopImageURL applied while the screen is locked
        // only changes the lock screen space, leaving the user's desktop space untouched.
        // When the screen unlocks, WindowServer transitions to the user's desktop space.
        // We reapply the active wallpaper so the desktop space immediately updates!
        if isWakeShufflePending {
            wakeRetryCount = 0
            scheduleWakeShuffle(delay: 0.2)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self = self, !self.isSystemSleeping else { return }
                self.reapplyCurrentWallpaper()
            }
        }
    }
    
    private var spaceChangeDebounceWorkItem: DispatchWorkItem?
    
    @objc private func handleSpaceChanged() {
        guard !isSystemSleeping else { return }
        guard !isWakeShufflePending else { return }
        
        spaceChangeDebounceWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, !self.isSystemSleeping, !self.isWakeShufflePending else { return }
            self.reapplyCurrentWallpaper()
        }
        spaceChangeDebounceWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }
    
    private func scheduleWakeShuffle(delay: TimeInterval) {
        wakeDebounceWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.performWakeShuffle()
        }
        wakeDebounceWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }
    
    private func performWakeShuffle() {
        guard isWakeShufflePending else { return }
        guard !isSystemSleeping else { return }
        
        screenManager.refreshScreens()
        guard screenManager.hasValidScreens else {
            // Displays not ready yet (e.g. waking from clamshell/deep sleep)
            if wakeRetryCount < 3 {
                wakeRetryCount += 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                    guard let self = self, self.isWakeShufflePending, !self.isSystemSleeping else { return }
                    self.performWakeShuffle()
                }
            }
            return
        }
        
        wakeRetryCount = 0
        isWakeShufflePending = false
        lastWakeShuffleTime = Date()
        nextWallpaper()
    }
    
    // MARK: - Wallpapers Discovery
    
    func reloadWallpapers() {
        let folderPath = preferences.wallpaperFolderPath
        let folderURL = URL(fileURLWithPath: folderPath)
        
        var isDir: ObjCBool = false
        guard fileManager.fileExists(atPath: folderURL.path, isDirectory: &isDir), isDir.boolValue else {
            availableWallpapers = []
            shuffleDeck = []
            return
        }
        
        var foundURLs: [URL] = []
        
        if preferences.includeSubfolders {
            if let enumerator = fileManager.enumerator(
                at: folderURL,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) {
                for case let fileURL as URL in enumerator {
                    let ext = fileURL.pathExtension.lowercased()
                    if supportedExtensions.contains(ext) {
                        foundURLs.append(fileURL)
                    }
                }
            }
        } else {
            if let contents = try? fileManager.contentsOfDirectory(
                at: folderURL,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            ) {
                for fileURL in contents {
                    let ext = fileURL.pathExtension.lowercased()
                    if supportedExtensions.contains(ext) {
                        foundURLs.append(fileURL)
                    }
                }
            }
        }
        
        foundURLs.sort { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        
        self.availableWallpapers = foundURLs
        self.shuffleDeck = foundURLs.shuffled()
    }
    
    // MARK: - Shuffle & Navigation
    
    func nextWallpaper() {
        guard !availableWallpapers.isEmpty else { return }
        
        let targetURL: URL
        switch preferences.shuffleOrder {
        case .random:
            if shuffleDeck.isEmpty {
                shuffleDeck = availableWallpapers.shuffled()
                if shuffleDeck.count > 1 && shuffleDeck.first == currentWallpaperURL {
                    shuffleDeck.swapAt(0, shuffleDeck.count - 1)
                }
            }
            targetURL = shuffleDeck.removeFirst()
            
        case .sequential:
            if let current = currentWallpaperURL,
               let currentIndex = availableWallpapers.firstIndex(of: current) {
                let nextIndex = (currentIndex + 1) % availableWallpapers.count
                targetURL = availableWallpapers[nextIndex]
            } else {
                targetURL = availableWallpapers[0]
            }
        }
        
        if let current = currentWallpaperURL {
            historyStack.append(current)
            if historyStack.count > 50 {
                historyStack.removeFirst()
            }
        }
        
        applyWallpaper(targetURL)
        resetShuffleTimer()
    }
    
    func previousWallpaper() {
        guard !historyStack.isEmpty else { return }
        let prevURL = historyStack.removeLast()
        applyWallpaper(prevURL)
        resetShuffleTimer()
    }
    
    func setSpecificWallpaper(_ url: URL) {
        if let current = currentWallpaperURL, current != url {
            historyStack.append(current)
            if historyStack.count > 50 {
                historyStack.removeFirst()
            }
        }
        applyWallpaper(url)
        resetShuffleTimer()
    }
    
    func reapplyCurrentWallpaper() {
        guard !isSystemSleeping else { return }
        guard let target = inProgressWallpaperURL ?? currentWallpaperURL else { return }
        applyWallpaper(target)
    }
    
    // MARK: - Timer Management
    
    func resetShuffleTimer() {
        shuffleTimer?.invalidate()
        shuffleTimer = nil
        countdownTimer?.invalidate()
        countdownTimer = nil
        
        guard preferences.isShuffleEnabled && !availableWallpapers.isEmpty else {
            secondsRemaining = 0
            return
        }
        
        let interval = preferences.shuffleInterval
        
        if interval == Preferences.intervalWakeUpOnly {
            secondsRemaining = 0
            return
        }
        
        secondsRemaining = Int(interval)
        
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.secondsRemaining > 0 {
                self.secondsRemaining -= 1
            }
        }
        RunLoop.main.add(countdownTimer!, forMode: .common)
        
        shuffleTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.nextWallpaper()
        }
        RunLoop.main.add(shuffleTimer!, forMode: .common)
    }
    
    // MARK: - Apply Wallpaper to Screens
    
    private func applyWallpaper(_ url: URL) {
        if isApplying {
            pendingURL = url
            return
        }
        
        screenManager.refreshScreens()
        guard screenManager.hasValidScreens else {
            // No valid displays available (e.g. lid closed or screens sleeping)
            pendingURL = url
            return
        }
        
        isApplying = true
        isProcessing = true
        inProgressWallpaperURL = url
        errorMessage = nil
        
        let screens = screenManager.screens
        let isNotchEnabled = preferences.isNotchCamouflageEnabled
        let isRounded = preferences.isRoundedCornersEnabled
        let cornerRadius = preferences.cornerRadius
        let applyAll = preferences.applyToAllDisplays
        let scaling = preferences.scalingMode
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            var successCount = 0
            
            for screenInfo in screens {
                if let processedURL = self.processor.processWallpaper(
                    sourceURL: url,
                    screenInfo: screenInfo,
                    isNotchCamouflageEnabled: isNotchEnabled,
                    isRoundedCornersEnabled: isRounded,
                    cornerRadius: cornerRadius,
                    applyToAllDisplays: applyAll,
                    scalingMode: scaling
                ) {
                    let setDesktopAction = {
                        guard let targetScreen = self.screenManager.findLiveScreen(for: screenInfo) else {
                            return
                        }
                        do {
                            let options: [NSWorkspace.DesktopImageOptionKey: Any] = [
                                .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
                                .allowClipping: true
                            ]
                            try NSWorkspace.shared.setDesktopImageURL(processedURL, for: targetScreen, options: options)
                            successCount += 1
                        } catch {
                            print("Error setting desktop image for screen \(screenInfo.id): \(error)")
                        }
                    }
                    
                    if Thread.isMainThread {
                        setDesktopAction()
                    } else {
                        DispatchQueue.main.sync(execute: setDesktopAction)
                    }
                }
            }
            
            DispatchQueue.main.async {
                self.isApplying = false
                self.isProcessing = false
                self.inProgressWallpaperURL = nil
                
                if successCount > 0 {
                    self.currentWallpaperURL = url
                    self.preferences.currentWallpaperPath = url.path
                    self.preferences.addToHistory(url.path)
                } else if !self.isSystemSleeping {
                    self.errorMessage = self.loc.tr("Unable to apply wallpaper", "Impossibile applicare il wallpaper")
                }
                
                if let next = self.pendingURL {
                    self.pendingURL = nil
                    self.applyWallpaper(next)
                }
            }
        }
    }
    
    var countdownString: String {
        if preferences.shuffleInterval == Preferences.intervalWakeUpOnly {
            return loc.tr("On Wake Up", "A ogni risveglio")
        }
        guard preferences.isShuffleEnabled else {
            return loc.tr("Shuffle Paused", "Shuffle in pausa")
        }
        let mins = secondsRemaining / 60
        let secs = secondsRemaining % 60
        if mins >= 60 {
            let hours = mins / 60
            let remMins = mins % 60
            return String(format: "%dh %02dm", hours, remMins)
        }
        return String(format: "%02d:%02d", mins, secs)
    }
}
