import AVFoundation
import UIKit
import Combine

// Video resolution options
enum VideoResolution: String, CaseIterable, Identifiable {
    case low = "720p"
    case medium = "1080p"
    case high = "4K"
    
    var id: String { rawValue }
    
    var preset: AVCaptureSession.Preset {
        switch self {
        case .low: return .hd1280x720
        case .medium: return .hd1920x1080
        case .high: return .hd4K3840x2160
        }
    }
    
    var dimensions: CGSize {
        switch self {
        case .low: return CGSize(width: 1280, height: 720)
        case .medium: return CGSize(width: 1920, height: 1080)
        case .high: return CGSize(width: 3840, height: 2160)
        }
    }
}

// Configuration for camera setup
struct CameraConfiguration {
    var resolution: VideoResolution = .medium
    var enableAudio: Bool = true
    var zoomLevel: CGFloat = 1.0
}

class CameraManager: NSObject, ObservableObject {
    // Published properties for UI binding
    @Published var cameraError: Error?
    @Published var isRecording = false
    @Published var currentZoomLevel: CGFloat = 1.0
    @Published var timeElapsed: TimeInterval = 0
    @Published var currentSegmentTime: TimeInterval = 0
    
    // AVFoundation components
    private var captureSession: AVCaptureSession?
    private var videoDeviceInput: AVCaptureDeviceInput?
    private var audioDeviceInput: AVCaptureDeviceInput?
    private var videoOutput: AVCaptureMovieFileOutput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    // Public getter for capture session
    var session: AVCaptureSession? {
        return captureSession
    }
    
    // Timer for tracking recording duration
    private var timer: Timer?
    
    // Configuration
    private var currentConfiguration = CameraConfiguration()
    
    // Callback for segment completion
    var onSegmentComplete: ((URL) -> Void)?
    
    // Setup the camera session with the given configuration
    func setupSession(with configuration: CameraConfiguration) {
        self.currentConfiguration = configuration
        
        let session = AVCaptureSession()
        
        // Configure resolution
        session.sessionPreset = configuration.resolution.preset
        
        // Setup video device
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            cameraError = NSError(domain: "Camera Error", code: -1, userInfo: [NSLocalizedDescriptionKey: "Could not find a suitable video device"])
            return
        }
        
