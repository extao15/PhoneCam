import SwiftUI
import AVFoundation

struct CameraView: View {
    @ObservedObject var cameraManager: CameraManager
    @ObservedObject var settings: AppSettings
    @ObservedObject var storageManager: StorageManager
    
    @State private var showingSettings = false
    @State private var zoomLevel: CGFloat = 1.0
    
    // For camera preview layer
    private let previewView = CameraPreviewView()
    
    var body: some View {
        ZStack {
            // Camera preview
            CameraPreviewRepresentable(previewView: previewView)
                .gesture(MagnificationGesture()
                    .onChanged { value in
                        let newZoom = max(1.0, zoomLevel * value.magnitude / 6.0)
                        cameraManager.adjustZoom(level: newZoom)
                    }
                    .onEnded { _ in
                        zoomLevel = cameraManager.currentZoomLevel
                    }
                )
                .ignoresSafeArea(.all)
                .background(Color.black)
            
            // Overlay controls
            VStack {
                // Top info bar
                topBar
                
                Spacer()
                
                // Bottom controls
                ZStack {
                    // Zoom slider
                    VStack {
                        Spacer()
                        zoomControl
                        Spacer().frame(height: 80)
                    }
                    
                    // Record button and storage info
                    VStack(spacing: 20) {
                        // Camera controls
                        HStack(spacing: 30) {
                            // Settings button
                            Button(action: {
                                showingSettings = true
                            }) {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Circle().fill(Color.black.opacity(0.5)))
                            }
                            
                            // Record button
                            Button(action: toggleRecording) {
                                ZStack {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 70, height: 70)
                                    
                                    if cameraManager.isRecording {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.red)
                                            .frame(width: 30, height: 30)
                                    } else {
                                        Circle()
                                            .fill(Color.red)
                                            .frame(width: 60, height: 60)
                                    }
                                }
                            }
                            
                            // Gallery button
                            NavigationLink(destination: 
                                GalleryView(storageManager: storageManager)
                                    .navigationBarTitle("Recordings", displayMode: .inline)
                            ) {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.system(size: 24))
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Circle().fill(Color.black.opacity(0.5)))
                            }
                        }
                        
