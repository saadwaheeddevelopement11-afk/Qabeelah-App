//
//  ImageHelper.swift
//  Qabeela
//
//  Created for safe image downsampling
//

import UIKit
import ImageIO
import SDWebImage

/// Generic image helper for safe downsampling of large images
/// Uses ImageIO downsampling which is memory-efficient (doesn't load full image into memory)
class ImageHelper {
    
    /// Maximum dimensions for different image types
    struct MaxDimensions {
        static let profileAvatar: CGFloat = 400  // 400x400 for profile avatars
        static let videoThumbnail: CGFloat = 800 // 800x800 for video thumbnails
        static let coverImage: CGFloat = 1200     // 1200x1200 for cover images
    }
}

// MARK: - UIImageView Extension for Safe Image Loading
extension UIImageView {
    
    /// Safely load and downsample image from URL with memory-efficient downsampling
    /// Downsamples BEFORE decoding to prevent memory crashes with large images
    /// - Parameters:
    ///   - url: Image URL
    ///   - size: Target size for downsampling
    ///   - placeholder: Placeholder image
    ///   - completion: Optional completion handler
    func setDownsampledImage(url: URL?, size: CGSize, placeholder: UIImage? = nil, completion: ((UIImage?) -> Void)? = nil) {
        guard let url = url else {
            self.image = placeholder
            completion?(nil)
            return
        }
        
        self.sd_cancelCurrentImageLoad()
        self.image = placeholder
        
        SDWebImageManager.shared.loadImage(
            with: url,
            options: [.highPriority, .refreshCached, .avoidDecodeImage], // IMPORTANT: avoidDecodeImage prevents full image decode
            progress: nil
        ) { [weak self] image, data, error, cacheType, finished, url in
            guard let self = self else { 
                completion?(nil)
                return 
            }
            guard let data = data else {
                self.image = placeholder
                completion?(nil)
                return
            }
            
            // Downsample BEFORE decoding - this is the key to memory efficiency!
            let downsampled = self.downsample(data: data, to: size)
            DispatchQueue.main.async {
                self.image = downsampled ?? placeholder
                completion?(downsampled)
            }
        }
    }
    
    /// Memory-efficient downsampling using ImageIO
    /// This prevents loading the full image into memory
    private func downsample(data: Data, to size: CGSize) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
        
        let scale = UIScreen.main.scale
        let maxDimension = max(size.width, size.height) * scale
        
        let downsampleOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension
        ] as CFDictionary
        
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions) else {
            return nil
        }
        
        return UIImage(cgImage: cgImage)
    }
    
    /// Safely load profile avatar (max 400x400)
    func setSafeAvatar(from url: URL?, placeholder: UIImage? = UIImage(named: "profilePlaceholder"), completion: ((UIImage?) -> Void)? = nil) {
        let size = CGSize(width: ImageHelper.MaxDimensions.profileAvatar, height: ImageHelper.MaxDimensions.profileAvatar)
        setDownsampledImage(url: url, size: size, placeholder: placeholder, completion: completion)
    }
    
    /// Safely load video thumbnail (max 800x800)
    func setSafeThumbnail(from url: URL?, placeholder: UIImage? = nil, completion: ((UIImage?) -> Void)? = nil) {
        let size = CGSize(width: ImageHelper.MaxDimensions.videoThumbnail, height: ImageHelper.MaxDimensions.videoThumbnail)
        setDownsampledImage(url: url, size: size, placeholder: placeholder, completion: completion)
    }
    
    /// Safely load cover image (max 1200x1200)
    func setSafeCover(from url: URL?, placeholder: UIImage? = nil, completion: ((UIImage?) -> Void)? = nil) {
        let size = CGSize(width: ImageHelper.MaxDimensions.coverImage, height: ImageHelper.MaxDimensions.coverImage)
        setDownsampledImage(url: url, size: size, placeholder: placeholder, completion: completion)
    }
}
