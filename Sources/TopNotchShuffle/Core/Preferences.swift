import Foundation
import Combine

enum ShuffleOrder: String, CaseIterable, Identifiable {
    case random = "random"
    case sequential = "sequential"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .random:
            return "Casuale (Random)"
        case .sequential:
            return "Sequenziale"
        }
    }
}

enum ScalingMode: String, CaseIterable, Identifiable {
    case fill = "fill"
    case fit = "fit"
    case center = "center"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .fill:
            return "Riempi schermo (Fill)"
        case .fit:
            return "Adatta allo schermo (Fit)"
        case .center:
            return "Centrato (Center)"
        }
    }
}

struct ShuffleIntervalOption: Identifiable {
    let seconds: TimeInterval
    let label: String
    var id: TimeInterval { seconds }
}

final class Preferences: ObservableObject {
    static let shared = Preferences()
    
    static let intervalWakeUpOnly: TimeInterval = -1.0
    
    static let availableIntervals: [ShuffleIntervalOption] = [
        ShuffleIntervalOption(seconds: intervalWakeUpOnly, label: "A ogni risveglio (Wake Up)"),
        ShuffleIntervalOption(seconds: 60, label: "Ogni 1 minuto"),
        ShuffleIntervalOption(seconds: 300, label: "Ogni 5 minuti"),
        ShuffleIntervalOption(seconds: 900, label: "Ogni 15 minuti"),
        ShuffleIntervalOption(seconds: 1800, label: "Ogni 30 minuti"),
        ShuffleIntervalOption(seconds: 3600, label: "Ogni 1 ora"),
        ShuffleIntervalOption(seconds: 7200, label: "Ogni 2 ore"),
        ShuffleIntervalOption(seconds: 21600, label: "Ogni 6 ore"),
        ShuffleIntervalOption(seconds: 43200, label: "Ogni 12 ore"),
        ShuffleIntervalOption(seconds: 86400, label: "Ogni 24 ore (Giornaliero)")
    ]
    
    private let defaults = UserDefaults.standard
    
    // MARK: - Keys
    private enum Key {
        static let wallpaperFolderPath = "wallpaperFolderPath"
        static let isShuffleEnabled = "isShuffleEnabled"
        static let shuffleInterval = "shuffleInterval"
        static let shuffleOrder = "shuffleOrder"
        static let shuffleOnWake = "shuffleOnWake"
        static let shuffleOnLaunch = "shuffleOnLaunch"
        static let includeSubfolders = "includeSubfolders"
        static let isNotchCamouflageEnabled = "isNotchCamouflageEnabled"
        static let isRoundedCornersEnabled = "isRoundedCornersEnabled"
        static let cornerRadius = "cornerRadius"
        static let applyToAllDisplays = "applyToAllDisplays"
        static let scalingMode = "scalingMode"
        static let currentWallpaperPath = "currentWallpaperPath"
        static let recentHistory = "recentHistory"
    }
    
    // MARK: - Published Properties
    
    @Published var wallpaperFolderPath: String {
        didSet {
            defaults.set(wallpaperFolderPath, forKey: Key.wallpaperFolderPath)
        }
    }
    
    @Published var isShuffleEnabled: Bool {
        didSet {
            defaults.set(isShuffleEnabled, forKey: Key.isShuffleEnabled)
        }
    }
    
    @Published var shuffleInterval: TimeInterval {
        didSet {
            defaults.set(shuffleInterval, forKey: Key.shuffleInterval)
            if shuffleInterval == Preferences.intervalWakeUpOnly {
                shuffleOnWake = true
            }
        }
    }
    
    @Published var shuffleOrder: ShuffleOrder {
        didSet {
            defaults.set(shuffleOrder.rawValue, forKey: Key.shuffleOrder)
        }
    }
    
    @Published var shuffleOnWake: Bool {
        didSet {
            defaults.set(shuffleOnWake, forKey: Key.shuffleOnWake)
        }
    }
    
    @Published var shuffleOnLaunch: Bool {
        didSet {
            defaults.set(shuffleOnLaunch, forKey: Key.shuffleOnLaunch)
        }
    }
    
    @Published var includeSubfolders: Bool {
        didSet {
            defaults.set(includeSubfolders, forKey: Key.includeSubfolders)
        }
    }
    