                        // Storage info
                        storageInfo
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .background(Color.black.edgesIgnoringSafeArea(.all))
        .statusBar(hidden: true)
        .onAppear {
            setupCamera()
        }
        .onDisappear {
            if cameraManager.isRecording {
                cameraManager.stopRecording()
            }
            cameraManager.stopSession()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(settings: settings, storageManager: storageManager, cameraManager: cameraManager)
        }
    }
    
    // Top info bar showing time and recording status
    private var topBar: some View {
        HStack {
            // Recording indicator and time
            if cameraManager.isRecording {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                    
                    Text("\(formatTime(cameraManager.timeElapsed)) (\(formatTime(cameraManager.currentSegmentTime)))")
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundColor(.white)
                }
                .padding(8)
                .background(Color.black.opacity(0.6))
                .cornerRadius(16)
            }
            
            Spacer()
            
            // Resolution indicator
            Text(settings.selectedResolution.rawValue)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundColor(.white)
                .padding(8)
                .background(Color.black.opacity(0.6))
                .cornerRadius(16)
        }
        .padding()
    }
    
    // Zoom control slider
    private var zoomControl: some View {
        HStack {
            Image(systemName: "minus.magnifyingglass")
                .foregroundColor(.white)
            
            Slider(
                value: Binding(
                    get: { Double(cameraManager.currentZoomLevel) },
                    set: { cameraManager.adjustZoom(level: CGFloat($0)) }
                ),
                in: 1.0...10.0,
                step: 0.1
            )
            .accentColor(.white)
            
            Image(systemName: "plus.magnifyingglass")
                .foregroundColor(.white)
        }
        .padding()
        .background(Color.black.opacity(0.3))
        .cornerRadius(16)
        .padding(.horizontal)
    }
    
    // Storage usage info
    private var storageInfo: some View {
        VStack(spacing: 4) {
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.white.opacity(0.3))
                        .frame(height: 6)
                        .cornerRadius(3)
                    
                    Rectangle()
                        .fill(storageColor)
                        .frame(width: CGFloat(storageManager.storageUsagePercentage) * geometry.size.width, height: 6)
                        .cornerRadius(3)
                }
            }
            .frame(height: 6)
            
            // Text info
            Text(storageManager.storageUsageString)
                .font(.caption)
                .foregroundColor(.white)
        }
        .padding(.horizontal, 40)
        .padding(.bottom, 10)
    }
    
    // Color for storage indicator based on usage
    private var storageColor: Color {
        let percentage = storageManager.storageUsagePercentage
        if percentage < 0.7 {
            return .green
        } else if percentage < 0.9 {
            return .yellow
        } else {
            return .red
        }
    }
    
    // Format time for display (MM:SS)
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let minutes = Int(timeInterval) / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    // Setup camera with current settings
    private func setupCamera() {
        let config = CameraConfiguration(
            resolution: settings.selectedResolution,
            enableAudio: settings.audioEnabled,
            zoomLevel: zoomLevel
        )
        
        cameraManager.setupSession(with: config)
        cameraManager.startSession()
        
        // Setup preview layer
        previewView.session = cameraManager.session
        
        // Set callback for when a segment is completed
        cameraManager.onSegmentComplete = { url in
            storageManager.addClip(at: url)
        }
        
        // Start recording automatically if this is the camera view
        if !cameraManager.isRecording {
            cameraManager.startRecording()
        }
    }
    
    // Toggle recording state
    private func toggleRecording() {
        if cameraManager.isRecording {
            cameraManager.stopRecording()
        } else {
            cameraManager.startRecording()
        }
    }
}

// UIKit wrapper for camera preview
struct CameraPreviewRepresentable: UIViewRepresentable {
    let previewView: CameraPreviewView
    
    func makeUIView(context: Context) -> CameraPreviewView {
        return previewView
    }
    
    func updateUIView(_ uiView: CameraPreviewView, context: Context) {
        // No updates needed as the session is injected externally
    }
}

// Camera preview view based on UIKit
class CameraPreviewView: UIView {
    var session: AVCaptureSession? {
        didSet {
            previewLayer.session = session
        }
    }
    
    override class var layerClass: AnyClass {
        return AVCaptureVideoPreviewLayer.self
    }
    
    var previewLayer: AVCaptureVideoPreviewLayer {
        return layer as! AVCaptureVideoPreviewLayer
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayer()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayer()
    }
    
    private func setupLayer() {
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.connection?.videoOrientation = .portrait
        
        // Ensure preview layer fills the entire screen
        backgroundColor = .black
        
        // Add notification observer for device orientation changes
        NotificationCenter.default.addObserver(self, 
                                              selector: #selector(updateOrientation), 
                                              name: UIDevice.orientationDidChangeNotification, 
                                              object: nil)
    }
    
    // Update video orientation when device rotates
    @objc private func updateOrientation() {
        guard let connection = previewLayer.connection else { return }
        
        let orientation = UIDevice.current.orientation
        let videoOrientation: AVCaptureVideoOrientation
        
        switch orientation {
        case .portrait:
            videoOrientation = .portrait
        case .landscapeLeft:
            videoOrientation = .landscapeRight // Note: This is intentionally reversed
        case .landscapeRight:
            videoOrientation = .landscapeLeft // Note: This is intentionally reversed
        case .portraitUpsideDown:
            videoOrientation = .portraitUpsideDown
        default:
            videoOrientation = .portrait
        }
        
        if connection.isVideoOrientationSupported {
            connection.videoOrientation = videoOrientation
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        // Make sure layer fills the view when resized
        previewLayer.frame = bounds
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
} 