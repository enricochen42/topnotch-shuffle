import SwiftUI

struct DisplayNotchView: View {
    @ObservedObject var preferences = Preferences.shared
    @ObservedObject var wallpaperManager = WallpaperManager.shared
    @ObservedObject var screenManager = ScreenManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Interactive Preview
                VStack(alignment: .leading, spacing: 8) {
                    Text(loc.tr("Live Preview", "Anteprima dal Vivo"))
                        .font(.headline)
                    
                    NotchPreviewView(
                        wallpaperURL: wallpaperManager.currentWallpaperURL,
                        isNotchEnabled: preferences.isNotchCamouflageEnabled,
                        isRoundedCornersEnabled: preferences.isRoundedCornersEnabled,
                        cornerRadius: preferences.cornerRadius
                    )
                    .frame(height: 220)
                    
                    if let current = wallpaperManager.currentWallpaperURL {
                        HStack {
                            Text(loc.tr("Active wallpaper:", "Sfondo attivo:"))
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(current.lastPathComponent)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                        }
                    }
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
                
                // Notch Camouflage Settings
                VStack(alignment: .leading, spacing: 16) {
                    Text(loc.tr("Notch Customization", "Personalizzazione Notch"))
                        .font(.headline)
                    
                    // Main Notch Toggle
                    Toggle(isOn: $preferences.isNotchCamouflageEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Hide Notch (Black Bar)", "Nascondi la Notch (Barra Nera)"))
                                .font(.body.weight(.semibold))
                            Text(loc.tr(
                                "Applies a solid black bar across the top of the wallpaper to seamlessly camouflage the MacBook notch and darken the menu bar.",
                                "Applica una barra nera al top dello sfondo per mimetizzare completamente la notch del MacBook."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    
                    Divider()
                    
                    // Rounded Corners Toggle
                    Toggle(isOn: $preferences.isRoundedCornersEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Round Upper Screen Corners", "Arrotonda gli Angoli Superiori"))
                                .font(.body.weight(.semibold))
                            Text(loc.tr(
                                "Rounds the corners of the wallpaper beneath the black bar to match the curved bezel of the MacBook.",
                                "Arrotonda gli angoli dello sfondo sotto la barra nera per abbinarsi al profilo curvo del MacBook."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    .disabled(!preferences.isNotchCamouflageEnabled)
                    
                    // Corner Radius Slider
                    if preferences.isNotchCamouflageEnabled && preferences.isRoundedCornersEnabled {
                        HStack(spacing: 12) {
                            Text("\(loc.tr("Corner Radius", "Raggio Curvatura")):")
                                .font(.subheadline)
                            
                            Slider(value: $preferences.cornerRadius, in: 6...24, step: 1) {
                                Text(loc.tr("Corner Radius", "Raggio Curvatura"))
                            }
                            
                            Text("\(Int(preferences.cornerRadius)) pt")
                                .font(.subheadline.monospacedDigit().weight(.semibold))
                                .frame(width: 45, alignment: .trailing)
                            
                            Button(loc.tr("Reset (12pt)", "Ripristina (12pt)")) {
                                preferences.cornerRadius = 12.0
                            }
                            .font(.caption)
                            .buttonStyle(.bordered)
                        }
                        .padding(.leading, 24)
                    }
                    
                    Divider()
                    
                    // Scaling Mode
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Wallpaper Scaling", "Adattamento Sfondo"))
                                .font(.body.weight(.semibold))
                            Text(loc.tr(
                                "How to fit the image to the display resolution.",
                                "Come adattare l'immagine alla risoluzione del display."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        Spacer()
                        Picker("", selection: $preferences.scalingMode) {
                            ForEach(ScalingMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .frame(width: 200)
                    }
                    
                    Divider()
                    
                    // Multi-display behavior
                    Toggle(isOn: $preferences.applyToAllDisplays) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Apply black bar to external monitors as well", "Applica barra nera anche ai monitor esterni"))
                                .font(.body.weight(.semibold))
                            Text(loc.tr(
                                "If disabled, the black bar is only applied to physical displays that have a notch.",
                                "Se disattivato, la barra nera verrà applicata solo ai display fisici dotati di notch."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
                
                // Connected Screens Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(loc.tr("Detected Displays", "Schermi Rilevati"))
                            .font(.headline)
                        Spacer()
                        Button(action: { screenManager.refreshScreens() }) {
                            Label(loc.tr("Refresh Displays", "Rileva Schermi"), systemImage: "arrow.clockwise")
                                .font(.caption)
                        }
                        .buttonStyle(.borderless)
                    }
                    
                    ForEach(screenManager.screens) { screen in
                        HStack(spacing: 12) {
                            Image(systemName: screen.hasNotch ? "laptopcomputer" : "display")
                                .font(.title2)
                                .foregroundColor(.accentColor)
                                .frame(width: 32)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(screen.name)
                                    .font(.subheadline.weight(.semibold))
                                Text("\(loc.tr("Resolution", "Risoluzione")): \(screen.resolutionDescription)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            if screen.hasNotch {
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.seal.fill")
                                    Text(loc.tr("Notch Detected", "Notch Rilevata"))
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.green)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.green.opacity(0.12))
                                .cornerRadius(6)
                            } else {
                                HStack(spacing: 4) {
                                    Image(systemName: "minus.circle")
                                    Text(loc.tr("No Notch", "Senza Notch"))
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.secondary.opacity(0.12))
                                .cornerRadius(6)
                            }
                        }
                        .padding(10)
                        .background(Color(nsColor: .windowBackgroundColor).opacity(0.6))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
            }
            .padding(16)
        }
    }
}
