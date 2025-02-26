import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var storageManager: StorageManager
    @ObservedObject var cameraManager: CameraManager
    
    @Environment(\.presentationMode) var presentationMode
    
    @State private var sliderValue: Double = 1024
    @State private var availableStorage: Int64 = 0
    @State private var showLowStorageAlert: Bool = false
    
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
                    .onChange(of: settings.selectedResolution) { oldValue, newValue in
                        cameraManager.changeResolution(to: newValue)
                    }
                    
                    Toggle("Record Audio", isOn: $settings.audioEnabled)
                        .onChange(of: settings.audioEnabled) { oldValue, newValue in
                            cameraManager.toggleAudio(enabled: newValue)
                        }
                }
                
                Section(header: Text("Storage Settings"), footer: storageFooter) {
                    VStack(alignment: .leading) {
                        Text("Max Storage: \(settings.formatStorageSize(Int(sliderValue)))")
                            .font(.headline)
                        
                        if hasEnoughStorage {
                            Slider(value: $sliderValue, in: 256...maxAllowedStorage, step: 256)
                                .onChange(of: sliderValue) { oldValue, newValue in
                                    // Update the setting when slider changes
                                    settings.maxStorageMB = Int(newValue)
                                    storageManager.setMaxStorage(megabytes: Int(newValue))
                                }
                        } else {
                            Text("Insufficient storage available")
                                .foregroundColor(.red)
                                .padding(.vertical, 4)
                        }
                    }
                    
                    // Current storage usage
                    HStack {
                        Text("Current Usage:")
                        Spacer()
                        Text(storageManager.storageUsageString)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section(header: Text("Clips")) {
                    // Clips count
                    HStack {
                        Text("Total Clips:")
                        Spacer()
                        Text("\(storageManager.clips.count)")
                            .foregroundColor(.secondary)
                    }
                    
                    // View all clips
                    NavigationLink(destination: 
                        GalleryView(storageManager: storageManager)
                            .navigationBarTitle("Recordings", displayMode: .inline)
                    ) {
                        Text("View All Clips")
                    }
                }
                
                Section(header: Text("Info")) {
                    HStack {
                        Text("App Version")
                        Spacer()
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .onAppear {
                sliderValue = Double(settings.maxStorageMB)
                availableStorage = storageManager.getAvailableDeviceStorage()
                
                // Check if there's not enough storage and show alert
                if !hasEnoughStorage {
                    showLowStorageAlert = true
                }
            }
            .alert(isPresented: $showLowStorageAlert) {
                Alert(
                    title: Text("Low Storage"),
                    message: Text("Your device has insufficient storage available. Please free up space for optimal performance."),
                    dismissButton: .default(Text("OK"))
                )
            }
            .navigationTitle("Settings")
            .navigationBarItems(trailing: Button("Done") {
                presentationMode.wrappedValue.dismiss()
            })
        }
    }
    
    private var storageFooter: some View {
        VStack(alignment: .leading, spacing: 5) {
            if availableStorage > 0 {
                Text("Available on device: \(ByteCountFormatter.string(fromByteCount: availableStorage, countStyle: .file))")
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
    
    // Check if there's enough storage for the slider
    private var hasEnoughStorage: Bool {
        return availableStorage > 256 * 1024 * 1024
    }
} 