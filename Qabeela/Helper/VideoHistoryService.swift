//
//  VideoHistoryService.swift
//  Qabeela
//
//  Created for server-based video history management
//

import Foundation

// MARK: - API Response Models

struct VideoTimeResponse: Codable {
    let status: Bool
    let statusCode: Int
    let pageNumber: Int
    let perPage: Int
    let totalRecords: Int
    let totalPages: Int
    let data: [VideoTimeItem]
    
    enum CodingKeys: String, CodingKey {
        case status
        case statusCode = "status_code"
        case pageNumber = "page_number"
        case perPage = "per_page"
        case totalRecords = "total_records"
        case totalPages = "total_pages"
        case data
    }
}

struct VideoTimeItem: Codable {
    let videoTimeId: Int
    let videoId: Int
    let durationPlayed: String
    let title: String
    let duration: String
    let thumbnail: String
    let isShort: Int
    let videoKey: String
    
    enum CodingKeys: String, CodingKey {
        case videoTimeId = "video_time_id"
        case videoId = "video_id"
        case durationPlayed = "duration_played"
        case title
        case duration
        case thumbnail
        case isShort = "is_short"
        case videoKey = "video_key"
    }
}

struct SaveVideoTimeResponse: Codable {
    let statusCode: Int
    let status: Bool
    let detail: String
}

// MARK: - Video History Service

class VideoHistoryService {
    static let shared = VideoHistoryService()
    
    private let baseURL = "https://apis.qabeelah.com/api"
    
    private init() {}
    
    // MARK: - Save Video Time
    
    /// Saves video play time to server
    /// - Parameters:
    ///   - videoId: The video ID
    ///   - playedSeconds: The number of seconds played (as Int)
    ///   - completion: Optional completion handler
    func saveVideoTime(videoId: Int, playedSeconds: Int, completion: ((Bool) -> Void)? = nil) {
        // Format time as mm:ss if less than 1 hour, otherwise hh:mm:ss
        let hours = playedSeconds / 3600
        let minutes = (playedSeconds % 3600) / 60
        let seconds = playedSeconds % 60
        
        let timeString: String
        if hours > 0 {
            // Include hours if duration is 1 hour or more
            timeString = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            // Exclude hours for durations less than 1 hour
            timeString = String(format: "%02d:%02d", minutes, seconds)
        }
        
        // URL encode the time string
        guard let encodedTime = timeString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            print("⚠️ Failed to encode time string")
            completion?(false)
            return
        }
        
        let urlString = "\(baseURL)/video_runnig_time?video_id=\(videoId)&v_time=\(encodedTime)&played_seconds=\(playedSeconds)"
        
        guard let url = URL(string: urlString) else {
            print("⚠️ Invalid URL: \(urlString)")
            completion?(false)
            return
        }
        
