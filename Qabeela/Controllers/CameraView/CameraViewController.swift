//
//  CameraViewController.swift
//  Garaj
//
//  Created by Xtra on 05/02/2024.
//

import UIKit
import SwiftyCam
import Photos
import AVFoundation
import ImageIO

protocol SwiftyRecordButtonDelegate: AnyObject {
    func setRecordingState(state: SwiftyRecordButton.RecordingState)
}

enum CaptureMode {
    case Video
    case Mood
}

class CameraViewController: SwiftyCamViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    @IBOutlet weak var captureButton: SwiftyRecordButton!
    @IBOutlet weak var flipCameraButton: UIButton!
    @IBOutlet weak var flashButton: UIButton!
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var mediaCountLbl: UILabel!
    @IBOutlet weak var videoRecordingCountLbl: UILabel!
//    @IBOutlet weak var segmentedControl: UISegmentedControl!
    @IBOutlet weak var flashIconImg: UIImageView!
    
    @IBOutlet weak var videoModeImg: UIImageView!
    @IBOutlet weak var moodModeImg: UIImageView!
    @IBOutlet weak var videoModeLbl: UILabel!
    @IBOutlet weak var moodModeLbl: UILabel!
    @IBOutlet weak var videoModesContView: UIView!
    @IBOutlet weak var cancelButtonCont: UIView!
    
    var capturedMediaURL: URL?
    var timer: Timer?
    var recordingStartTime: Date?
    var captureMode: CaptureMode = .Mood // Default to Mood mode
    private var isRecording = false // Track recording state for single tap
    
    // Add max duration for reels (60 seconds)
    let maxReelDuration: TimeInterval = 60.0
    
    // Track active operations for cleanup
    private var activeImageGenerators: [AVAssetImageGenerator] = []
    
    deinit {
        // Clean up timer
        timer?.invalidate()
        timer = nil
        
        // Cancel all active image generators
        for generator in activeImageGenerators {
            generator.cancelAllCGImageGeneration()
        }
        activeImageGenerators.removeAll()
        
        // Deactivate audio session
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            print("Error deactivating audio session: \(error.localizedDescription)")
        }
        
        print("CameraViewController deinitialized")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {return}
        
        // Set delegate for long press functionality (parent handles this)
        captureButton.delegate = self
        captureButton.stateDelegate = self
        cameraDelegate = self
        captureButton.buttonEnabled = true
        videoRecordingCountLbl.isHidden = true
        
        self.audioEnabled = true
        
        // Set default mode to Mood and update UI
        initializeMoodModeUI()
        
        // Set maximum video duration for Mood mode
            self.maximumVideoDuration = maxReelDuration
        
        // Setup single tap toggle functionality (intercepts tap before delegate)
        setupSingleTapToggle()
        
        self.checkMicrophonePermission()
    }
        
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Stop timer if view is disappearing
        stopTimer()
        
        self.tabBarController?.tabBar.isHidden = false
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        
        // Cancel any ongoing thumbnail work to release buffers quickly
        for generator in activeImageGenerators {
            generator.cancelAllCGImageGeneration()
        }
        activeImageGenerators.removeAll()
        
        // Clear cached media references and UI to free memory
        stopTimer()
        capturedMediaURL = nil
        thumbnailImg.image = nil
        
        // Drop cached responses to reduce memory footprint
        URLCache.shared.removeAllCachedResponses()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)

            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .CameraVC
                self.navigationController?.pushViewController(viewController, animated: true)
