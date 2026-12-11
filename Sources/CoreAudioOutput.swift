import CoreAudio

/// CoreAudio adapter for OutputAudio.
final class CoreAudioOutput: OutputAudio {
    func defaultOutput() -> AudioOutput {
        let id = defaultOutputDevice()
        let multi = isMultiOutput(id)
        let devices = multi ? subDevices(id).map {
            OutputDevice(name: deviceName($0), hasVolume: !volumeElements($0).isEmpty)
        } : []
        return AudioOutput(name: deviceName(id), isMulti: multi, devices: devices)
    }

    func volumes() -> [Float] {
        targets().compactMap(deviceVolume)
    }

    func setVolume(_ value: Float) {
        for device in targets() { setDeviceVolume(device, value) }
    }

    func observeDefaultOutput(_ onChange: @escaping () -> Void) {
        var addr = address(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &addr, DispatchQueue.main) { _, _ in
            onChange()
        }
    }

    // Real devices of the multi-output device that have a settable volume.
    private func targets() -> [AudioObjectID] {
        let id = defaultOutputDevice()
        guard isMultiOutput(id) else { return [] }
        return subDevices(id).filter { !volumeElements($0).isEmpty }
    }
}

// MARK: - CoreAudio helpers

private let kMain: AudioObjectPropertyElement = 0

private func address(_ sel: AudioObjectPropertySelector,
             _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
             _ element: AudioObjectPropertyElement = kMain) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: sel, mScope: scope, mElement: element)
}

private func defaultOutputDevice() -> AudioObjectID {
    var addr = address(kAudioHardwarePropertyDefaultOutputDevice)
    var id = AudioObjectID(0)
    var size = UInt32(MemoryLayout<AudioObjectID>.size)
    AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
    return id
}

private func deviceName(_ id: AudioObjectID) -> String {
    var addr = address(kAudioObjectPropertyName)
    var name: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &name) == noErr, let n = name else {
        return String(format: NSLocalizedString("Device %u", comment: ""), id)
    }
    return n.takeRetainedValue() as String
}

private func isMultiOutput(_ id: AudioObjectID) -> Bool {
    guard id != 0 else { return false }
    var addr = address(kAudioDevicePropertyTransportType)
    var t: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &t)
    return t == UInt32(kAudioDeviceTransportTypeAggregate)
}

private func subDevices(_ id: AudioObjectID) -> [AudioObjectID] {
    var addr = address(kAudioAggregateDevicePropertyActiveSubDeviceList)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(id, &addr, 0, nil, &size) == noErr, size > 0 else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &ids) == noErr else { return [] }
    return ids
}

private func isSettable(_ id: AudioObjectID, _ sel: AudioObjectPropertySelector, _ el: AudioObjectPropertyElement) -> Bool {
    var addr = address(sel, kAudioObjectPropertyScopeOutput, el)
    guard AudioObjectHasProperty(id, &addr) else { return false }
    var settable: DarwinBoolean = false
    return AudioObjectIsPropertySettable(id, &addr, &settable) == noErr && settable.boolValue
}

/// Channels with a settable volume: the main channel if it exists,
/// else the preferred stereo channels (left/right).
private func volumeElements(_ id: AudioObjectID) -> [AudioObjectPropertyElement] {
    if isSettable(id, kAudioDevicePropertyVolumeScalar, kMain) { return [kMain] }
    var addr = address(kAudioDevicePropertyPreferredChannelsForStereo, kAudioObjectPropertyScopeOutput)
    var chans: [UInt32] = [1, 2]
    var size = UInt32(MemoryLayout<UInt32>.size * 2)
    AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &chans)
    return chans.filter { isSettable(id, kAudioDevicePropertyVolumeScalar, $0) }
}

private func deviceVolume(_ id: AudioObjectID) -> Float? {
    let els = volumeElements(id)
    guard !els.isEmpty else { return nil }
    var total: Float32 = 0
    for el in els {
        var addr = address(kAudioDevicePropertyVolumeScalar, kAudioObjectPropertyScopeOutput, el)
        var v: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &v)
        total += v
    }
    return total / Float32(els.count)
}

private func setDeviceVolume(_ id: AudioObjectID, _ value: Float) {
    for el in volumeElements(id) {
        var addr = address(kAudioDevicePropertyVolumeScalar, kAudioObjectPropertyScopeOutput, el)
        var v = Float32(value)
        AudioObjectSetPropertyData(id, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &v)
    }
}
