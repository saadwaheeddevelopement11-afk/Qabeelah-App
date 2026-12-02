import Foundation
import AVFoundation

enum ViewTracker {
    static let countDidUpdate = Notification.Name("ViewTracker.countDidUpdate")
    private static let recentCounts: NSCache<NSNumber, NSNumber> = {
        let cache = NSCache<NSNumber, NSNumber>()
        cache.countLimit = 500
        return cache
    }()

    static func latestViews(for videoID: Int?, stored: Int?) -> Int? {
        guard let videoID = videoID,
              let confirmed = recentCounts.object(forKey: NSNumber(value: videoID))?.intValue else { return stored }
        return max(stored ?? 0, confirmed)
    }

    static func observePlaybackStart(of player: AVPlayer, onPlaying: @escaping (AVPlayer) -> Void) -> NSKeyValueObservation {
        player.observe(\.timeControlStatus) { player, _ in
            // The KVO change may omit the Swift enum value even when playback starts.
            guard player.timeControlStatus == .playing else { return }
            DispatchQueue.main.async { [weak player] in
                guard let player = player else { return }
                onPlaying(player)
            }
        }
    }

    static func reportView(videoId: Int) {
        guard videoId > 0 else { return }

        DispatchQueue.global(qos: .utility).async {
            guard let url = URL(string: Constants().kBaseURL1 + "/api/set_views?video_id=\(videoId)") else { return }

            let token = UserDefaults.standard.string(forKey: Constants().kAccessToken) ?? ""
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")

            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("View tracking failed for video \(videoId): \(error.localizedDescription)")
                    return
                }
                guard let response = response as? HTTPURLResponse else { return }
                guard (200..<300).contains(response.statusCode) else {
                    print("View tracking failed for video \(videoId): HTTP \(response.statusCode)")
                    return
                }
                guard let data = data,
                      let stats = try? JSONDecoder().decode(VideoStats.self, from: data),
                      stats.status, stats.videoID == videoId, stats.views >= 0 else { return }

                // The server total is useful even if this particular play was not counted.
                DispatchQueue.main.async {
                    let key = NSNumber(value: stats.videoID)
                    if let known = recentCounts.object(forKey: key), known.intValue >= stats.views { return }
                    recentCounts.setObject(NSNumber(value: stats.views), forKey: key)
                    NotificationCenter.default.post(name: countDidUpdate, object: stats)
                }
            }.resume()
        }
    }

    static func clearLegacyViewTracking() {
        UserDefaults.standard.removeObject(forKey: "ViewedVideos")
        UserDefaults.standard.removeObject(forKey: "ViewedReels")
        UserDefaults.standard.removeObject(forKey: "ReelWatchTimes")
    }
}
