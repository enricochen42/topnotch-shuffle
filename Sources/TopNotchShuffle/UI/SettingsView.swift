import SwiftUI

struct SettingsView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case wallpapers
        case notch
        case general
        
        var id: String { rawValue }
        
        func title(loc: LocalizationManager) -> String {
            switch self {
            case .wallpapers:
                return loc.tr("Wallpapers & Shuffle", "Sfondi & Shuffle")
            case .notch:
                return loc.tr("Notch & Displays", "Notch & Display")
            case .general:
                return loc.tr("Settings", "Impostazioni")
            }
        }
        
        var icon: String {
            switch self {
            case .wallpapers: return "photo.on.rectangle.angled"
            case .notch: return "laptopcomputer"
            case .general: return "gearshape"
            }
        }
    }
    
    @ObservedObject var loc = LocalizationManager.shared
    @State private var selectedTab: Tab = .wallpapers
    
    var body: some View {
        VStack(spacing: 0) {
            // Tab picker & Language Selector Header
            HStack(spacing: 8) {
                ForEach(Tab.allCases) { tab in
                    Button(action: { selectedTab = tab }) {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                            Text(tab.title(loc: loc))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(selectedTab == tab ? Color.accentColor : Color.clear)
                        .foregroundColor(selectedTab == tab ? .white : .primary)
                        .cornerRadius(7)
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()
                
                // Language Picker in header
                HStack(spacing: 6) {
                    Image(systemName: "globe")
                        .foregroundColor(.secondary)
                    Picker("", selection: $loc.currentLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    .frame(width: 110)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color(nsColor: .windowBackgroundColor))
            
            Divider()
            
            // Tab contents
            Group {
                switch selectedTab {
                case .wallpapers:
                    WallpaperGalleryView()
                case .notch:
                    DisplayNotchView()
                case .general:
                    AboutView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 840, minHeight: 620)
    }
}
