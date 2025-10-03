//
//  BluetoothManager.swift
//  RowingPal_Project
//
//  Created by Joel Bevenour on 2/3/25.
//  Using Mourad KIRAT's CoreBluetooth tutorial on 23/02/2024.

import CoreBluetooth




/*class BluetoothManager: NSObject, CBCentralManagerDelegate, ObservableObject {
    @Published var isBluetoothEnabled = false
    @Published var discoveredPeripherals = [CBPeripheral]()

    private var centralManager: CBCentralManager!

    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
        
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        
        switch central.state {
                case .poweredOn:
                    isBluetoothEnabled = true
                    centralManager.scanForPeripherals(withServices: nil, options: nil)
                    print(discoveredPeripherals)
                case .poweredOff:
                    isBluetoothEnabled = false
                    centralManager.stopScan()
                default:
                    isBluetoothEnabled = false
                }
       /* if central.state == .poweredOn {
            isBluetoothEnabled = true
            centralManager.scanForPeripherals(withServices: nil, options: nil)
        } else {
            isBluetoothEnabled = false
        }
    */
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        if !discoveredPeripherals.contains(where: { $0.identifier == peripheral.identifier }) {
            discoveredPeripherals.append(peripheral)
        }
    }

    func toggleBluetooth() {
        if centralManager.state == .poweredOn {
            centralManager.stopScan()
            centralManager = nil
        } else {
            print("Scanning for peripherals")
            centralManager.scanForPeripherals(withServices: nil, options: nil)
            isBluetoothEnabled = true
        }
    }
}
*/
