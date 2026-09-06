import SwiftUI
import AppKit

struct WallpaperGalleryView: View {
    @ObservedObject var preferences = Preferences.shared
    @ObservedObject var wallpaperManager = WallpaperManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    
    @State private var searchText: String = ""
    @State private var selectedURL: URL?
    
    var filteredWallpapers: [URL] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return wallpaperManager.availableWallpapers
        } else {
            return wallpaperManager.availableWallpapers.filter {
                $0.lastPathComponent.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    let columns = [
        GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // Header: Folder selection & search
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "folder.fill")
                        .foregroundColor(.accentColor)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(loc.tr("Wallpaper Folder", "Cartella Sfondi"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(preferences.wallpaperFolderPath)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    
                    Spacer()
                    
                    Button(action: selectFolder) {
                        Label(loc.tr("Change Folder...", "Cambia Cartella..."), systemImage: "folder.badge.gearshape")
                    }
                    .buttonStyle(.bordered)
                    
                    Button(action: revealFolderInFinder) {
                        Image(systemName: "arrow.up.right.square")
                    }
                    .help(loc.tr("Reveal folder in Finder", "Mostra cartella nel Finder"))
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                
                // Shuffle bar & Controls
                HStack(spacing: 14) {
                    // Shuffle toggle
                    Toggle(isOn: $preferences.isShuffleEnabled) {
                        Label(
                            preferences.isShuffleEnabled ? loc.tr("Shuffle Active", "Shuffle Attivo") : loc.tr("Shuffle Paused", "Shuffle In Pausa"),
                            systemImage: preferences.isShuffleEnabled ? "shuffle.circle.fill" : "pause.circle"
                        )
                        .fontWeight(.semibold)
                    }
                    .toggleStyle(.button)
                    .tint(preferences.isShuffleEnabled ? .green : .secondary)
                    
                    // Shuffle on Wake toggle
                    Toggle(isOn: $preferences.shuffleOnWake) {
                        Label(loc.tr("On Wake Up", "Al Risveglio"), systemImage: preferences.shuffleOnWake ? "sun.max.fill" : "sun.max")
                            .font(.subheadline.weight(.medium))
                    }
                    .toggleStyle(.button)
                    .tint(preferences.shuffleOnWake ? .orange : .secondary)
                    .help(loc.tr("Change wallpaper automatically whenever Mac wakes or lid opens", "Cambia sfondo automaticamente ogni volta che risvegli il Mac o apri il coperchio"))
                    
                    // Previous / Next buttons
                    HStack(spacing: 4) {
                        Button(action: { wallpaperManager.previousWallpaper() }) {
                            Image(systemName: "chevron.backward")
                        }
                        .help(loc.tr("Previous wallpaper", "Sfondo precedente"))
                        
                        Button(action: { wallpaperManager.nextWallpaper() }) {
                            Label(loc.tr("Next", "Successivo"), systemImage: "forward.fill")
                        }
                        .help(loc.tr("Switch to next wallpaper now", "Passa al prossimo sfondo ora"))
                    }
                    .buttonStyle(.bordered)
                    
                    // Interval selector
                    Picker("\(loc.tr("Interval", "Intervallo")):", selection: $preferences.shuffleInterval) {
                        ForEach(Preferences.availableIntervals) { option in
                            Text(option.label).tag(option.seconds)
                        }
                    }
                    .frame(width: 220)
                    
                    // Order
                    Picker("\(loc.tr("Order", "Ordine")):", selection: $preferences.shuffleOrder) {
                        ForEach(ShuffleOrder.allCases) { order in
                            Text(order.displayName).tag(order)
                        }
                    }
                    .frame(width: 155)
                    
                    Spacer()
                    
                    // Countdown display
                    if preferences.isShuffleEnabled || preferences.shuffleOnWake {
                        HStack(spacing: 4) {
                            Image(systemName: preferences.shuffleInterval == Preferences.intervalWakeUpOnly ? "sun.max.fill" : "timer")
                                .font(.caption)
                            Text(wallpaperManager.countdownString)
                                .font(.caption.monospacedDigit())
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.12))
                        .cornerRadius(6)
                    }
                }
                .padding(.horizontal, 16)
                
                // Filter search & count
                HStack {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField(loc.tr("Search wallpapers by name...", "Cerca sfondo per nome..."), text: $searchText)
                            .textFieldStyle(.plain)
                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(6)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(8)
                    
                    Spacer()
                    
                    Text("\(filteredWallpapers.count) \(loc.tr("wallpapers", "sfondi"))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button(action: { wallpaperManager.reloadWallpapers() }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.plain)
                    .help(loc.tr("Reload list", "Ricarica elenco"))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
            .background(Color(nsColor: .windowBackgroundColor).opacity(0.5))
            
            Divider()
            
            // Wallpapers Grid
            ScrollView {
                if filteredWallpapers.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text(loc.tr("No wallpapers found", "Nessuno sfondo trovato"))
                            .font(.headline)
                        Text(loc.tr("Choose a folder containing images (PNG, JPG, HEIC, WebP)", "Scegli una cartella contenente immagini (PNG, JPG, HEIC, WebP)"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Button(loc.tr("Choose Folder...", "Scegli Cartella...")) {
                            selectFolder()
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, minHeight: 250)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(filteredWallpapers, id: \.self) { url in
                            WallpaperThumbnailCard(
                                url: url,
                                isCurrent: wallpaperManager.currentWallpaperURL == url,
                                onSelect: {
                                    wallpaperManager.setSpecificWallpaper(url)
                                }
                            )
                        }
                    }
                    .padding(16)
                }
            }
        }
    }
    
    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = loc.tr("Select Folder", "Seleziona Cartella")
        panel.directoryURL = URL(fileURLWithPath: preferences.wallpaperFolderPath)
        
        if panel.runModal() == .OK, let selectedURL = panel.url {
            preferences.wallpaperFolderPath = selectedURL.path
            wallpaperManager.reloadWallpapers()
        }
    }
    
    private func revealFolderInFinder() {
        let url = URL(fileURLWithPath: preferences.wallpaperFolderPath)
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: url.path)
    }
}