//                window?.rootViewController = initialViewController
//                window?.makeKeyAndVisible()
//                print("Window rootViewController set and window made key and visible")
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        self.tabBarController?.tabBar.isHidden = true
        
        if let lastURL = capturedMediaURL {
            loadThumbnail(for: lastURL, targetSize: CGSize(width: 100, height: 100))
        } else {
            self.thumbnailImg.image = .none
        }
        
        self.configureAudioSession()
        
        //        let mediaCount = self.capturedMediaURLs.count
        //        self.mediaCountLbl.text = "\(mediaCount)"
    }
    
    //Helping Functions
    func focusAnimationAt(_ point: CGPoint) {
        let focusView = UIImageView(image: #imageLiteral(resourceName: "focus"))
        focusView.center = point
        focusView.alpha = 0.0
        view.addSubview(focusView)
        
        UIView.animate(withDuration: 0.25, delay: 0.0, options: .curveEaseInOut, animations: {
            focusView.alpha = 1.0
            focusView.transform = CGAffineTransform(scaleX: 1.25, y: 1.25)
        }) { (success) in
            UIView.animate(withDuration: 0.15, delay: 0.5, options: .curveEaseInOut, animations: {
                focusView.alpha = 0.0
                focusView.transform = CGAffineTransform(translationX: 0.6, y: 0.6)
            }) { (success) in
                focusView.removeFromSuperview()
            }
        }
    }
    
    func hideButtons() {
        UIView.animate(withDuration: 0.25) {
            self.flashButton.alpha = 0.0
            self.flipCameraButton.alpha = 0.0
            self.videoModesContView.isHidden = true
            self.cancelButtonCont.isHidden = true
        }
    }
    
    func showButtons() {
        UIView.animate(withDuration: 0.25) {
            self.flashButton.alpha = 1.0
            self.flipCameraButton.alpha = 1.0
            self.videoModesContView.isHidden = false
            self.cancelButtonCont.isHidden = false
        }
    }
    
    func toggleFlashAnimation() {
        if flashMode == .auto {
            flashMode = .on
            flashIconImg.image = UIImage(named: "flash")
        }else if flashMode == .on{
            flashMode = .off
            flashIconImg.image = UIImage(named: "flashOutline")
        }else if flashMode == .off{
            flashMode = .auto
            flashIconImg.image = UIImage(named: "flashauto")
        }
    }
    
    // Start the timer when recording begins
    func startTimer() {
        recordingStartTime = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            self?.updateTimerLabel()
        }
    }
    
    // Update UI with the timer value
    func updateTimerLabel() {
        guard let startTime = recordingStartTime else { return }
        let elapsedTime = Date().timeIntervalSince(startTime)
        let timeString = formattedTimeString(for: elapsedTime)
        // Update your timer label with timeString
        videoRecordingCountLbl.text = timeString
        
        // Auto-stop recording for Mood mode when reaching 60 seconds
        if captureMode == .Mood && elapsedTime >= maxReelDuration {
            // Stop the video recording
            stopVideoRecording()
            // The delegate method will handle the UI updates
        }
    }
    
    // Stop the timer when recording ends
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    // Format the elapsed time as a string (e.g., "00:00:00")
    // Format the elapsed time as a string (e.g., "00:00" or "00:00:00")
    func formattedTimeString(for elapsedTime: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        var allowedUnits: NSCalendar.Unit = [.minute, .second]
        
        if elapsedTime >= 3600 { // If elapsed time is at least 1 hour
            allowedUnits.insert(.hour)
        }
        
        formatter.allowedUnits = allowedUnits
        formatter.zeroFormattingBehavior = .pad
        return formatter.string(from: elapsedTime) ?? "00:00"
    }
    
    //MARK: - IBActions
    @IBAction func videoModeSelected(_ sender: UIButton) {
        captureMode = .Video
        videoModeImg.image = UIImage(named: "videoSelected")
        videoModeLbl.textColor = .white
        moodModeImg.image = UIImage(named: "moodsIconGrey")
        moodModeLbl.textColor = .lightGray
        
        // Remove max duration limit for video mode
        self.maximumVideoDuration = 0
    }
    
    @IBAction func moodModeSelected(_ sender: UIButton) {
        captureMode = .Mood
        videoModeImg.image = UIImage(named: "videoUnselected")
        videoModeLbl.textColor = .lightGray
        moodModeImg.image = UIImage(named: "MoodsIcon")
        moodModeLbl.textColor = .white
        
        // Set max duration limit for mood/reel mode
        self.maximumVideoDuration = maxReelDuration
    }
    
    // Helper method to initialize Mood mode UI
    private func initializeMoodModeUI() {
        captureMode = .Mood
        videoModeImg.image = UIImage(named: "videoUnselected")
        videoModeLbl.textColor = .lightGray
        moodModeImg.image = UIImage(named: "MoodsIcon")
        moodModeLbl.textColor = .white
    }
    
    @IBAction func cameraSwitchTapped(_ sender: Any) {
        switchCamera()
    }
    
    @IBAction func toggleFlashTapped(_ sender: Any) {
        toggleFlashAnimation()
    }
    
    @IBAction func cancelButton(_ sender: UIButton) {
        // Switch to Tab 0 and show the tab bar
        if let tabBarController = self.tabBarController {
            tabBarController.selectedIndex = 0
            tabBarController.tabBar.isHidden = false
        }
    }
    
    @IBAction func showCapturedMedia(_ sender: UIButton) {
        
        let imagePickerController = UIImagePickerController()
        imagePickerController.delegate = self
        imagePickerController.mediaTypes = ["public.movie"]
        imagePickerController.sourceType = .photoLibrary
        present(imagePickerController, animated: true, completion: nil)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let mediaURL = info[.mediaURL] as? URL {
            self.capturedMediaURL = mediaURL

            // Get the video duration
            let asset = AVAsset(url: mediaURL)
            let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
            print("Video Duration: \(duration) seconds")

            // Check duration for Mood/Reel mode
            if captureMode == .Mood && duration > maxReelDuration {
                // Show custom alert for video exceeding 1 minute in Mood mode
                picker.dismiss(animated: true) {
                    self.showReelDurationAlert(mediaURL: mediaURL, duration: duration)
                }
            } else {
                // Proceed normally
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                    vc.mediaURL = mediaURL
                    vc.videoSelectedSegment = captureMode == .Video ? 0 : 1
                    print("SelectedSegmented: \(captureMode == .Video ? "0" : "1")")
                    vc.videoDuration = duration
                    self.navigationController?.pushViewController(vc, animated: true)
                }
                picker.dismiss(animated: true, completion: nil)
            }
        } else {
            picker.dismiss(animated: true, completion: nil)
        }
    }
    
    func showReelDurationAlert(mediaURL: URL, duration: TimeInterval) {
        let durationText = duration < 120 ? String(format: "%.0f seconds", duration) : String(format: "%.1f minutes", duration/60)
        
        let alert = UIAlertController(
            title: "Video Too Long for Reel",
            message: "Reels must be less than 1 minute. This video is \(durationText) long.\n\nWould you like to:",
            preferredStyle: .alert
        )
        
        // Option to post as regular video
        alert.addAction(UIAlertAction(title: "Post as Video", style: .default) { _ in
            // Navigate to VideoEditorVC as a regular video
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                vc.mediaURL = mediaURL
                vc.videoSelectedSegment = 0 // Force to video mode
                vc.videoDuration = duration
                self.navigationController?.pushViewController(vc, animated: true)
            }
        })
        
        // Option to trim the video (if you have trimming functionality)
