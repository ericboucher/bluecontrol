import Foundation
import IOBluetooth
import Combine

/// Represents a Bluetooth device with relevant information
struct BluetoothDevice: Identifiable, Hashable {
    let id: String  // Device address
    let name: String
    let isConnected: Bool
    let isPaired: Bool
    let deviceType: DeviceType
    
    enum DeviceType: String {
        case airpods = "airpods"
        case headphones = "headphones"
        case speaker = "speaker"
        case keyboard = "keyboard"
        case mouse = "mouse"
        case trackpad = "trackpad"
        case gameController = "gamecontroller"
        case phone = "phone"
        case computer = "computer"
        case other = "other"
    }
}

/// Manages Bluetooth operations using IOBluetooth framework
class BluetoothManager: ObservableObject {
    @Published var pairedDevices: [BluetoothDevice] = []
    @Published var isBluetoothEnabled: Bool = true
    
    private var refreshTimer: Timer?
    
    init() {
        refreshDevices()
        startPeriodicRefresh()
        updateBluetoothState()
    }
    
    deinit {
        refreshTimer?.invalidate()
    }
    
    // MARK: - Device Management
    
    /// Refresh the list of paired devices
    func refreshDevices() {
        guard let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else {
            pairedDevices = []
            return
        }
        
        let allDevices = devices.compactMap { device -> BluetoothDevice? in
            guard let address = device.addressString else { return nil }
            
            let name = device.name ?? "Unknown Device"
            let isConnected = device.isConnected()
            let deviceType = determineDeviceType(device)
            
            return BluetoothDevice(
                id: address,
                name: name,
                isConnected: isConnected,
                isPaired: true,
                deviceType: deviceType
            )
        }
        
        // Deduplicate by MAC address (device.id) - same MAC = same physical device
        // Keep the connected version if available
        var seenMACs: [String: BluetoothDevice] = [:]
        
        for device in allDevices {
            if let existing = seenMACs[device.id] {
                // Same MAC, keep the connected one
                if device.isConnected && !existing.isConnected {
                    seenMACs[device.id] = device
                }
            } else {
                seenMACs[device.id] = device
            }
        }
        
        pairedDevices = Array(seenMACs.values)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    /// Determine device type based on device class and name
    private func determineDeviceType(_ device: IOBluetoothDevice) -> BluetoothDevice.DeviceType {
        let majorClass = device.deviceClassMajor
        let minorClass = device.deviceClassMinor
        let name = device.name?.lowercased() ?? ""
        
        // First, try name-based detection (more reliable for known brands)
        if let detected = detectTypeFromName(name) {
            return detected
        }
        
        // Then fall back to Bluetooth device class
        switch majorClass {
        case 1: // Computer
            return .computer
        case 2: // Phone
            return .phone
        case 4: // Audio/Video
            switch minorClass {
            case 1, 2: // Headset
                return .headphones
            case 4: // Microphone
                return .headphones
            case 5: // Loudspeaker
                return .speaker
            case 6: // Headphones
                return .headphones
            default:
                return .speaker
            }
        case 5: // Peripheral
            switch minorClass {
            case 1: // Keyboard
                return .keyboard
            case 2: // Pointing device (mouse)
                return .mouse
            case 3: // Combo keyboard/pointing
                return .keyboard
            default:
                return .other
            }
        default:
            return .other
        }
    }
    
    /// Detect device type from name using known patterns
    private func detectTypeFromName(_ name: String) -> BluetoothDevice.DeviceType? {
        // AirPods (specific detection before general headphones)
        let airpodsPatterns = [
            "airpods"
        ]
        
        // Headphones patterns (non-AirPods)
        let headphonePatterns = [
            "headphone", "buds", "earbuds", "earpods",
            "beats", "bose qc", "sony wh-", "sony wf-", "jabra",
            "sennheiser", "akg", "b&o", "bang & olufsen", "h68",
            "px7", "px8", "momentum", "ear (", "ear(",
            "galaxy buds", "freebuds", "liberty"
        ]
        
        // Speaker patterns (including soundbars)
        let speakerPatterns = [
            "speaker", "homepod", "echo", "boom", "megaboom",
            "revolve", "soundlink", "flip", "charge", "xtreme",
            "pulse", "marshall", "jbl", "sonos", "bose s",
            "ue ", "ultimate ears", "soundbar", "sound bar",
            "ht-x", "ht-s", "hw-", "gtk-", "srs-x", "soundcore",
            "anker", "tribit", "wonderboom", "roam", "move",
            "titon", "stanmore", "woburn", "kilburn", "emberton"
        ]
        
        // Keyboard patterns
        let keyboardPatterns = [
            "keyboard", "keychron", "hhkb", "realforce",
            "anne pro", "ducky", "das keyboard", "magic keyboard"
        ]
        
        // Mouse patterns
        let mousePatterns = [
            "mouse", "mx master", "mx anywhere", "magic mouse",
            "mx ergo", "trackball", "g pro", "g502", "deathadder",
            "basilisk", "viper", "naga", "orochi", "aerox"
        ]
        
        // Trackpad patterns
        let trackpadPatterns = [
            "trackpad", "magic trackpad"
        ]
        
        // Game controller patterns
        let controllerPatterns = [
            "controller", "gamepad", "dualshock", "dualsense",
            "xbox", "joy-con", "pro controller", "8bitdo"
        ]
        
        // Phone patterns
        let phonePatterns = [
            "iphone", "ipad", "galaxy", "pixel phone", "phone"
        ]
        
        // Computer patterns
        let computerPatterns = [
            "macbook", "imac", "mac mini", "mac pro", "mac studio"
        ]
        
        // Check patterns in order of specificity
        for pattern in airpodsPatterns {
            if name.contains(pattern) { return .airpods }
        }
        for pattern in headphonePatterns {
            if name.contains(pattern) { return .headphones }
        }
        for pattern in speakerPatterns {
            if name.contains(pattern) { return .speaker }
        }
        for pattern in keyboardPatterns {
            if name.contains(pattern) { return .keyboard }
        }
        for pattern in mousePatterns {
            if name.contains(pattern) { return .mouse }
        }
        for pattern in trackpadPatterns {
            if name.contains(pattern) { return .trackpad }
        }
        for pattern in controllerPatterns {
            if name.contains(pattern) { return .gameController }
        }
        for pattern in phonePatterns {
            if name.contains(pattern) { return .phone }
        }
        for pattern in computerPatterns {
            if name.contains(pattern) { return .computer }
        }
        
        return nil
    }
    
    // MARK: - Connection Control
    
    /// Disconnect a specific device
    func disconnectDevice(address: String) {
        guard let device = findDevice(byAddress: address) else { return }
        
        let result = device.closeConnection()
        if result == kIOReturnSuccess {
            print("Successfully disconnected device: \(device.name ?? address)")
        } else {
            print("Failed to disconnect device: \(device.name ?? address)")
        }
        
        // Refresh after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.refreshDevices()
        }
    }
    
