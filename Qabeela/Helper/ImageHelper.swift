import UIKit
import SDWebImage
import ImageIO
import ObjectiveC

extension UIImageView {
    func setDownsampledImage(url: URL?, size: CGSize, placeholder: UIImage? = nil) {
        loadAndCache(url: url, size: size, placeholder: placeholder, completion: nil)
    }

    private func loadAndCache(
        url: URL?,
        size: CGSize,
        placeholder: UIImage?,
        completion: ((UIImage?) -> Void)?
    ) {
        guard let url = url else {
            self.image = placeholder
            completion?(nil)
            return
        }

        // Track the url expected for this image view to avoid wrong-image-on-reuse.
        self.q_expectedURL = url

        let cacheKey = cacheKeyFor(url: url, size: size)

        // If already cached (downsampled), use it immediately.
        if let cached = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
            self.image = cached
            completion?(cached)
            return
        }

        self.sd_cancelCurrentImageLoad()
        self.image = placeholder

        SDWebImageManager.shared.loadImage(
            with: url,
            options: [.highPriority, .avoidDecodeImage], // keep raw data, we downsample ourselves
            progress: nil
        ) { [weak self] image, data, error, cacheType, finished, loadedURL in
            guard let self = self else { return }

            // If this image view has been reused for another URL, ignore this callback.
            guard self.q_expectedURL == url else { return }

            guard let data = data else {
                DispatchQueue.main.async {
                    self.image = placeholder
                    completion?(nil)
                }
                return
            }

            let downsampled = self.downsample(data: data, to: size)

            DispatchQueue.main.async {
                if let downsampled = downsampled {
                    // Store the downsampled image for reuse to prevent reloading on scroll.
                    SDImageCache.shared.store(downsampled, forKey: cacheKey, toDisk: true, completion: nil)
                }
                self.image = downsampled ?? placeholder
                completion?(downsampled)
            }
        }
    }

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
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    private func cacheKeyFor(url: URL, size: CGSize) -> String {
        let width = Int(size.width)
        let height = Int(size.height)
        return "\(url.absoluteString)_\(width)x\(height)"
    }

    // Convenience methods for common image types
    func setSafeAvatar(from url: URL?, placeholder: UIImage? = nil, completion: ((UIImage?) -> Void)? = nil) {
        let avatarSize = CGSize(width: 400, height: 400)
        loadAndCache(url: url, size: avatarSize, placeholder: placeholder, completion: completion)
    }

    func setSafeThumbnail(from url: URL?, placeholder: UIImage? = nil, completion: ((UIImage?) -> Void)? = nil) {
        let thumbnailSize = CGSize(width: 800, height: 800)
        loadAndCache(url: url, size: thumbnailSize, placeholder: placeholder, completion: completion)
    }

    func setSafeCover(from url: URL?, placeholder: UIImage? = nil, completion: ((UIImage?) -> Void)? = nil) {
        let coverSize = CGSize(width: 1200, height: 1200)
        loadAndCache(url: url, size: coverSize, placeholder: placeholder, completion: completion)
    }
}

// MARK: - Associated storage to track expected URL per image view
private var q_expectedURLKey: UInt8 = 0

private extension UIImageView {
    var q_expectedURL: URL? {
        get {
            return objc_getAssociatedObject(self, &q_expectedURLKey) as? URL
        }
        set {
            objc_setAssociatedObject(self, &q_expectedURLKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }
}