//        alert.addAction(UIAlertAction(title: "Trim to 1 Minute", style: .default) { _ in
//            // Navigate to VideoEditorVC with trimming enabled
//            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
//                vc.mediaURL = mediaURL
//                vc.videoSelectedSegment = 1 // Keep as reel
//                vc.videoDuration = duration
//                vc.shouldTrimToOneMinute = true // Add this property to VideoEditorVC
//                self.navigationController?.pushViewController(vc, animated: true)
//            }
//        })
        
        // Cancel option
        alert.addAction(UIAlertAction(title: "Choose Different Video", style: .cancel) { _ in
            // Re-open the image picker
            self.showCapturedMedia(UIButton())
        })
        
        present(alert, animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
    }
    
    func checkMicrophonePermission() {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            break
        case .denied:
            showMicrophonePermissionAlert()
        case .undetermined:
            requestMicrophonePermission()
        @unknown default:
            break
        }
    }

    private func showMicrophonePermissionAlert() {
        let alert = UIAlertController(
            title: "Microphone Access Required",
            message: "Please enable microphone access in Settings to record video with audio",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
        })
        present(alert, animated: true)
    }

    private func requestMicrophonePermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            if !granted {
                DispatchQueue.main.async {
                    self.showMicrophonePermissionAlert()
                }
            }
        }
    }
    
    func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .videoRecording)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session configuration error: \(error.localizedDescription)")
        }
    }
}

