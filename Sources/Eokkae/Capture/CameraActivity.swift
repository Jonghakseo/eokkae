import CoreMediaIO

/// Asks the system whether a camera is running in any process.
/// `AVCaptureDevice.isInUseByAnotherApplication` stays false while other apps stream from the built-in camera,
/// so it cannot tell. The answer here includes this process too, so it only speaks about the others
/// while Eokkae's own session is stopped.
enum CameraActivity {
    /// Nil when the camera is not found among the system's devices or the query fails.
    static func isRunningSomewhere(uniqueID: String) -> Bool? {
        guard let device = deviceID(forUniqueID: uniqueID) else { return nil }
        return uint32(kCMIODevicePropertyDeviceIsRunningSomewhere, of: device).map { $0 != 0 }
    }

    private static func deviceID(forUniqueID uniqueID: String) -> CMIOObjectID? {
        var address = globalAddress(kCMIOHardwarePropertyDevices)
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, &size) == noErr else {
            return nil
        }
        var devices = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, size, &used, &devices) == noErr else {
            return nil
        }
        return devices.first { uid(of: $0) == uniqueID }
    }

    private static func uid(of device: CMIOObjectID) -> String? {
        var address = globalAddress(kCMIODevicePropertyDeviceUID)
        var uid: Unmanaged<CFString>?
        var used: UInt32 = 0
        let status = CMIOObjectGetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Unmanaged<CFString>?>.size), &used, &uid)
        guard status == noErr, let uid else { return nil }
        return uid.takeRetainedValue() as String
    }

    private static func uint32(_ selector: Int, of device: CMIOObjectID) -> UInt32? {
        var address = globalAddress(selector)
        var value: UInt32 = 0
        var used: UInt32 = 0
        let status = CMIOObjectGetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &used, &value)
        return status == noErr ? value : nil
    }

    private static func globalAddress(_ selector: Int) -> CMIOObjectPropertyAddress {
        CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(selector),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
    }
}
