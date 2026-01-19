# BlueControl

A lightweight macOS menu bar utility for advanced Bluetooth device management.

<p align="center">
  <img src="screenshot.png" alt="BlueControl Menu Bar" width="300">
</p>

## Features

### 🚫 Block Auto-Connect
Select specific Bluetooth devices that should **not** automatically connect to your Mac. Perfect for:
- Headphones shared between your Mac and phone
- Speakers that keep hijacking audio
- Any device you want to connect manually

### 😴 Bluesnooze Mode
Automatically disables Bluetooth when your Mac goes to sleep and re-enables it when waking up. This prevents:
- Sleeping Mac from stealing audio from your phone
- Unwanted device connections while Mac is closed
- Battery drain from constant Bluetooth reconnection attempts

Inspired by [Bluesnooze](https://github.com/odlp/bluesnooze).

## Installation

### Build from Source

1. Clone this repository:
   ```bash
   git clone https://github.com/yourusername/bluecontrol.git
   cd bluecontrol
   ```

2. Open in Xcode:
   ```bash
   open BlueControl.xcodeproj
   ```

3. Build and run (⌘R)

### Requirements

- macOS 13.0 (Ventura) or later
- Xcode 15.0 or later (for building)

## Usage

### Menu Bar Icon
BlueControl lives in your menu bar. Click the antenna icon to access all features.

### Bluetooth Toggle
Quickly turn Bluetooth on/off from the menu.

### Device List
View all paired devices with their connection status:
- ● Connected
- ○ Disconnected

Click on any device to:
- Connect/Disconnect
- Block/Allow auto-connect

### Block Auto-Connect
Check the devices you want to block from auto-connecting. When checked:
- The device won't automatically connect
- If currently connected, it will be disconnected
- You can still manually connect when needed

### Bluesnooze Mode
Enable/disable the sleep-aware Bluetooth management:
- **Enabled**: Bluetooth turns off when Mac sleeps, on when it wakes
- **Disabled**: Bluetooth state is not affected by sleep

### Keyboard Shortcuts
- `⌘B` - Toggle Bluetooth
- `⌘S` - Toggle Bluesnooze Mode
- `⌘D` - Disconnect all blocked devices
- `⌘R` - Refresh device list
- `⌘Q` - Quit BlueControl

## How It Works

### Block Auto-Connect
BlueControl monitors your blocked device list and automatically disconnects these devices when they try to connect. This works by:
1. Storing blocked device addresses in UserDefaults
2. Periodically checking connected devices
3. Disconnecting any blocked device that connects
4. Especially effective after wake (when devices try to reconnect)

### Bluesnooze Mode
Uses macOS system notifications to detect sleep/wake events:
1. `NSWorkspace.willSleepNotification` - Turns off Bluetooth
2. `NSWorkspace.didWakeNotification` - Turns Bluetooth back on
3. Also handles screen sleep for clamshell mode

## Privacy & Permissions

BlueControl requires:
- **Bluetooth access**: To manage Bluetooth devices and power state

The app does NOT:
- Collect any personal data
- Send any information over the network
- Access any files on your system

## Known Limitations

- Cannot selectively prevent *pairing* (only auto-connect after pairing)
- Some devices may reconnect briefly before being disconnected
- Not compatible with "Allow your Apple Watch to unlock your Mac" feature (same as Bluesnooze)

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see [LICENSE](LICENSE) for details.

## Acknowledgments

- [Bluesnooze](https://github.com/odlp/bluesnooze) by Oliver Peate for the sleep/wake Bluetooth concept
- Apple's IOBluetooth framework documentation