// MARK: - SwiftyCamViewControllerDelegate Extension
extension CameraViewController: SwiftyCamViewControllerDelegate {
    
    //MARK: - Camera delegate functions
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didTake photo: UIImage) {
        
        // Resize the photo to a thumbnail on background queue to avoid blocking UI
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
        
        // Resize the photo to a thumbnail
        let thumbnailSize = CGSize(width: 100, height: 100)
        UIGraphicsBeginImageContextWithOptions(thumbnailSize, false, UIScreen.main.scale)
        photo.draw(in: CGRect(origin: .zero, size: thumbnailSize))
        let thumbnailImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
            // Display the thumbnail of the captured photo on main queue
        DispatchQueue.main.async {
            self.thumbnailImg.image = thumbnailImage
            }
        }
        
        // Create a unique identifier for the temporary file
        let uuid = UUID().uuidString
        
        // Get the temporary directory
        let tempDirectoryURL = URL(fileURLWithPath: NSTemporaryDirectory())
        
        // Create a destination URL for the image file with a ".jpg" extension
        let imageURL = tempDirectoryURL.appendingPathComponent("\(uuid).jpg")
        
        // Convert the UIImage to Data
        guard let imageData = photo.jpegData(compressionQuality:   1.0) else {
            print("Could not convert UIImage to Data.")
            return
        }
        
        // Write the image data to the temporary file
