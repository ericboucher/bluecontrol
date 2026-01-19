import Cocoa
import SwiftUI

/// Controls the menu bar status item and its menu
class StatusBarController: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!
    private let bluetoothManager: BluetoothManager
    private let sleepObserver: SleepObserver
    
    // References for dynamic updates (strong to prevent deallocation while menu is open)
    private var toggleBackground: NSView?
    private var toggleKnob: NSView?
    
    init(bluetoothManager: BluetoothManager, sleepObserver: SleepObserver) {
        self.bluetoothManager = bluetoothManager
        self.sleepObserver = sleepObserver
        super.init()
        
        setupStatusItem()
        setupMenu()
        
        // Observe changes to update menu
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateMenu),
            name: UserDefaults.didChangeNotification,
            object: nil
        )
    }
    
    // MARK: - Status Item Setup
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.image = createBlueControlIcon()
            button.image?.isTemplate = true  // Adapts to light/dark mode
            button.toolTip = "BlueControl"
        }
    }
    
    /// Creates a custom "augmented Bluetooth" icon
    private func createBlueControlIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let centerX = rect.midX
            let centerY = rect.midY
            
            // Draw outer control ring (partial circle suggesting control/adjustment)
            let ringPath = NSBezierPath()
            let ringRadius: CGFloat = 8.0
            let ringCenter = NSPoint(x: centerX, y: centerY)
            
            // Draw arc segments (like a control dial) - leave gaps at top and bottom
            ringPath.appendArc(
                withCenter: ringCenter,
                radius: ringRadius,
                startAngle: 50,
                endAngle: 130,
                clockwise: false
            )
            ringPath.move(to: NSPoint(x: centerX + ringRadius * cos(230 * .pi / 180),
                                       y: centerY + ringRadius * sin(230 * .pi / 180)))
            ringPath.appendArc(
                withCenter: ringCenter,
                radius: ringRadius,
                startAngle: 230,
                endAngle: 310,
                clockwise: false
            )
            
            NSColor.black.setStroke()
            ringPath.lineWidth = 1.5
            ringPath.lineCapStyle = .round
            ringPath.stroke()
            
            // Draw Bluetooth "B" rune symbol (scaled to fit inside ring)
            let btPath = NSBezierPath()
            let btScale: CGFloat = 0.55
            let btHeight: CGFloat = 12.0 * btScale
            let btWidth: CGFloat = 6.0 * btScale
            
            let btCenterX = centerX
            let btCenterY = centerY
            let btTop = btCenterY + btHeight / 2
            let btBottom = btCenterY - btHeight / 2
            let btLeft = btCenterX - btWidth / 2
            let btRight = btCenterX + btWidth / 2
            
            // Vertical line
            btPath.move(to: NSPoint(x: btCenterX, y: btBottom))
            btPath.line(to: NSPoint(x: btCenterX, y: btTop))
            
            // Top arrow (pointing right then back)
            btPath.move(to: NSPoint(x: btCenterX, y: btTop))
            btPath.line(to: NSPoint(x: btRight, y: btCenterY + btHeight * 0.15))
            btPath.line(to: NSPoint(x: btLeft, y: btCenterY - btHeight * 0.15))
            
            // Bottom arrow (pointing right then back)
            btPath.move(to: NSPoint(x: btCenterX, y: btBottom))
            btPath.line(to: NSPoint(x: btRight, y: btCenterY - btHeight * 0.15))
            btPath.line(to: NSPoint(x: btLeft, y: btCenterY + btHeight * 0.15))
            
            btPath.lineWidth = 1.6
            btPath.lineCapStyle = .round
            btPath.lineJoinStyle = .round
            btPath.stroke()
            
            return true
        }
        
        image.isTemplate = true
        return image
    }
    
    // MARK: - Menu Setup
    
    private func setupMenu() {
        menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        buildMenu()
    }
    
    @objc private func updateMenu() {
        DispatchQueue.main.async { [weak self] in
            self?.buildMenu()
        }
    }
    
    private func buildMenu() {
        menu.removeAllItems()
        
        // Bluetooth Power Toggle (like native menu)
        let bluetoothItem = NSMenuItem(
            title: "Bluetooth",
            action: #selector(toggleBluetooth),
            keyEquivalent: ""
        )
        bluetoothItem.target = self
        
        // Add toggle indicator on the right
        let toggleView = createBluetoothToggleView()
        bluetoothItem.view = toggleView
        menu.addItem(bluetoothItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Devices Section Header
        let devicesHeader = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        devicesHeader.isEnabled = false
        devicesHeader.view = createSectionHeaderView(title: "Devices")
        menu.addItem(devicesHeader)
        
        // Refresh devices
        bluetoothManager.refreshDevices()
        
        if bluetoothManager.pairedDevices.isEmpty {
            let noDevicesItem = NSMenuItem(title: "No devices", action: nil, keyEquivalent: "")
            noDevicesItem.isEnabled = false
            menu.addItem(noDevicesItem)
        } else {
            // Sort devices: connected first, then unblocked, then blocked at bottom
            let sortedDevices = bluetoothManager.pairedDevices.sorted { device1, device2 in
                let isBlocked1 = DevicePreferences.shared.isDeviceBlocked(address: device1.id)
                let isBlocked2 = DevicePreferences.shared.isDeviceBlocked(address: device2.id)
                
                // Connected devices first
                if device1.isConnected != device2.isConnected {
                    return device1.isConnected
                }
                // Then non-blocked before blocked
                if isBlocked1 != isBlocked2 {
                    return !isBlocked1
                }
                // Finally alphabetical
                return device1.name.localizedCaseInsensitiveCompare(device2.name) == .orderedAscending
            }
            
            for device in sortedDevices {
                let deviceItem = createDeviceMenuItem(for: device)
                menu.addItem(deviceItem)
            }
        }
        
        menu.addItem(NSMenuItem.separator())
        
        // Bluesnooze Mode
        let bluesnoozeItem = NSMenuItem(
            title: "Bluesnooze Mode",
            action: #selector(toggleBluesnooze),
            keyEquivalent: ""
        )
        bluesnoozeItem.target = self
        bluesnoozeItem.state = DevicePreferences.shared.isBluesnoozeEnabled ? .on : .off
        if let icon = NSImage(systemSymbolName: "moon.zzz.fill", accessibilityDescription: "Bluesnooze") {
            bluesnoozeItem.image = icon
        }
        menu.addItem(bluesnoozeItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Bluetooth Settings
        let settingsItem = NSMenuItem(
            title: "Bluetooth Settings…",
            action: #selector(openBluetoothSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // BlueControl Section
        let blueControlHeader = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        blueControlHeader.isEnabled = false
        blueControlHeader.view = createSectionHeaderView(title: "BlueControl")
        menu.addItem(blueControlHeader)
        
        // Launch at Login
        let launchAtLoginItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        launchAtLoginItem.target = self
        launchAtLoginItem.state = DevicePreferences.shared.launchAtLogin ? .on : .off
        menu.addItem(launchAtLoginItem)
        
        // Quit
        let quitItem = NSMenuItem(
            title: "Quit BlueControl",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    private func createBluetoothToggleView() -> NSView {
        let width: CGFloat = 280
        let view = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 32))
        
        // Label
        let label = NSTextField(labelWithString: "Bluetooth")
        label.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        label.frame = NSRect(x: 14, y: 6, width: 150, height: 20)
        label.textColor = .labelColor
        view.addSubview(label)
        
        // Custom toggle pill (like macOS Control Center)
        let isOn = bluetoothManager.isBluetoothEnabled
        let toggleWidth: CGFloat = 50
        let toggleHeight: CGFloat = 26
        let toggleX = width - toggleWidth - 14
        
        let background = NSView(frame: NSRect(x: toggleX, y: 3, width: toggleWidth, height: toggleHeight))
        background.wantsLayer = true
        background.layer?.cornerRadius = toggleHeight / 2
        background.layer?.backgroundColor = isOn ? NSColor.systemBlue.cgColor : NSColor.systemGray.withAlphaComponent(0.3).cgColor
        
        // Knob
        let knobSize: CGFloat = 22
        let knobX: CGFloat = isOn ? (toggleWidth - knobSize - 2) : 2
        let knob = NSView(frame: NSRect(x: knobX, y: 2, width: knobSize, height: knobSize))
        knob.wantsLayer = true
        knob.layer?.cornerRadius = knobSize / 2
        knob.layer?.backgroundColor = NSColor.white.cgColor
        knob.layer?.shadowColor = NSColor.black.cgColor
        knob.layer?.shadowOpacity = 0.2
        knob.layer?.shadowOffset = CGSize(width: 0, height: -1)
        knob.layer?.shadowRadius = 2
        background.addSubview(knob)
        
        view.addSubview(background)
        
        // Store references for dynamic updates
        self.toggleBackground = background
        self.toggleKnob = knob
        
        // Click gesture on the entire view
        let clickGesture = NSClickGestureRecognizer(target: self, action: #selector(toggleBluetooth))
        view.addGestureRecognizer(clickGesture)
        
        return view
    }
    
    /// Animate the toggle to reflect current Bluetooth state
    private func updateToggleAppearance(animated: Bool = true) {
        guard let background = toggleBackground, let knob = toggleKnob else { return }
        
        let isOn = bluetoothManager.isBluetoothEnabled
        let toggleWidth: CGFloat = 50
        let knobSize: CGFloat = 22
        let knobX: CGFloat = isOn ? (toggleWidth - knobSize - 2) : 2
        
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                
                background.layer?.backgroundColor = isOn ? NSColor.systemBlue.cgColor : NSColor.systemGray.withAlphaComponent(0.3).cgColor
                knob.animator().frame.origin.x = knobX
            }
        } else {
            background.layer?.backgroundColor = isOn ? NSColor.systemBlue.cgColor : NSColor.systemGray.withAlphaComponent(0.3).cgColor
            knob.frame.origin.x = knobX
        }
    }
    
    // MARK: - Menu Item Factories
    
    private func createDeviceMenuItem(for device: BluetoothDevice) -> NSMenuItem {
        let isBlocked = DevicePreferences.shared.isDeviceBlocked(address: device.id)
        
        let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        
        // Create custom view for the device row
        let rowView = createDeviceRowView(device: device, isBlocked: isBlocked)
        item.view = rowView
        
        // Create submenu for device actions
        let submenu = NSMenu()
        
        // Connect/Disconnect action
        if device.isConnected {
            let disconnectItem = NSMenuItem(
                title: "Disconnect",
                action: #selector(disconnectDevice(_:)),
                keyEquivalent: ""
            )
            disconnectItem.target = self
            disconnectItem.representedObject = device.id
            submenu.addItem(disconnectItem)
        } else {
            let connectItem = NSMenuItem(
                title: "Connect",
                action: #selector(connectDevice(_:)),
                keyEquivalent: ""
            )
            connectItem.target = self
            connectItem.representedObject = device.id
            submenu.addItem(connectItem)
        }
        
        submenu.addItem(NSMenuItem.separator())
        
        // Block auto-connect toggle
        let blockItem = NSMenuItem(
            title: "Block Auto-Connect",
            action: #selector(toggleDeviceBlocked(_:)),
            keyEquivalent: ""
        )
        blockItem.target = self
        blockItem.representedObject = device.id
        blockItem.state = isBlocked ? .on : .off
        submenu.addItem(blockItem)
        
        item.submenu = submenu
        
        return item
    }
    
    private func createSectionHeaderView(title: String) -> NSView {
        let width: CGFloat = 280
        let height: CGFloat = 24
        let view = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        
        let label = NSTextField(labelWithString: title)
        label.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .secondaryLabelColor
        // Align with device names (circleX + circleSize + padding = 10 + 30 + 10 = 50, but header should be at 14)
        label.frame = NSRect(x: 14, y: (height - 16) / 2, width: width - 28, height: 16)
        view.addSubview(label)
        
        return view
    }
    
    private func createDeviceRowView(device: BluetoothDevice, isBlocked: Bool) -> NSView {
        let width: CGFloat = 280
        let height: CGFloat = 36
        let view = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        
        // Icon with circular background (like native Bluetooth menu)
        let circleSize: CGFloat = 30
        let circleX: CGFloat = 10
        let circleY: CGFloat = (height - circleSize) / 2
        
        let circleView = NSView(frame: NSRect(x: circleX, y: circleY, width: circleSize, height: circleSize))
        circleView.wantsLayer = true
        circleView.layer?.cornerRadius = circleSize / 2
        
        // Background color matching native style
        if device.isConnected {
            circleView.layer?.backgroundColor = NSColor.systemBlue.cgColor
        } else {
            circleView.layer?.backgroundColor = NSColor(white: 0.25, alpha: 1.0).cgColor
        }
        
        view.addSubview(circleView)
        
        // SF Symbol icon inside the circle - use NSImageView with template rendering
        let iconSize: CGFloat = 16
        let iconView = NSImageView(frame: NSRect(
            x: (circleSize - iconSize) / 2,
            y: (circleSize - iconSize) / 2,
            width: iconSize,
            height: iconSize
        ))
        
        if let symbolImage = createDeviceIcon(for: device.deviceType) {
            iconView.image = symbolImage
            iconView.contentTintColor = .white
        }
        
        circleView.addSubview(iconView)
        
        // Device name label
        let labelX: CGFloat = circleX + circleSize + 10
        let label = NSTextField(labelWithString: device.name)
        label.font = NSFont.systemFont(ofSize: 14)
        label.textColor = device.isConnected ? .labelColor : .secondaryLabelColor
        label.frame = NSRect(x: labelX, y: (height - 18) / 2, width: 175, height: 18)
        label.lineBreakMode = .byTruncatingTail
        view.addSubview(label)
        
        // Blocked indicator
        if isBlocked {
            let blockedLabel = NSTextField(labelWithString: "🚫")
            blockedLabel.font = NSFont.systemFont(ofSize: 14)
            blockedLabel.frame = NSRect(x: width - 50, y: (height - 18) / 2, width: 22, height: 18)
            blockedLabel.alignment = .center
            view.addSubview(blockedLabel)
        }
        
        // Submenu arrow indicator
        let arrowLabel = NSTextField(labelWithString: "›")
        arrowLabel.font = NSFont.systemFont(ofSize: 18, weight: .regular)
        arrowLabel.textColor = .tertiaryLabelColor
        arrowLabel.frame = NSRect(x: width - 24, y: (height - 20) / 2, width: 16, height: 20)
        arrowLabel.alignment = .center
        view.addSubview(arrowLabel)
        
        return view
    }
    
    /// Create a properly configured device icon
    private func createDeviceIcon(for deviceType: BluetoothDevice.DeviceType) -> NSImage? {
        let symbolName = sfSymbolNameForDeviceType(deviceType)
        
        // Use accessibilityDescription to create the base image
        guard let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: deviceType.rawValue) else {
            // Fallback to a basic circle if symbol not found
            return NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "device")
        }
        
        // Configure for good visibility at small size
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular, scale: .medium)
        let configuredImage = image.withSymbolConfiguration(config) ?? image
        
        // Template mode allows contentTintColor to work
        configuredImage.isTemplate = true
        return configuredImage
    }
    
    private func sfSymbolNameForDeviceType(_ type: BluetoothDevice.DeviceType) -> String {
        switch type {
        case .airpods:
            return "airpodspro"
        case .headphones:
            return "headphones"
        case .speaker:
            return "hifispeaker"
        case .keyboard:
            return "keyboard"
        case .mouse:
            return "computermouse"
        case .trackpad:
            return "rectangle.and.hand.point.up.left"
        case .gameController:
            return "gamecontroller"
        case .phone:
            return "iphone.gen1"
        case .computer:
            return "laptopcomputer"
        case .other:
            return "circle.dotted"
        }
    }
    
    
    // MARK: - NSMenuDelegate
    
    func menuWillOpen(_ menu: NSMenu) {
        // Refresh devices and rebuild menu when opening
        bluetoothManager.refreshDevices()
        bluetoothManager.updateBluetoothState()
        buildMenu()
    }
    
    // MARK: - Actions
    
    @objc private func toggleBluetooth() {
        let wasEnabled = bluetoothManager.isBluetoothEnabled
        bluetoothManager.toggleBluetooth()
        
        // Poll for state change - turning ON takes longer than turning OFF
        let maxAttempts = 10
        var attempts = 0
        
        func checkAndUpdate() {
            attempts += 1
            self.bluetoothManager.updateBluetoothState()
            
            // Check if state actually changed
            let isNowEnabled = self.bluetoothManager.isBluetoothEnabled
            if isNowEnabled != wasEnabled || attempts >= maxAttempts {
                // State changed or max attempts reached, update UI
                self.updateToggleAppearance(animated: true)
            } else {
                // State hasn't changed yet, check again
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    checkAndUpdate()
                }
            }
        }
        
        // Start checking after initial delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            checkAndUpdate()
        }
    }
    
    @objc private func toggleBluesnooze() {
        DevicePreferences.shared.isBluesnoozeEnabled.toggle()
        buildMenu()
    }
    
    @objc private func toggleLaunchAtLogin() {
        DevicePreferences.shared.launchAtLogin.toggle()
        buildMenu()
    }
    
    @objc private func disconnectDevice(_ sender: NSMenuItem) {
        guard let address = sender.representedObject as? String else { return }
        bluetoothManager.disconnectDevice(address: address)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.buildMenu()
        }
    }
    
    @objc private func connectDevice(_ sender: NSMenuItem) {
        guard let address = sender.representedObject as? String else { return }
        bluetoothManager.connectDevice(address: address)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.buildMenu()
        }
    }
    
    @objc private func toggleDeviceBlocked(_ sender: NSMenuItem) {
        guard let address = sender.representedObject as? String else { return }
        DevicePreferences.shared.toggleDeviceBlocked(address: address)
        
        // If blocking and device is connected, offer to disconnect
        if DevicePreferences.shared.isDeviceBlocked(address: address) {
            if let device = bluetoothManager.pairedDevices.first(where: { $0.id == address }),
               device.isConnected {
                bluetoothManager.disconnectDevice(address: address)
            }
        }
        
        buildMenu()
    }
    
    @objc private func openBluetoothSettings() {
        // Open System Settings > Bluetooth on macOS Ventura+
        if let url = URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