        // Get authorization token
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        // Perform API call on background thread
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("⚠️ Error saving video time: \(error.localizedDescription)")
                    completion?(false)
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    print("⚠️ Invalid response type")
                    completion?(false)
                    return
                }
                
                if httpResponse.statusCode == 200, let data = data {
                    do {
                        let response = try JSONDecoder().decode(SaveVideoTimeResponse.self, from: data)
                        if response.status {
                            print("✅ Video time saved successfully for video ID: \(videoId), seconds: \(playedSeconds)")
                            completion?(true)
                        } else {
                            print("⚠️ Server returned status false: \(response.detail)")
                            completion?(false)
                        }
                    } catch {
                        print("⚠️ Failed to decode response: \(error.localizedDescription)")
                        completion?(false)
                    }
                } else {
                    print("⚠️ HTTP status code: \(httpResponse.statusCode)")
                    completion?(false)
                }
            }
            
            task.resume()
        }
    }
    
    // MARK: - Fetch Video Time List
    
    /// Fetches video history from server
    /// - Parameters:
    ///   - pageNumber: Page number (default: 1)
    ///   - perPage: Items per page (default: 20)
    ///   - completion: Completion handler with array of VideoTimeItem or error
    func fetchVideoTimeList(pageNumber: Int = 1, perPage: Int = 20, completion: @escaping ([VideoTimeItem]?, Error?) -> Void) {
        let urlString = "\(baseURL)/fetch_video_time_list?page_number=\(pageNumber)&per_page=\(perPage)"
        
        guard let url = URL(string: urlString) else {
            print("⚠️ Invalid URL: \(urlString)")
            completion(nil, NSError(domain: "VideoHistoryService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
            return
        }
        
        // Get authorization token
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        // Perform API call on background thread
        DispatchQueue.global(qos: .utility).async {
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("⚠️ Error fetching video time list: \(error.localizedDescription)")
                    DispatchQueue.main.async {
                        completion(nil, error)
                    }
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    let error = NSError(domain: "VideoHistoryService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response type"])
                    DispatchQueue.main.async {
                        completion(nil, error)
                    }
                    return
                }
                
                if httpResponse.statusCode == 200, let data = data {
                    do {
                        let response = try JSONDecoder().decode(VideoTimeResponse.self, from: data)
                        print("✅ Fetched \(response.data.count) video history items")
                        DispatchQueue.main.async {
                            completion(response.data, nil)
                        }
                    } catch {
                        print("⚠️ Failed to decode response: \(error.localizedDescription)")
                        DispatchQueue.main.async {
                            completion(nil, error)
                        }
                    }
                } else {
                    let error = NSError(domain: "VideoHistoryService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP status code: \(httpResponse.statusCode)"])
                    DispatchQueue.main.async {
                        completion(nil, error)
                    }
                }
            }
            
            task.resume()
        }
    }
    
    // MARK: - Filter Disabled / Deleted Videos

    /// Response model for the disabled_videos endpoint.
    private struct DisabledVideosResponse: Codable {
        let status: Bool
        let notFoundIds: [Int]

        enum CodingKeys: String, CodingKey {
            case status
            case notFoundIds = "not_found_ids"
        }
    }

    /// Calls `GET /api/disabled_videos?video_id=12&video_id=34` with all IDs from the
    /// continue-watching list, then returns only the IDs that are blocked/deleted.
    /// - Parameters:
    ///   - videoIds: Array of video IDs to check.
    ///   - completion: Called on the **main** thread with the set of IDs that should
    ///                 be removed, or an empty set on any failure.
    func fetchDisabledVideoIds(_ videoIds: [Int], completion: @escaping (Set<Int>) -> Void) {
        guard !videoIds.isEmpty else {
            completion([])
            return
        }

        guard var components = URLComponents(string: "\(baseURL)/disabled_videos") else {
            print("⚠️ Invalid URL for disabled_videos")
            completion([])
            return
        }

        // API expects `video_id` as a required array param, e.g. ?video_id=12&video_id=34
        components.queryItems = videoIds.map { URLQueryItem(name: "video_id", value: String($0)) }

        guard let url = components.url else {
            print("⚠️ Failed to build disabled_videos URL")
            completion([])
            return
        }

        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        DispatchQueue.global(qos: .utility).async {
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("⚠️ disabled_videos request failed: \(error.localizedDescription)")
                    DispatchQueue.main.async { completion([]) }
                    return
                }

                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                    let body = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                    print("⚠️ disabled_videos HTTP \(httpResponse.statusCode): \(body)")
                    DispatchQueue.main.async { completion([]) }
                    return
                }

                guard let data = data else {
                    DispatchQueue.main.async { completion([]) }
                    return
                }

                do {
                    let decoded = try JSONDecoder().decode(DisabledVideosResponse.self, from: data)
                    let blocked = Set(decoded.notFoundIds)
                    print("🚫 Blocked/deleted video IDs: \(blocked)")
                    DispatchQueue.main.async { completion(blocked) }
                } catch {
                    let body = String(data: data, encoding: .utf8) ?? ""
                    print("⚠️ Failed to decode disabled_videos response: \(error.localizedDescription). Body: \(body)")
                    DispatchQueue.main.async { completion([]) }
                }
            }.resume()
        }
    }

    // MARK: - Helper Methods
    
    /// Converts duration string (hh:mm:ss or mm:ss) to seconds
    static func durationStringToSeconds(_ duration: String) -> Int {
        let components = duration.split(separator: ":")
        var totalSeconds = 0
        
        if components.count == 3 {
            // hh:mm:ss format
            let hours = Int(components[0]) ?? 0
            let minutes = Int(components[1]) ?? 0
            let seconds = Int(components[2]) ?? 0
            totalSeconds = hours * 3600 + minutes * 60 + seconds
        } else if components.count == 2 {
            // mm:ss format
            let minutes = Int(components[0]) ?? 0
            let seconds = Int(components[1]) ?? 0
            totalSeconds = minutes * 60 + seconds
        }
        
        return totalSeconds
    }
}

