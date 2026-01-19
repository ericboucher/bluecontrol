import Foundation
import ServiceManagement

/// Manages persistent storage for device preferences
class DevicePreferences {
    static let shared = DevicePreferences()
    
    private let blockedDevicesKey = "BlockedDeviceAddresses"
    private let bluesnoozeEnabledKey = "BluesnoozeEnabled"
    private let launchAtLoginKey = "LaunchAtLogin"
    
    private let defaults = UserDefaults.standard
    
    private init() {}
    
    // MARK: - Blocked Devices (devices that should NOT auto-connect)
    
    /// Get all device addresses that should not auto-connect
    var blockedDeviceAddresses: Set<String> {
        get {
            let array = defaults.stringArray(forKey: blockedDevicesKey) ?? []
            return Set(array)
        }
        set {
            defaults.set(Array(newValue), forKey: blockedDevicesKey)
        }
    }
    
    /// Check if a device is blocked from auto-connecting
    func isDeviceBlocked(address: String) -> Bool {
        return blockedDeviceAddresses.contains(address)
    }
    
    /// Block a device from auto-connecting
    func blockDevice(address: String) {
        var blocked = blockedDeviceAddresses
        blocked.insert(address)
        blockedDeviceAddresses = blocked
    }
    
    /// Unblock a device (allow auto-connecting)
    func unblockDevice(address: String) {
        var blocked = blockedDeviceAddresses
        blocked.remove(address)
        blockedDeviceAddresses = blocked
    }
    
    /// Toggle blocked status for a device
    func toggleDeviceBlocked(address: String) {
        if isDeviceBlocked(address: address) {
            unblockDevice(address: address)
        } else {
            blockDevice(address: address)
        }
    }
    
    // MARK: - Bluesnooze Mode
    
    /// Whether Bluesnooze mode is enabled (turn off Bluetooth when sleeping)
    var isBluesnoozeEnabled: Bool {
        get {
            // Default to true for new installations
            if defaults.object(forKey: bluesnoozeEnabledKey) == nil {
                return true
            }
            return defaults.bool(forKey: bluesnoozeEnabledKey)
        }
        set {
            defaults.set(newValue, forKey: bluesnoozeEnabledKey)
        }
    }
    
    // MARK: - Launch at Login
    
    var launchAtLogin: Bool {
        get {
            return defaults.bool(forKey: launchAtLoginKey)
        }
        set {
            defaults.set(newValue, forKey: launchAtLoginKey)
            updateLaunchAtLogin(enabled: newValue)
        }
    }
    
    private func updateLaunchAtLogin(enabled: Bool) {
        // Use SMAppService for modern macOS launch at login
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Failed to update launch at login: \(error)")
            }
        }
    }
}
