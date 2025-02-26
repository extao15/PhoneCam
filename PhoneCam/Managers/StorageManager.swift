import Foundation
import AVFoundation

struct VideoClip: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let filename: String
    let creationDate: Date
    let fileSize: Int64
    var duration: TimeInterval = 0.0
    
    // Computed property for formatted duration
    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    // Computed property for formatted file size
    var formattedFileSize: String {
        let bcf = ByteCountFormatter()
        bcf.allowedUnits = [.useMB, .useGB]
        bcf.countStyle = .file
        return bcf.string(fromByteCount: fileSize)
    }
    
    // Computed property for formatted creation date
    var formattedCreationDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: creationDate)
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: VideoClip, rhs: VideoClip) -> Bool {
        lhs.id == rhs.id
    }
}

class StorageManager: ObservableObject {
    // Maximum storage allocation in bytes
    @Published var maxStorageBytes: Int64 = 1024 * 1024 * 1024 // Default 1GB
    
    // Current used storage in bytes
    @Published private(set) var usedStorageBytes: Int64 = 0
    
    // List of all clips
    @Published private(set) var clips: [VideoClip] = []
    
    // File manager
    private let fileManager = FileManager.default
    
    // Get clips directory URL
    private var clipsDirectory: URL {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL
    }
    
    init() {
        // Load existing clips
        loadClips()
        
        // Calculate initial storage usage
        calculateStorageUsage()
    }
    
    // Set maximum storage allocation
    func setMaxStorage(megabytes: Int) {
        maxStorageBytes = Int64(megabytes) * 1024 * 1024
        // Check if we need to free up space after changing max storage
        deleteOldestClipsIfNeeded()
    }
    
    // Add a new clip and manage storage
    func addClip(at url: URL) {
        // Create clip metadata
        guard let attributes = try? fileManager.attributesOfItem(atPath: url.path),
              let fileSize = attributes[.size] as? Int64,
              let creationDate = attributes[.creationDate] as? Date else { return }
        
        let filename = url.lastPathComponent
        
        // Get video duration
        let duration = getVideoDuration(from: url)
        
        // Create clip
        let clip = VideoClip(
            url: url,
            filename: filename,
            creationDate: creationDate,
            fileSize: fileSize,
            duration: duration
        )
        
        // Add to collection
        clips.append(clip)
        
        // Sort by creation date
        clips.sort { $0.creationDate > $1.creationDate }
        
        // Update used storage
        usedStorageBytes += fileSize
        
        // Free up space if needed
        deleteOldestClipsIfNeeded()
    }
    
    // Delete a specific clip
    func deleteClip(_ clip: VideoClip) {
        do {
            try fileManager.removeItem(at: clip.url)
            if let index = clips.firstIndex(of: clip) {
                usedStorageBytes -= clip.fileSize
                clips.remove(at: index)
            }
        } catch {
            print("Error deleting clip: \(error)")
        }
    }
    
    // Save clip to Photos Album
    func saveClipToPhotoAlbum(_ clip: VideoClip, completion: @escaping (Bool, Error?) -> Void) {
        // This is a placeholder to be implemented with Photos framework
        #warning("Implement photo library saving")
        
        // For now, just create a copy in the Photo Library
        let tempURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(clip.filename)
        do {
            if fileManager.fileExists(atPath: tempURL.path) {
                try fileManager.removeItem(at: tempURL)
            }
            try fileManager.copyItem(at: clip.url, to: tempURL)
            
            // Here you would use PHPhotoLibrary to save the video
            // This code is just a placeholder
            completion(true, nil)
        } catch {
            completion(false, error)
        }
    }
    
    // Delete oldest clips if storage limit is exceeded
    private func deleteOldestClipsIfNeeded() {
        // Sort clips by creation date (oldest first)
        let sortedClips = clips.sorted { $0.creationDate < $1.creationDate }
        
        var currentUsage = usedStorageBytes
        
        for clip in sortedClips {
            if currentUsage <= maxStorageBytes {
                break
            }
            
            do {
                try fileManager.removeItem(at: clip.url)
                if let index = clips.firstIndex(of: clip) {
                    currentUsage -= clip.fileSize
                    clips.remove(at: index)
                }
            } catch {
                print("Error deleting clip: \(error)")
            }
        }
        
        usedStorageBytes = currentUsage
    }
    
    // Load existing clips from file system
    private func loadClips() {
        do {
            let fileURLs = try fileManager.contentsOfDirectory(
                at: clipsDirectory,
                includingPropertiesForKeys: [.creationDateKey, .fileSizeKey],
                options: .skipsHiddenFiles
            )
            
            // Filter for video files
            let videoURLs = fileURLs.filter { $0.pathExtension.lowercased() == "mp4" }
            
            // Create clips
            for url in videoURLs {
                guard let attributes = try? fileManager.attributesOfItem(atPath: url.path),
                      let fileSize = attributes[.size] as? Int64,
                      let creationDate = attributes[.creationDate] as? Date else { continue }
                
                let filename = url.lastPathComponent
                let duration = getVideoDuration(from: url)
                
                let clip = VideoClip(
                    url: url,
                    filename: filename,
                    creationDate: creationDate,
                    fileSize: fileSize,
                    duration: duration
                )
                
                clips.append(clip)
            }
            
            // Sort by creation date (newest first)
            clips.sort { $0.creationDate > $1.creationDate }
            
        } catch {
            print("Error loading clips: \(error)")
        }
    }
    
    // Calculate current storage usage
    private func calculateStorageUsage() {
        usedStorageBytes = clips.reduce(0) { $0 + $1.fileSize }
    }
    
    // Get available device storage
    func getAvailableDeviceStorage() -> Int64 {
        do {
            let attributes = try fileManager.attributesOfFileSystem(forPath: NSHomeDirectory())
            if let freeSize = attributes[.systemFreeSize] as? Int64 {
                return freeSize
            }
        } catch {
            print("Error getting available storage: \(error)")
        }
        return 0
    }
    
    // Get formatted string of used/total storage
    var storageUsageString: String {
        let usedFormatted = ByteCountFormatter.string(fromByteCount: usedStorageBytes, countStyle: .file)
        let totalFormatted = ByteCountFormatter.string(fromByteCount: maxStorageBytes, countStyle: .file)
        return "\(usedFormatted) / \(totalFormatted)"
    }
    
    // Calculate percentage of storage used
    var storageUsagePercentage: Double {
        if maxStorageBytes == 0 { return 0 }
        return Double(usedStorageBytes) / Double(maxStorageBytes)
    }
    
    // Helper function to get video duration
    private func getVideoDuration(from url: URL) -> TimeInterval {
        let asset = AVURLAsset(url: url)
        return CMTimeGetSeconds(asset.duration)
    }
}

// MARK: - Helper Extensions
extension ByteCountFormatter {
    static func string(fromByteCount byteCount: Int64, countStyle: ByteCountFormatter.CountStyle) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useAll]
        formatter.countStyle = countStyle
        return formatter.string(fromByteCount: byteCount)
    }
} 