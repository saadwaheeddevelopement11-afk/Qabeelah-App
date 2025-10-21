//
//  NetworkMonitor.swift
//  Qabeela
//
//  Created by macbook pro on 02/08/2024.
//

import Network
import UIKit
import SystemConfiguration

class NetworkMonitor {
    static let shared = NetworkMonitor()
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.app.networkmonitor", qos: .utility)
    
    // Network state
    var isConnected: Bool = false
    var connectionType: ConnectionType = .unknown
    var isExpensive: Bool = false
    var isConstrained: Bool = false
    
    // Quality indicators
    private(set) var reachabilityStatus: ReachabilityStatus = .unknown
    private(set) var lastStatusChange: Date?
    
    enum ConnectionType {
        case wifi
        case cellular
        case ethernet
        case loopback
        case unknown
        
        var description: String {
            switch self {
            case .wifi: return "Wi-Fi"
            case .cellular: return "Cellular"
            case .ethernet: return "Ethernet"
            case .loopback: return "Loopback"
            case .unknown: return "Unknown"
            }
        }
    }
    
    enum ReachabilityStatus {
        case reachable
        case unreachable
        case unknown
    }
    
    struct NetworkStatus {
        let isConnected: Bool
        let connectionType: ConnectionType
        let isExpensive: Bool
        let isConstrained: Bool
        let supportsIPv4: Bool
        let supportsIPv6: Bool
        let supportsDNS: Bool
        let timestamp: Date
    }
    
    // Callbacks
    var onStatusChange: ((NetworkStatus) -> Void)?
    var onConnected: (() -> Void)?
    var onDisconnected: (() -> Void)?
    
    private init() {
        setupMonitoring()
    }
    
    private func setupMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            
            let wasConnected = self.isConnected
            self.isConnected = path.status == .satisfied
            self.isExpensive = path.isExpensive
            self.isConstrained = path.isConstrained
            self.lastStatusChange = Date()
            
            self.getConnectionType(path)
            self.updateReachabilityStatus(path)
            
            // Create status object
            let status = NetworkStatus(
                isConnected: self.isConnected,
                connectionType: self.connectionType,
                isExpensive: self.isExpensive,
                isConstrained: self.isConstrained,
                supportsIPv4: path.supportsIPv4,
                supportsIPv6: path.supportsIPv6,
                supportsDNS: path.supportsDNS,
                timestamp: Date()
            )
            