    /// Connect to a specific device
    func connectDevice(address: String) {
        guard let device = findDevice(byAddress: address) else { return }
        
        let result = device.openConnection()
        if result == kIOReturnSuccess {
            print("Successfully connected to device: \(device.name ?? address)")
        } else {
            print("Failed to connect to device: \(device.name ?? address)")
        }
        
        // Refresh after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.refreshDevices()
        }
    }
    
    /// Disconnect all blocked devices
    func disconnectBlockedDevices() {
        let blockedAddresses = DevicePreferences.shared.blockedDeviceAddresses
        
        guard let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return }
        
        for device in devices {
            guard let address = device.addressString else { continue }
            
            if blockedAddresses.contains(address) && device.isConnected() {
                disconnectDevice(address: address)
            }
        }
    }
    
    // MARK: - Bluetooth Power Control
    
    /// Update the current Bluetooth power state
    func updateBluetoothState() {
        isBluetoothEnabled = IOBluetoothPreferenceGetControllerPowerState() == 1
    }
    
    /// Turn Bluetooth on
    func enableBluetooth() {
        IOBluetoothPreferenceSetControllerPowerState(1)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.updateBluetoothState()
            self?.refreshDevices()
        }
    }
    
    /// Turn Bluetooth off
    func disableBluetooth() {
        IOBluetoothPreferenceSetControllerPowerState(0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.updateBluetoothState()
        }
    }
    
    /// Toggle Bluetooth power state
    func toggleBluetooth() {
        if isBluetoothEnabled {
            disableBluetooth()
        } else {
            enableBluetooth()
        }
    }
    
    // MARK: - Private Helpers
    
    private func findDevice(byAddress address: String) -> IOBluetoothDevice? {
        guard let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return nil }
        return devices.first { $0.addressString == address }
    }
    
    private func startPeriodicRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.refreshDevices()
            self?.updateBluetoothState()
        }
    }
}
