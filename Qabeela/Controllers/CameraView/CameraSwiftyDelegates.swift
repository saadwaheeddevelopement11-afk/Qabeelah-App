//
//  CameraSwiftyDelegates.swift
//  Garaj
//
//  Created by Xtra on 06/02/2024.
//

//import UIKit
//import SwiftyCam
//import Photos
//
//extension CameraViewController: SwiftyCamViewControllerDelegate {
//    
//    //MARK: - Camera delegate functions    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didTake photo: UIImage) {
//        
//        // Resize the photo to a thumbnail
//        let thumbnailSize = CGSize(width: 100, height: 100)
//        UIGraphicsBeginImageContextWithOptions(thumbnailSize, false, UIScreen.main.scale)
//        photo.draw(in: CGRect(origin: .zero, size: thumbnailSize))
//        let thumbnailImage = UIGraphicsGetImageFromCurrentImageContext()
//        UIGraphicsEndImageContext()
//        
//        // Display the thumbnail of the captured photo
//        DispatchQueue.main.async {
//            self.thumbnailImg.image = thumbnailImage
//        }
//        
//        // Create a unique identifier for the temporary file
//        let uuid = UUID().uuidString
//        
//        // Get the temporary directory
//        let tempDirectoryURL = URL(fileURLWithPath: NSTemporaryDirectory())
//        
//        // Create a destination URL for the image file with a ".jpg" extension
//        let imageURL = tempDirectoryURL.appendingPathComponent("\(uuid).jpg")
//        
//        // Convert the UIImage to Data
//        guard let imageData = photo.jpegData(compressionQuality:   1.0) else {
//            print("Could not convert UIImage to Data.")
//            return
//        }
//        
//        // Write the image data to the temporary file
////        do {
////            try imageData.write(to: imageURL)
////            self.capturedMediaURLs.append(imageURL)
////            let mediaCount = self.capturedMediaURLs.count
////            self.mediaCountLbl.text = "\(mediaCount)"
////        } catch {
////            print("Could not write image data to temporary directory: \(error)")
////        }
//    }
//    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didBeginRecordingVideo camera: SwiftyCamViewController.CameraSelection) {
//        // Called when startVideoRecording() is called
//        // Called if a SwiftyCamButton begins a long press gesture
//        print("did begin recording")
//        startTimer()
//        videoRecordingCountLbl.isHidden = false
//        captureButton.growButton()
//        hideButtons()
//    }
//    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishRecordingVideo camera: SwiftyCamViewController.CameraSelection) {
//        // Assuming you have the video URL from the recording process
//        print(" did finish recording")
//        stopTimer()
//        videoRecordingCountLbl.isHidden = true
//        videoRecordingCountLbl.text = "00:00"
//        captureButton.shrinkButton()
//        showButtons()
//    }
//    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishProcessVideoAt url: URL) {
//        // First verify the video has audio track
//        verifyVideoHasAudio(videoURL: url) { hasAudio in
//            if !hasAudio {
//                DispatchQueue.main.async {
//                    print("The recorded video doesn't contain audio. Please check your microphone permissions.")
////                    self.showAlert(title: "Audio Missing",
////                                  message: "The recorded video doesn't contain audio. Please check your microphone permissions.")
//                }
//                return
//            }
//            
//            // Proceed with video processing
//            self.processVideoForEditing(url: url)
//        }
//    }
//
//    private func verifyVideoHasAudio(videoURL: URL, completion: @escaping (Bool) -> Void) {
//        let asset = AVAsset(url: videoURL)
//        let audioTracks = asset.tracks(withMediaType: .audio)
//        
//        // Check if there are any audio tracks
//        if !audioTracks.isEmpty {
//            completion(true)
//        } else {
//            // Additional check for audio format
//            asset.loadValuesAsynchronously(forKeys: ["tracks"]) {
//                var error: NSError? = nil
//                let status = asset.statusOfValue(forKey: "tracks", error: &error)
//                
//                DispatchQueue.main.async {
//                    switch status {
//                    case .loaded:
//                        let hasAudio = !asset.tracks(withMediaType: .audio).isEmpty
//                        completion(hasAudio)
//                    default:
//                        completion(false)
//                    }
//                }
//            }
//        }
//    }
//
//    private func processVideoForEditing(url: URL) {
//        // Create an AVAsset instance from the video URL
//        let asset = AVAsset(url: url)
//        let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
//        
//        // Generate thumbnail
//        generateThumbnail(for: asset) { thumbnail in
//            DispatchQueue.main.async {
//                self.thumbnailImg.image = thumbnail
//            }
//        }
//        
//        // Push to editor
//        DispatchQueue.main.async {
//            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
//                vc.mediaURL = url
//                vc.videoSelectedSegment = self.captureMode == .Video ? 0 : 1
//                vc.videoDuration = duration
//                self.navigationController?.pushViewController(vc, animated: true)
//            }
//        }
//    }
//
//    private func generateThumbnail(for asset: AVAsset, completion: @escaping (UIImage?) -> Void) {
//        let generator = AVAssetImageGenerator(asset: asset)
//        generator.appliesPreferredTrackTransform = true
//        generator.maximumSize = CGSize(width: 100, height: 100)
//        
//        // Generate the thumbnail
//        generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: CMTimeMake(value: 1, timescale: 1))]) { (_, image, _, _, error) in
//            if let image = image {
//                completion(UIImage(cgImage: image))
//            } else {
//                print("Error generating thumbnail: \(error?.localizedDescription ?? "Unknown error")")
//                completion(nil)
//            }
//        }
//    }
//    
////    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishProcessVideoAt url: URL) {
////        // Append the video URL to your array for tracking
////        self.capturedMediaURL = url
////        
////        // Create an AVAsset instance from the video URL
////        let asset = AVAsset(url: url)
////        let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
////        
////        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
////            vc.mediaURL = capturedMediaURL
////            vc.videoSelectedSegment = captureMode == .Video ? 0 : 1 //segmentedControl.selectedSegmentIndex
////            print("Selected Segment: \(captureMode == .Video ? "0" : "1")")
////            vc.videoDuration = duration
////            self.navigationController?.pushViewController(vc, animated: true)
////        }
////        
////        // Use AVAssetImageGenerator to create a thumbnail
////        let generator = AVAssetImageGenerator(asset: asset)
////        generator.appliesPreferredTrackTransform = true
////        generator.maximumSize = CGSize(width: 100, height: 100)
////        
////        // Generate the thumbnail
////        generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: CMTimeMake(value: 1, timescale: 1))]) { (time, image, actualTime, result, error) in
////            if let image = image {
////                // Convert the CGImage to UIImage and update the thumbnail image view on the main queue
////                let uiImage = UIImage(cgImage: image)
////                DispatchQueue.main.async {
////                    self.thumbnailImg.image = uiImage
////                    //let mediaCount = self.capturedMediaURLs.count
////                    //self.mediaCountLbl.text = "\(mediaCount)"
////                }
////            } else {
////                print("Error generating thumbnail: \(String(describing: error))")
////            }
////        }
////    }
//    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFocusAtPoint point: CGPoint) {
//        // Called when a user initiates a tap gesture on the preview layer
//        // Will only be called if tapToFocus = true
//        // Returns a CGPoint of the tap location on the preview layer
//        print("didFocusAtPoint")
//        self.focusAnimationAt(point)
//    }
//    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didChangeZoomLevel zoom: CGFloat) {
//        // Called when a user initiates a pinch gesture on the preview layer
//        // Will only be called if pinchToZoomn = true
//        // Returns a CGFloat of the current zoom level
//        print("didChangeZoomLevel")
//    }
//    
//    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didSwitchCameras camera: SwiftyCamViewController.CameraSelection) {
//        // Called when user switches between cameras
//        // Returns current camera selection
//        print("didSwitchCameras")
//    }
//    
//    func swiftyCamDidFailToConfigure(_ swiftyCam: SwiftyCamViewController) {
//        let message = NSLocalizedString("Unable to capture media", comment: "Alert message when something goes wrong during capture session configuration")
//        let alertController = UIAlertController(title: "AVCam", message: message, preferredStyle: .alert)
//        alertController.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: "Alert OK button"), style: .cancel, handler: nil))
//        present(alertController, animated: true, completion: nil)
//    }
//}