//        do {
//            try imageData.write(to: imageURL)
//            self.capturedMediaURLs.append(imageURL)
//            let mediaCount = self.capturedMediaURLs.count
//            self.mediaCountLbl.text = "\(mediaCount)"
//        } catch {
//            print("Could not write image data to temporary directory: \(error)")
//        }
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didBeginRecordingVideo camera: SwiftyCamViewController.CameraSelection) {
        // Called when startVideoRecording() is called
        // Called if a SwiftyCamButton begins a long press gesture or single tap
        print("did begin recording")
        isRecording = true
        startTimer()
        videoRecordingCountLbl.isHidden = false
        captureButton.growButton()
        hideButtons()
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishRecordingVideo camera: SwiftyCamViewController.CameraSelection) {
        // Assuming you have the video URL from the recording process
        print(" did finish recording")
        isRecording = false
        stopTimer()
        videoRecordingCountLbl.isHidden = true
        videoRecordingCountLbl.text = "00:00"
        captureButton.shrinkButton()
        showButtons()
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishProcessVideoAt url: URL) {
        // First verify the video has audio track
        verifyVideoHasAudio(videoURL: url) { hasAudio in
            if !hasAudio {
                DispatchQueue.main.async {
                    print("The recorded video doesn't contain audio. Please check your microphone permissions.")
//                    self.showAlert(title: "Audio Missing",
//                                  message: "The recorded video doesn't contain audio. Please check your microphone permissions.")
                }
                return
            }
            
            // Proceed with video processing
            self.processVideoForEditing(url: url)
        }
    }

    private func verifyVideoHasAudio(videoURL: URL, completion: @escaping (Bool) -> Void) {
        let asset = AVAsset(url: videoURL)
        let audioTracks = asset.tracks(withMediaType: .audio)
        
        // Check if there are any audio tracks
        if !audioTracks.isEmpty {
            completion(true)
        } else {
            // Additional check for audio format
            asset.loadValuesAsynchronously(forKeys: ["tracks"]) { [weak self] in
                guard self != nil else {
                    completion(false)
                    return
                }
                var error: NSError? = nil
                let status = asset.statusOfValue(forKey: "tracks", error: &error)
                
                DispatchQueue.main.async {
                    switch status {
                    case .loaded:
                        let hasAudio = !asset.tracks(withMediaType: .audio).isEmpty
                        completion(hasAudio)
                    default:
                        completion(false)
                    }
                }
            }
        }
    }

    private func processVideoForEditing(url: URL) {
        // Store the captured media URL
        self.capturedMediaURL = url
        
        // Create an AVAsset instance from the video URL
        let asset = AVAsset(url: url)
        let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
        
        // Generate thumbnail
        generateThumbnail(for: asset) { thumbnail in
            DispatchQueue.main.async {
                self.thumbnailImg.image = thumbnail
            }
        }
        
        // Push to editor
        DispatchQueue.main.async {
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                vc.mediaURL = url
                vc.videoSelectedSegment = self.captureMode == .Video ? 0 : 1
                vc.videoDuration = duration
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }

    private func generateThumbnail(for asset: AVAsset, completion: @escaping (UIImage?) -> Void) {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 100, height: 100)
        
        // Track generator for cleanup
        activeImageGenerators.append(generator)
        
        // Generate the thumbnail
        generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: CMTimeMake(value: 1, timescale: 1))]) { [weak self] (_, image, _, _, error) in
            // Remove generator from tracking
            if let self = self, let index = self.activeImageGenerators.firstIndex(where: { $0 === generator }) {
                self.activeImageGenerators.remove(at: index)
            }
            
            if let image = image {
                completion(UIImage(cgImage: image))
            } else {
                print("Error generating thumbnail: \(error?.localizedDescription ?? "Unknown error")")
                completion(nil)
            }
        }
    }
    
    private func loadThumbnail(for url: URL, targetSize: CGSize) {
        let lowercasedExt = url.pathExtension.lowercased()
        let isVideo = ["mov", "mp4", "m4v"].contains(lowercasedExt)
        
        if isVideo {
            let asset = AVAsset(url: url)
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = targetSize
            
            // Track generator for cleanup on memory pressure
            activeImageGenerators.append(generator)
            
            let time = CMTimeMake(value: 1, timescale: 1)
            generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: time)]) { [weak self] (_, image, _, _, _) in
                guard let self = self else { return }
                
                if let index = self.activeImageGenerators.firstIndex(where: { $0 === generator }) {
                    self.activeImageGenerators.remove(at: index)
                }
                
                let uiImage = image.map { UIImage(cgImage: $0) }
                DispatchQueue.main.async {
                    self.thumbnailImg.image = uiImage
                }
            }
        } else {
            // Downsample still images to avoid loading full-resolution into memory
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                autoreleasepool {
                    guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else {
                        return
                    }
                    
                    let scale = UIScreen.main.scale
                    let maxDimension = max(targetSize.width, targetSize.height) * scale
                    let options: CFDictionary = [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceShouldCacheImmediately: true,
                        kCGImageSourceShouldCache: false,
                        kCGImageSourceThumbnailMaxPixelSize: maxDimension
                    ] as CFDictionary
                    
                    guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else {
                        return
                    }
                    
                    let image = UIImage(cgImage: cgImage)
                    DispatchQueue.main.async {
                        self?.thumbnailImg.image = image
                    }
                }
            }
        }
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFocusAtPoint point: CGPoint) {
        // Called when a user initiates a tap gesture on the preview layer
        // Will only be called if tapToFocus = true
        // Returns a CGPoint of the tap location on the preview layer
        print("didFocusAtPoint")
        self.focusAnimationAt(point)
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didChangeZoomLevel zoom: CGFloat) {
        // Called when a user initiates a pinch gesture on the preview layer
        // Will only be called if pinchToZoomn = true
        // Returns a CGFloat of the current zoom level
        print("didChangeZoomLevel")
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didSwitchCameras camera: SwiftyCamViewController.CameraSelection) {
        // Called when user switches between cameras
        // Returns current camera selection
        print("didSwitchCameras")
    }
    
    func swiftyCamDidFailToConfigure(_ swiftyCam: SwiftyCamViewController) {
        let message = NSLocalizedString("Unable to capture media", comment: "Alert message when something goes wrong during capture session configuration")
        let alertController = UIAlertController(title: "AVCam", message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: "Alert OK button"), style: .cancel, handler: nil))
        present(alertController, animated: true, completion: nil)
    }
}

