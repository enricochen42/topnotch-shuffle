import SwiftUI

struct SettingsView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case wallpapers = "Sfondi & Shuffle"
        case notch = "Notch & Display"
        case general = "Impostazioni"
        
        var id: String { rawValue }
        
        var icon: String {
            switch self {
            case .wallpapers: return "photo.on.rectangle.angled"
            case .notch: return "laptopcomputer"
            case .general: return "gearshape"
            }
        }
    }
    
    @State private var selectedTab: Tab = .wallpapers
    
    var body: some View {
        VStack(spacing: 0) {
            // Tab picker
            HStack(spacing: 8) {
                ForEach(Tab.allCases) { tab in
                    Button(action: { selectedTab = tab }) {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                            Text(tab.rawValue)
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
        .frame(minWidth: 720, minHeight: 520)
    }
}
