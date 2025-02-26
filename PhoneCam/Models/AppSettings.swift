import Foundation
import SwiftUI
import Combine

class AppSettings: ObservableObject {
    // Published properties for settings
    @Published var selectedResolution: VideoResolution = .medium {
        didSet {
            UserDefaults.standard.set(selectedResolution.rawValue, forKey: "selectedResolution")
        }
    }
    
    @Published var audioEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(audioEnabled, forKey: "audioEnabled")
        }
    }
    
    @Published var maxStorageMB: Int = 1024 {  // Default 1GB
        didSet {
            UserDefaults.standard.set(maxStorageMB, forKey: "maxStorageMB")
        }
    }
    
    @Published var isFirstLaunch: Bool = true {
        didSet {
            UserDefaults.standard.set(!isFirstLaunch, forKey: "hasLaunchedBefore")
        }
    }
    
    init() {
        // Load settings from UserDefaults
        loadSettings()
    }
    
    private func loadSettings() {
        // Check if app has been launched before
        isFirstLaunch = !UserDefaults.standard.bool(forKey: "hasLaunchedBefore")
        
        // Load resolution
        if let resolutionString = UserDefaults.standard.string(forKey: "selectedResolution"),
           let resolution = VideoResolution(rawValue: resolutionString) {
            selectedResolution = resolution
        }
        
        // Load audio setting
        if UserDefaults.standard.object(forKey: "audioEnabled") != nil {
            audioEnabled = UserDefaults.standard.bool(forKey: "audioEnabled")
        }
        
        // Load storage setting
        if UserDefaults.standard.object(forKey: "maxStorageMB") != nil {
            maxStorageMB = UserDefaults.standard.integer(forKey: "maxStorageMB")
        }
    }
    
    // Helper functions for checking device capabilities
    func supportsResolution(_ resolution: VideoResolution) -> Bool {
        if resolution == .high {
            // Check if device supports 4K recording
            return UIDevice.current.userInterfaceIdiom == .phone &&
                  (UIDevice.current.model.hasPrefix("iPhone") && !UIDevice.current.model.hasPrefix("iPhone 6"))
        }
        return true
    }
    
    // Get available resolutions for this device
    var availableResolutions: [VideoResolution] {
        VideoResolution.allCases.filter { supportsResolution($0) }
    }
    
    // Format storage size for display
    func formatStorageSize(_ sizeMB: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(sizeMB) * 1024 * 1024)
    }
} 