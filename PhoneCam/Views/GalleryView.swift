import SwiftUI
import AVKit
import Photos

struct GalleryView: View {
    @ObservedObject var storageManager: StorageManager
    @State private var selectedClip: VideoClip?
    @State private var showingPlayer = false
    @State private var showingSaveConfirmation = false
    @State private var saveResult: (success: Bool, clip: VideoClip)?
    
    var body: some View {
        Group {
            if storageManager.clips.isEmpty {
                emptyGalleryView
            } else {
                clipsList
            }
        }
        .sheet(isPresented: $showingPlayer) {
            if let clip = selectedClip {
                VideoPlayerView(url: clip.url)
            }
        }
        .alert(isPresented: $showingSaveConfirmation) {
            if let result = saveResult {
                return Alert(
                    title: Text(result.success ? "Saved Successfully" : "Save Failed"),
                    message: Text(result.success ? 
                                 "The clip has been saved to your Photos library." : 
                                 "Failed to save the clip to your Photos library."),
                    dismissButton: .default(Text("OK"))
                )
            } else {
                return Alert(title: Text("Error"), message: Text("Unknown error"), dismissButton: .default(Text("OK")))
            }
        }
    }
    
    // View when no clips are available
    private var emptyGalleryView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 70))
                .foregroundColor(.gray)
            
            Text("No Recordings Yet")
                .font(.title2)
                .fontWeight(.medium)
            
            Text("Recordings will appear here once they've been captured.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
        }
    }
    
    // List of clips
    private var clipsList: some View {
        List {
            ForEach(storageManager.clips) { clip in
                clipRow(clip: clip)
                    .contextMenu {
                        Button(action: {
                            playClip(clip)
                        }) {
                            Label("Play", systemImage: "play.fill")
                        }
                        
                        Button(action: {
                            saveClipToPhotos(clip)
                        }) {
                            Label("Save to Photos", systemImage: "square.and.arrow.down")
                        }
                        
                        Button(action: {
                            storageManager.deleteClip(clip)
                        }) {
                            Label("Delete", systemImage: "trash")
                                .foregroundColor(.red)
                        }
                    }
            }
            .onDelete { indexSet in
                for index in indexSet {
                    let clip = storageManager.clips[index]
                    storageManager.deleteClip(clip)
                }
            }
        }
    }
    
    // Row for each clip
    private func clipRow(clip: VideoClip) -> some View {
        HStack {
            // Thumbnail (placeholder)
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.gray.opacity(0.3))
                
                Image(systemName: "video.fill")
                    .foregroundColor(.gray)
            }
            .frame(width: 80, height: 50)
            
            // Clip info
            VStack(alignment: .leading, spacing: 2) {
                Text(clip.filename)
                    .fontWeight(.medium)
                    .lineLimit(1)
                
                HStack(spacing: 10) {
                    Label(clip.formattedDuration, systemImage: "clock")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Label(clip.formattedFileSize, systemImage: "folder")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text(clip.formattedCreationDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Play button
            Button(action: {
                playClip(clip)
            }) {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.blue)
            }
            .buttonStyle(BorderlessButtonStyle())
        }
        .padding(.vertical, 6)
    }
    
    // Play a clip
    private func playClip(_ clip: VideoClip) {
        selectedClip = clip
        showingPlayer = true
    }
    
    // Save clip to Photos library
    private func saveClipToPhotos(_ clip: VideoClip) {
        requestPhotoLibraryAccess { authorized in
            if authorized {
                PHPhotoLibrary.shared().performChanges({
                    PHAssetCreationRequest.forAsset().addResource(with: .video, fileURL: clip.url, options: nil)
                }) { success, error in
                    DispatchQueue.main.async {
                        saveResult = (success: success, clip: clip)
                        showingSaveConfirmation = true
                    }
                }
            } else {
                DispatchQueue.main.async {
                    saveResult = (success: false, clip: clip)
                    showingSaveConfirmation = true
                }
            }
        }
    }
    
    // Request access to photo library
    private func requestPhotoLibraryAccess(completion: @escaping (Bool) -> Void) {
        PHPhotoLibrary.requestAuthorization { status in
            completion(status == .authorized)
        }
    }
}

// Video Player View using AVKit
struct VideoPlayerView: View {
    let url: URL
    
    var body: some View {
        VideoPlayer(player: AVPlayer(url: url))
            .edgesIgnoringSafeArea(.all)
    }
} 