        do {
            videoDeviceInput = try AVCaptureDeviceInput(device: videoDevice)
            if session.canAddInput(videoDeviceInput!) {
                session.addInput(videoDeviceInput!)
            } else {
                cameraError = NSError(domain: "Camera Error", code: -1, userInfo: [NSLocalizedDescriptionKey: "Could not add video device to session"])
                return
            }
            
            // Setup audio device if enabled
            if configuration.enableAudio {
                guard let audioDevice = AVCaptureDevice.default(for: .audio) else {
                    cameraError = NSError(domain: "Camera Error", code: -1, userInfo: [NSLocalizedDescriptionKey: "Could not find a suitable audio device"])
                    return
                }
                
                audioDeviceInput = try AVCaptureDeviceInput(device: audioDevice)
                if session.canAddInput(audioDeviceInput!) {
                    session.addInput(audioDeviceInput!)
                }
            }
            
            // Setup video output
            videoOutput = AVCaptureMovieFileOutput()
            if session.canAddOutput(videoOutput!) {
                session.addOutput(videoOutput!)
                
                // Set segment duration to 10 minutes (600 seconds)
                videoOutput?.maxRecordedDuration = CMTime(seconds: 600, preferredTimescale: 600)
            } else {
                cameraError = NSError(domain: "Camera Error", code: -1, userInfo: [NSLocalizedDescriptionKey: "Could not add video output to session"])
                return
            }
            
            // Set initial zoom level
            self.adjustZoom(level: configuration.zoomLevel)
            
            // Save session
            self.captureSession = session
            
        } catch {
            cameraError = error
            return
        }
    }
    
    // Start capture session
    func startSession() {
        guard let session = captureSession, !session.isRunning else { return }
        
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
    }
    
    // Stop capture session
    func stopSession() {
        guard let session = captureSession, session.isRunning else { return }
        
        DispatchQueue.global(qos: .userInitiated).async {
            session.stopRunning()
        }
    }
    
    // Create a preview layer for camera display
    func createPreviewLayer(for view: UIView) -> AVCaptureVideoPreviewLayer {
        let layer = AVCaptureVideoPreviewLayer(session: captureSession!)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        previewLayer = layer
        return layer
    }
    
    // Start recording video
    func startRecording() {
        guard let output = videoOutput, !output.isRecording else { return }
        
        guard let connection = output.connection(with: .video) else {
            cameraError = NSError(domain: "Camera Error", code: -1, userInfo: [NSLocalizedDescriptionKey: "Could not find video connection"])
            return
        }
        
        // Stabilization if available
        if connection.isVideoStabilizationSupported {
            connection.preferredVideoStabilizationMode = .auto
        }
        
        // Create unique filename based on timestamp
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = dateFormatter.string(from: Date())
        let filename = "clip_\(timestamp).mp4"
        
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = documentsURL.appendingPathComponent(filename)
        
        // Start recording to file
        output.startRecording(to: fileURL, recordingDelegate: self)
        isRecording = true
        
        // Start tracking time
        startTimer()
    }
    
    // Stop recording video
    func stopRecording() {
        guard let output = videoOutput, output.isRecording else { return }
        
        output.stopRecording()
        isRecording = false
        stopTimer()
    }
    
    // Adjust zoom level
    func adjustZoom(level: CGFloat) {
        guard let device = self.videoDeviceInput?.device else { return }
        
        let maxZoomFactor = device.activeFormat.videoMaxZoomFactor
        let clampedZoom = min(max(level, 1.0), maxZoomFactor)
        
        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = clampedZoom
            device.unlockForConfiguration()
            currentZoomLevel = clampedZoom
        } catch {
            cameraError = error
        }
    }
    
    // Restart recording after a segment completes
    private func restartRecordingIfNeeded() {
        if isRecording {
            // Small delay to ensure proper file handling
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.startRecording()
            }
        }
    }
    
    // Timer functions for tracking recording time
    private func startTimer() {
        timeElapsed = 0
        currentSegmentTime = 0
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.timeElapsed += 1
            self.currentSegmentTime += 1
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    // Reset the segment time counter
    private func resetSegmentTime() {
        currentSegmentTime = 0
    }
    
    // Toggle audio recording
    func toggleAudio(enabled: Bool) {
        guard let session = captureSession else { return }
        
        session.beginConfiguration()
        
        // Remove existing audio input if any
        if let existingAudioInput = audioDeviceInput {
            session.removeInput(existingAudioInput)
            audioDeviceInput = nil
        }
        
        // Add new audio input if enabled
        if enabled {
            do {
                guard let audioDevice = AVCaptureDevice.default(for: .audio) else { return }
                audioDeviceInput = try AVCaptureDeviceInput(device: audioDevice)
                if session.canAddInput(audioDeviceInput!) {
                    session.addInput(audioDeviceInput!)
                }
            } catch {
                cameraError = error
            }
        }
        
        session.commitConfiguration()
        currentConfiguration.enableAudio = enabled
    }
    
    // Change recording resolution
    func changeResolution(to resolution: VideoResolution) {
        guard let session = captureSession else { return }
        
        // Stop recording if in progress
        let wasRecording = isRecording
        if wasRecording {
            stopRecording()
        }
        
        session.beginConfiguration()
        session.sessionPreset = resolution.preset
        session.commitConfiguration()
        
        currentConfiguration.resolution = resolution
        
        // Resume recording if it was previously recording
        if wasRecording {
            startRecording()
        }
    }
}

// MARK: - AVCaptureFileOutputRecordingDelegate
extension CameraManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        isRecording = false
        resetSegmentTime()
        
        if let error = error {
            cameraError = error
            return
        }
        
        // Notify caller about the completed segment
        onSegmentComplete?(outputFileURL)
        
        // Automatically restart recording for continuous recording
        restartRecordingIfNeeded()
    }
    
    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        isRecording = true
    }
} 