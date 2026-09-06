import SwiftUI
import AppKit

struct AboutView: View {
    @ObservedObject var preferences = Preferences.shared
    @ObservedObject var launchAtLogin = LaunchAtLoginManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    
    @State private var isTopNotchRunning: Bool = false
    @State private var terminationStatus: String?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // App Header Card
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(
                                colors: [Color.blue.opacity(0.8), Color.purple.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 64, height: 64)
                        
                        Image(systemName: "sparkles.rectangle.stack.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TopNotch Shuffle")
                            .font(.title2.weight(.bold))
                        Text(loc.tr("Version 1.0.0 • Native macOS Utility", "Versione 1.0.0 • Native macOS Utility"))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text(loc.tr(
                            "Hide the notch with a black bar and automatically shuffle your favorite wallpapers.",
                            "Nascondi la notch con una barra nera e sfoglia automaticamente i tuoi sfondi preferiti."
                        ))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
                
                // Language Selection Card
                VStack(alignment: .leading, spacing: 10) {
                    Text(loc.tr("Language / Lingua", "Lingua / Language"))
                        .font(.headline)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Application Language", "Lingua dell'applicazione"))
                                .font(.body.weight(.medium))
                            Text(loc.tr("Choose between English and Italian", "Scegli tra Italiano e Inglese"))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Picker("", selection: $loc.currentLanguage) {
                            ForEach(AppLanguage.allCases) { lang in
                                Text(lang.displayName).tag(lang)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 180)
                    }
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
                
                // TopNotch conflict status card
                if isTopNotchRunning {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                                .font(.title3)
                            Text(loc.tr("Original TopNotch app is running", "Rilevata App TopNotch in esecuzione"))
                                .font(.headline)
                                .foregroundColor(.orange)
                        }
                        
                        Text(loc.tr(
                            "The original TopNotch application is active. Since TopNotch Shuffle handles both notch hiding and automatic shuffling in one app, having both open may cause wallpaper conflicts. We recommend quitting TopNotch.",
                            "L'app esterna TopNotch è attiva. Poiché TopNotch Shuffle gestisce sia la rimozione della notch che il cambio wallpaper, avere entrambe le app aperte potrebbe causare sovrascritture dello sfondo. Si consiglia di chiudere TopNotch."
                        ))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        
                        HStack {
                            Button(action: quitOriginalTopNotch) {
                                Label(loc.tr("Quit Original TopNotch", "Chiudi TopNotch Originale"), systemImage: "xmark.circle")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                            
                            if let status = terminationStatus {
                                Text(status)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                    )
                    .cornerRadius(12)
                } else {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundColor(.green)
                            .font(.title2)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("No Conflict Detected", "Nessun Conflitto Rilevato"))
                                .font(.subheadline.weight(.semibold))
                            Text(loc.tr(
                                "TopNotch Shuffle has full control of both the notch bar and wallpaper shuffle.",
                                "TopNotch Shuffle ha il pieno controllo della barra notch e dello shuffle dello sfondo."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.green.opacity(0.08))
                    .cornerRadius(12)
                }
                
                // System & Launch Settings
                VStack(alignment: .leading, spacing: 14) {
                    Text(loc.tr("Startup & System", "Avvio & Sistema"))
                        .font(.headline)
                    
                    Toggle(isOn: Binding(
                        get: { launchAtLogin.isEnabled },
                        set: { _ in launchAtLogin.toggleLaunchAtLogin() }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Launch at Mac Login", "Avvia al login del Mac"))
                                .font(.body.weight(.medium))
                            Text(loc.tr(
                                "Automatically launch TopNotch Shuffle when starting your Mac.",
                                "Avvia automaticamente TopNotch Shuffle all'avvio del sistema."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    
                    Divider()
                    
                    Toggle(isOn: $preferences.shuffleOnWake) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Change wallpaper on wake from sleep", "Cambia sfondo al risveglio dal sonno"))
                                .font(.body.weight(.medium))
                            Text(loc.tr(
                                "Apply a new wallpaper whenever you open the MacBook lid or wake the screen.",
                                "Applica un nuovo sfondo ogni volta che apri il coperchio o risvegli il Mac."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    
                    Divider()
                    
                    Toggle(isOn: $preferences.includeSubfolders) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.tr("Include subfolders", "Includi sottocartelle"))
                                .font(.body.weight(.medium))
                            Text(loc.tr(
                                "Search for images inside nested folders of the selected wallpaper folder.",
                                "Cerca immagini anche nelle cartelle interne alla cartella selezionata."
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
                
                // Keyboard Shortcuts card
                VStack(alignment: .leading, spacing: 12) {
                    Text(loc.tr("Keyboard Shortcuts", "Scorciatoie da Tastiera"))
                        .font(.headline)
                    
                    Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
                        GridRow {
                            Text("⌥ ⌘ →")
                                .font(.system(.body, design: .monospaced).bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.15))
                                .cornerRadius(4)
                            Text(loc.tr("Switch to next wallpaper (Shuffle Now)", "Passa allo sfondo successivo (Shuffle Now)"))
                                .font(.subheadline)
                        }
                        GridRow {
                            Text("⌥ ⌘ ←")
                                .font(.system(.body, design: .monospaced).bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.15))
                                .cornerRadius(4)
                            Text(loc.tr("Go back to previous wallpaper", "Torna allo sfondo precedente"))
                                .font(.subheadline)
                        }
                        GridRow {
                            Text("⌘ ,")
                                .font(.system(.body, design: .monospaced).bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.15))
                                .cornerRadius(4)
                            Text(loc.tr("Open Settings", "Apri Impostazioni"))
                                .font(.subheadline)
                        }
                    }
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
            }
            .padding(16)
        }
        .onAppear {
            checkTopNotchProcess()
        }
    }
    
    private func checkTopNotchProcess() {
        let running = NSWorkspace.shared.runningApplications
        isTopNotchRunning = running.contains { app in
            app.bundleIdentifier == "pl.maketheweb.TopNotch" || (app.localizedName?.contains("TopNotch") ?? false)
        }
    }
    
    private func quitOriginalTopNotch() {
        let running = NSWorkspace.shared.runningApplications
        for app in running {
            if app.bundleIdentifier == "pl.maketheweb.TopNotch" || (app.localizedName?.contains("TopNotch") ?? false) {
                app.terminate()
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            checkTopNotchProcess()
            if !isTopNotchRunning {
                terminationStatus = loc.tr("TopNotch closed successfully!", "TopNotch chiuso con successo!")
            }
        }
    }
}