    @Published var isNotchCamouflageEnabled: Bool {
        didSet {
            defaults.set(isNotchCamouflageEnabled, forKey: Key.isNotchCamouflageEnabled)
        }
    }
    
    @Published var isRoundedCornersEnabled: Bool {
        didSet {
            defaults.set(isRoundedCornersEnabled, forKey: Key.isRoundedCornersEnabled)
        }
    }
    
    @Published var cornerRadius: Double {
        didSet {
            defaults.set(cornerRadius, forKey: Key.cornerRadius)
        }
    }
    
    @Published var applyToAllDisplays: Bool {
        didSet {
            defaults.set(applyToAllDisplays, forKey: Key.applyToAllDisplays)
        }
    }
    
    @Published var scalingMode: ScalingMode {
        didSet {
            defaults.set(scalingMode.rawValue, forKey: Key.scalingMode)
        }
    }
    
    @Published var currentWallpaperPath: String {
        didSet {
            defaults.set(currentWallpaperPath, forKey: Key.currentWallpaperPath)
        }
    }
    
    @Published var recentHistory: [String] {
        didSet {
            defaults.set(recentHistory, forKey: Key.recentHistory)
        }
    }
    
    // MARK: - Initialization
    private init() {
        let fileManager = FileManager.default
        let desktopWallpapers = ("~/Desktop/wallpapers" as NSString).expandingTildeInPath
        let pictures = ("~/Pictures" as NSString).expandingTildeInPath
        
        var defaultFolder = pictures
        if fileManager.fileExists(atPath: desktopWallpapers) {
            defaultFolder = desktopWallpapers
        }
        
        self.wallpaperFolderPath = defaults.string(forKey: Key.wallpaperFolderPath) ?? defaultFolder
        
        if defaults.object(forKey: Key.isShuffleEnabled) != nil {
            self.isShuffleEnabled = defaults.bool(forKey: Key.isShuffleEnabled)
        } else {
            self.isShuffleEnabled = true
        }
        
        if defaults.object(forKey: Key.shuffleInterval) != nil {
            self.shuffleInterval = defaults.double(forKey: Key.shuffleInterval)
        } else {
            self.shuffleInterval = 300 // default 5 mins
        }
        
        let storedOrder = defaults.string(forKey: Key.shuffleOrder) ?? ShuffleOrder.random.rawValue
        self.shuffleOrder = ShuffleOrder(rawValue: storedOrder) ?? .random
        
        if defaults.object(forKey: Key.shuffleOnWake) != nil {
            self.shuffleOnWake = defaults.bool(forKey: Key.shuffleOnWake)
        } else {
            self.shuffleOnWake = true // default enabled on wake
        }
        
        self.shuffleOnLaunch = defaults.bool(forKey: Key.shuffleOnLaunch)
        
        if defaults.object(forKey: Key.includeSubfolders) != nil {
            self.includeSubfolders = defaults.bool(forKey: Key.includeSubfolders)
        } else {
            self.includeSubfolders = true
        }
        
        if defaults.object(forKey: Key.isNotchCamouflageEnabled) != nil {
            self.isNotchCamouflageEnabled = defaults.bool(forKey: Key.isNotchCamouflageEnabled)
        } else {
            self.isNotchCamouflageEnabled = true
        }
        
        if defaults.object(forKey: Key.isRoundedCornersEnabled) != nil {
            self.isRoundedCornersEnabled = defaults.bool(forKey: Key.isRoundedCornersEnabled)
        } else {
            self.isRoundedCornersEnabled = true
        }
        
        let storedRadius = defaults.double(forKey: Key.cornerRadius)
        self.cornerRadius = storedRadius > 0 ? storedRadius : 12.0
        
        self.applyToAllDisplays = defaults.bool(forKey: Key.applyToAllDisplays)
        
        let storedScaling = defaults.string(forKey: Key.scalingMode) ?? ScalingMode.fill.rawValue
        self.scalingMode = ScalingMode(rawValue: storedScaling) ?? .fill
        
        self.currentWallpaperPath = defaults.string(forKey: Key.currentWallpaperPath) ?? ""
        self.recentHistory = defaults.stringArray(forKey: Key.recentHistory) ?? []
    }
    
    func addToHistory(_ path: String) {
        var updated = recentHistory.filter { $0 != path }
        updated.insert(path, at: 0)
        if updated.count > 50 {
            updated = Array(updated.prefix(50))
        }
        recentHistory = updated
    }
}
