//
//  BlueControl-Bridging-Header.h
//  BlueControl
//
//  Bridging header to expose private IOBluetooth functions
//

#ifndef BlueControl_Bridging_Header_h
#define BlueControl_Bridging_Header_h

// Private IOBluetooth functions for controlling Bluetooth power state
// These are used by Bluesnooze and other utilities
int IOBluetoothPreferenceGetControllerPowerState(void);
void IOBluetoothPreferenceSetControllerPowerState(int state);

#endif /* BlueControl_Bridging_Header_h */
