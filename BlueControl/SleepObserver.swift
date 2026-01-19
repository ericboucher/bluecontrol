import Foundation
import Cocoa

/// Observes system sleep/wake events to implement Bluesnooze functionality
class SleepObserver {
    private let bluetoothManager: BluetoothManager
    private var wasBluetoothEnabledBeforeSleep = true
    
    init(bluetoothManager: BluetoothManager) {
        self.bluetoothManager = bluetoothManager
        startObserving()
    }
    
    // MARK: - Sleep/Wake Observation
    
    func startObserving() {
        // Listen for sleep notification
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(systemWillSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )
        
        // Listen for wake notification
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(systemDidWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        
        // Also observe screen sleep (display sleep)
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screensDidSleep),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screensDidWake),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
    }
    
    func stopObserving() {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
    
    // MARK: - Sleep/Wake Handlers
    
    @objc private func systemWillSleep(_ notification: Notification) {
        handleSleep()
    }
    
    @objc private func systemDidWake(_ notification: Notification) {
        handleWake()
    }
    
    @objc private func screensDidSleep(_ notification: Notification) {
        // Only handle screen sleep if Bluesnooze is enabled
        // This provides the same behavior as system sleep
        handleSleep()
    }
    
    @objc private func screensDidWake(_ notification: Notification) {
        handleWake()
    }
    
    // MARK: - Core Logic
    
    private func handleSleep() {
        guard DevicePreferences.shared.isBluesnoozeEnabled else {
            print("Bluesnooze disabled, not turning off Bluetooth")
            return
        }
        
        // Remember current state
        wasBluetoothEnabledBeforeSleep = bluetoothManager.isBluetoothEnabled
        
        if wasBluetoothEnabledBeforeSleep {
            print("System going to sleep - disabling Bluetooth")
            bluetoothManager.disableBluetooth()
        }
    }
    
    private func handleWake() {
        guard DevicePreferences.shared.isBluesnoozeEnabled else {
            print("Bluesnooze disabled, not managing Bluetooth on wake")
            return
        }
        
        // Only re-enable if it was enabled before sleep
        if wasBluetoothEnabledBeforeSleep {
            print("System waking up - re-enabling Bluetooth")
            
            // Small delay to let the system stabilize
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.bluetoothManager.enableBluetooth()
                
                // Disconnect blocked devices after Bluetooth is re-enabled
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    self?.bluetoothManager.disconnectBlockedDevices()
                }
            }
        }
    }
}
