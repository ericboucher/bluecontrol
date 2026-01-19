import Cocoa
import IOBluetooth

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarController: StatusBarController?
    var sleepObserver: SleepObserver?
    var bluetoothManager: BluetoothManager?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        bluetoothManager = BluetoothManager()
        sleepObserver = SleepObserver(bluetoothManager: bluetoothManager!)
        statusBarController = StatusBarController(
            bluetoothManager: bluetoothManager!,
            sleepObserver: sleepObserver!
        )
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        sleepObserver?.stopObserving()
    }
}
