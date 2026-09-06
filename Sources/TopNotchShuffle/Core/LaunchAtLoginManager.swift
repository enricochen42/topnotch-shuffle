import Foundation
import ServiceManagement
import Combine

final class LaunchAtLoginManager: ObservableObject {
    static let shared = LaunchAtLoginManager()
    
    @Published var isEnabled: Bool = false
    
    private init() {
        checkStatus()
    }
    
    func checkStatus() {
        if #available(macOS 13.0, *) {
            isEnabled = (SMAppService.mainApp.status == .enabled)
        }
    }
    
    func toggleLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            do {
                if isEnabled {
                    try SMAppService.mainApp.unregister()
                    isEnabled = false
                } else {
                    try SMAppService.mainApp.register()
                    isEnabled = true
                }
            } catch {
                print("LaunchAtLogin error: \(error)")
                checkStatus()
            }
        }
    }
}