            // Notify on main thread
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .networkStatusChanged,
                    object: nil,
                    userInfo: ["status": status]
                )
                
                self.onStatusChange?(status)
                
                // Connection state change callbacks
                if self.isConnected && !wasConnected {
                    self.onConnected?()
                } else if !self.isConnected && wasConnected {
                    self.onDisconnected?()
                }
            }
            
            #if DEBUG
            self.logNetworkStatus(path, status: status)
            #endif
        }
        
        monitor.start(queue: queue)
    }
    
    private func getConnectionType(_ path: NWPath) {
        if path.usesInterfaceType(.wifi) {
            connectionType = .wifi
        } else if path.usesInterfaceType(.cellular) {
            connectionType = .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            connectionType = .ethernet
        } else if path.usesInterfaceType(.loopback) {
            connectionType = .loopback
        } else {
            connectionType = .unknown
        }
    }
    
    private func updateReachabilityStatus(_ path: NWPath) {
        switch path.status {
        case .satisfied:
            reachabilityStatus = .reachable
        case .unsatisfied, .requiresConnection:
            reachabilityStatus = .unreachable
        @unknown default:
            reachabilityStatus = .unknown
        }
    }
    
    // MARK: - Public Methods
    
    func getCurrentStatus() -> NetworkStatus {
        return NetworkStatus(
            isConnected: isConnected,
            connectionType: connectionType,
            isExpensive: isExpensive,
            isConstrained: isConstrained,
            supportsIPv4: monitor.currentPath.supportsIPv4,
            supportsIPv6: monitor.currentPath.supportsIPv6,
            supportsDNS: monitor.currentPath.supportsDNS,
            timestamp: Date()
        )
    }
    
    func checkInternetConnectivity(timeout: TimeInterval = 5.0, completion: @escaping (Bool) -> Void) {
        guard isConnected else {
            completion(false)
            return
        }
        
        var request = URLRequest(url: URL(string: "https://www.apple.com/library/test/success.html")!)
        request.httpMethod = "HEAD"
        request.timeoutInterval = timeout
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        
        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            DispatchQueue.main.async {
                if let httpResponse = response as? HTTPURLResponse {
                    completion(httpResponse.statusCode == 200)
                } else {
                    completion(false)
                }
            }
        }
        task.resume()
    }
    
    func isUsingCellularData() -> Bool {
        return connectionType == .cellular
    }
    
    func shouldLimitDataUsage() -> Bool {
        return isExpensive || isConstrained || connectionType == .cellular
    }
    
    func getConnectionQuality() -> ConnectionQuality {
        guard isConnected else { return .none }
        
        if isConstrained {
            return .poor
        } else if isExpensive {
            return connectionType == .cellular ? .moderate : .good
        } else if connectionType == .wifi || connectionType == .ethernet {
            return .excellent
        }
        
        return .moderate
    }
    
    enum ConnectionQuality {
        case none
        case poor
        case moderate
        case good
        case excellent
        
        var description: String {
            switch self {
            case .none: return "No Connection"
            case .poor: return "Poor"
            case .moderate: return "Moderate"
            case .good: return "Good"
            case .excellent: return "Excellent"
            }
        }
    }
    
    func startMonitoring() {
        monitor.start(queue: queue)
    }
    
    func stopMonitoring() {
        monitor.cancel()
    }
    
    deinit {
        stopMonitoring()
    }
    
    // MARK: - Debug Logging
    
    #if DEBUG
    private func logNetworkStatus(_ path: NWPath, status: NetworkStatus) {
        print("=== Network Status Update ===")
        print("Connected: \(status.isConnected)")
        print("Type: \(status.connectionType.description)")
        print("Expensive: \(status.isExpensive)")
        print("Constrained: \(status.isConstrained)")
        print("IPv4: \(status.supportsIPv4)")
        print("IPv6: \(status.supportsIPv6)")
        print("DNS: \(status.supportsDNS)")
        print("Quality: \(getConnectionQuality().description)")
        print("Available Interfaces: \(path.availableInterfaces.map { $0.name })")
        print("============================")
    }
    #endif
}

// MARK: - Notification Extension

extension Notification.Name {
    static let networkStatusChanged = Notification.Name("networkStatusChanged")
}


//import Network
//import UIKit
//
//class NetworkMonitor {
//    static let shared = NetworkMonitor()
//    private let monitor = NWPathMonitor()
//    private let queue = DispatchQueue.global(qos: .background)
//    
//    var isConnected: Bool = false
//    var connectionType: ConnectionType = .unknown
//    
//    enum ConnectionType {
//        case wifi
//        case cellular
//        case ethernet
//        case unknown
//    }
//    
//    private init() {
//        monitor.pathUpdateHandler = { [weak self] path in
//            self?.isConnected = path.status == .satisfied
//            self?.getConnectionType(path)
//            
//            DispatchQueue.main.async {
//                NotificationCenter.default.post(name: .networkStatusChanged, object: nil)
//            }
//        }
//        monitor.start(queue: queue)
//    }
//    
//    private func getConnectionType(_ path: NWPath) {
//        if path.usesInterfaceType(.wifi) {
//            connectionType = .wifi
//        } else if path.usesInterfaceType(.cellular) {
//            connectionType = .cellular
//        } else if path.usesInterfaceType(.wiredEthernet) {
//            connectionType = .ethernet
//        } else {
//            connectionType = .unknown
//        }
//    }
//    
//    func startMonitoring() {
//        monitor.start(queue: queue)
//    }
//    
//    func stopMonitoring() {
//        monitor.cancel()
//    }
//}
//
//extension Notification.Name {
//    static let networkStatusChanged = Notification.Name("networkStatusChanged")
//}