// MARK: - SwiftyRecordButtonDelegate Extension
extension CameraViewController: SwiftyRecordButtonDelegate {
    func setRecordingState(state: SwiftyRecordButton.RecordingState) {
        switch state {
        case .recording:
            if !isRecording {
            startVideoRecording()
            }
        case .idle:
            if isRecording {
                stopVideoRecording()
            }
        }
    }
}

// MARK: - Single Tap Handling
// Since we can't override the parent's SwiftyCamButtonDelegate methods,
// we'll add a higher priority tap gesture that intercepts single taps
// and prevents the parent's buttonWasTapped (which takes photos) from firing
extension CameraViewController {
    
    // Setup single tap toggle functionality
    private func setupSingleTapToggle() {
        // Find and remove the existing tap gesture from SwiftyCamButton
        // This prevents the parent's buttonWasTapped (photo capture) from firing
        if let existingTapGesture = captureButton.gestureRecognizers?.first(where: { 
            $0 is UITapGestureRecognizer && 
            !($0 is UILongPressGestureRecognizer) 
        }) as? UITapGestureRecognizer {
            captureButton.removeGestureRecognizer(existingTapGesture)
        }
        
        // Add our own tap gesture for toggle recording functionality
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleSingleTap(_:)))
        tapGesture.numberOfTapsRequired = 1
        tapGesture.numberOfTouchesRequired = 1
        
        // Ensure our tap gesture fires before long press (so quick taps work)
        // Long press will still work because it has a delay
        if let longPressGesture = captureButton.gestureRecognizers?.first(where: { $0 is UILongPressGestureRecognizer }) as? UILongPressGestureRecognizer {
            // Our tap should fire immediately, long press requires hold
            tapGesture.require(toFail: longPressGesture)
        }
        
        captureButton.addGestureRecognizer(tapGesture)
    }
    
    @objc private func handleSingleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        
        // Handle single tap - toggle recording
        if isRecording {
            // Stop recording
            stopVideoRecording()
        } else {
            // Start recording
            startVideoRecording()
        }
    }
}

extension Data {
    func writeToTemporaryDirectory() -> URL? {
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let tempFileURL = tempDirectoryURL.appendingPathComponent(UUID().uuidString)
        do {
            try write(to: tempFileURL)
            return tempFileURL
        } catch {
            print("Failed to write data to temporary directory: \(error)")
            return nil
        }
    }
}

// Extension to resize UIImage
extension UIImage {
    func resize(targetSize: CGSize) -> UIImage {
        let size = self.size

        let widthRatio  = targetSize.width  / size.width
        let heightRatio = targetSize.height / size.height

        var newSize: CGSize
        if widthRatio > heightRatio {
            newSize = CGSize(width: size.width * heightRatio, height: size.height * heightRatio)
        } else {
            newSize = CGSize(width: size.width * widthRatio,  height: size.height * widthRatio)
        }

        let rect = CGRect(x: 0, y: 0, width: newSize.width, height: newSize.height)

        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        self.draw(in: rect)
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return newImage ?? UIImage()
    }
}

extension CameraViewController: LoginSignUpControllerDelegate {
    func didPopFromLoginVC() {
        if let tabBarController = self.tabBarController {
            tabBarController.selectedIndex = 0
            tabBarController.tabBar.isHidden = false
        }
        self.tabBarController?.tabBar.isHidden = false
    }
}