struct WallpaperThumbnailCard: View {
    let url: URL
    let isCurrent: Bool
    let onSelect: () -> Void
    
    @ObservedObject var loc = LocalizationManager.shared
    @State private var thumbnail: NSImage?
    @State private var isHovered: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                // Image preview
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(nsColor: .controlBackgroundColor))
                    
                    if let image = thumbnail {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 100)
                            .clipped()
                    } else {
                        ProgressView()
                            .scaleEffect(0.6)
                    }
                }
                .frame(height: 100)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isCurrent ? Color.accentColor : (isHovered ? Color.white.opacity(0.4) : Color.clear), lineWidth: isCurrent ? 2.5 : 1)
                )
                
                // Active badge
                if isCurrent {
                    HStack(spacing: 3) {
                        Image(systemName: "checkmark.circle.fill")
                        Text(loc.tr("Active", "In Uso"))
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.accentColor)
                    .cornerRadius(6)
                    .padding(6)
                }
                
                // Quick Apply button on hover
                if isHovered && !isCurrent {
                    Button(action: onSelect) {
                        Text(loc.tr("Set", "Imposta"))
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.75))
                            .foregroundColor(.white)
                            .cornerRadius(5)
                    }
                    .buttonStyle(.plain)
                    .padding(6)
                }
            }
            .onHover { hovering in
                isHovered = hovering
            }
            .onTapGesture {
                onSelect()
            }
            
            // File name
            Text(url.deletingPathExtension().lastPathComponent)
                .font(.caption)
                .lineLimit(1)
                .foregroundColor(isCurrent ? .accentColor : .primary)
                .fontWeight(isCurrent ? .semibold : .regular)
        }
        .onAppear {
            loadThumbnail()
        }
        .contextMenu {
            Button(loc.tr("Set as Wallpaper", "Imposta come Sfondo")) {
                onSelect()
            }
            Button(loc.tr("Show in Finder", "Mostra nel Finder")) {
                NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
            }
            Button(loc.tr("Open with Preview", "Apri con Anteprima")) {
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    private func loadThumbnail() {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else { return }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: 320
            ]
            if let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) {
                let img = NSImage(cgImage: cgImage, size: NSSize(width: 160, height: 100))
                DispatchQueue.main.async {
                    self.thumbnail = img
                }
            }
        }
    }
}
