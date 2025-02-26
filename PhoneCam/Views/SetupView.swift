import SwiftUI

struct SetupView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var storageManager: StorageManager
    @Binding var setupCompleted: Bool
    
    @State private var storageMB: Double = 1024  // Default 1GB
    @State private var showLowStorageAlert = false
    @State private var actualAvailableStorage: Double = 0
    
    // Device's available storage
    @State private var availableStorage: Int64 = 0
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Camera Settings")) {
                    Picker("Resolution", selection: $settings.selectedResolution) {
                        ForEach(settings.availableResolutions) { resolution in
                            Text(resolution.rawValue).tag(resolution)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    Toggle("Record Audio", isOn: $settings.audioEnabled)
                }
                
                Section(header: Text("Storage Allocation"), footer: storageFooter) {
                    VStack(alignment: .leading) {
                        Text("Max Storage: \(settings.formatStorageSize(Int(storageMB)))")
                            .font(.headline)
                        
                        // Only show the slider if we have enough storage
                        if maxAllowedStorage > 256 {
                            Slider(value: $storageMB, in: 256...maxAllowedStorage, step: 256) {
                                Text("Storage")
                            }
                        } else {
                            Text("Insufficient storage available")
                                .foregroundColor(.red)
                        }
                        
                        // Display available storage
                        Text("Available: \(String(format: "%.1f", actualAvailableStorage)) GB")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .padding(.top, 4)
                    }
                }
                
                Section {
                    Button(action: saveSettings) {
                        Text("Start Camera")
                            .frame(maxWidth: .infinity)
                            .fontWeight(.bold)
                    }
                    .buttonStyle(BorderlessButtonStyle())
                }
            }
            .navigationTitle("Setup Safety Camera")
            .onAppear {
                // Load settings
                storageMB = Double(settings.maxStorageMB)
                
                // Get available storage
                availableStorage = storageManager.getAvailableDeviceStorage()
                
                // Calculate actual available storage in GB for display
                actualAvailableStorage = Double(availableStorage) / (1024 * 1024 * 1024)
                
                // Check if we have enough storage
                if maxAllowedStorage <= 256 {
                    showLowStorageAlert = true
                }
            }
            .alert(isPresented: $showLowStorageAlert) {
                Alert(
                    title: Text("Low Storage"),
                    message: Text("Your device has insufficient storage available. Please free up space before using this app."),
                    dismissButton: .default(Text("OK"))
                )
            }
        }
    }
    
    private var storageFooter: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("This setting controls how much space the app can use to store video clips.")
            
            if availableStorage > 0 {
                Text("Available on device: \(ByteCountFormatter.string(fromByteCount: availableStorage, countStyle: .file))")
                    .fontWeight(.medium)
            }
            
            Text("When this limit is reached, the oldest clips will be automatically deleted.")
                .font(.callout)
                .foregroundColor(.secondary)
        }
    }
    
    // Maximum storage allocation based on device available storage
    private var maxAllowedStorage: Double {
        let availableGB = Double(availableStorage) / (1024 * 1024 * 1024)
        // Limit to 90% of available or 32GB, whichever is smaller
        let calculatedMax = min(Double(availableGB * 0.9 * 1024), 32 * 1024)
        // Ensure it's never less than 256 (the slider's minimum value)
        return max(calculatedMax, 256)
    }
    
    private func saveSettings() {
        // Save the settings
        settings.maxStorageMB = Int(storageMB)
        
        // Set storage manager's max storage
        storageManager.setMaxStorage(megabytes: Int(storageMB))
        
        // Complete setup
        settings.isFirstLaunch = false
        setupCompleted = true
    }
} 