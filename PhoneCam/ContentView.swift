//
//  ContentView.swift
//  PhoneCam
//
//  Created by Ezra Tao on 2/25/25.
//

import SwiftUI
import AVFoundation

struct ContentView: View {
    @StateObject private var settings = AppSettings()
    @StateObject private var storageManager = StorageManager()
    @StateObject private var cameraManager = CameraManager()
    
    @State private var setupCompleted = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea() // This ensures a black background that extends to the edges
            
            NavigationView {
                Group {
                    if settings.isFirstLaunch && !setupCompleted {
                        // First launch - show setup
                        SetupView(
                            settings: settings,
                            storageManager: storageManager,
                            setupCompleted: $setupCompleted
                        )
                    } else {
                        // Main camera view
                        CameraView(
                            cameraManager: cameraManager,
                            settings: settings,
                            storageManager: storageManager
                        )
                        .navigationBarHidden(true)
                        .ignoresSafeArea(.all) // Make sure camera view extends to edges
                    }
                }
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .accentColor(.white) // Set navigation accent color to match the dark theme
            .preferredColorScheme(.dark) // Force dark mode for better camera UI
        }
        .edgesIgnoringSafeArea(.all) // Make everything edge-to-edge
        .onAppear {
            // Make sure audio keeps playing when the screen locks
            setupAudioSession()
            
            // Set storage manager based on settings
            storageManager.setMaxStorage(megabytes: settings.maxStorageMB)
        }
    }
    
    // Setup audio session for background recording
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: [.defaultToSpeaker, .allowBluetooth])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Error setting up audio session: \(error)")
        }
    }
}

#Preview {
    ContentView()
}
