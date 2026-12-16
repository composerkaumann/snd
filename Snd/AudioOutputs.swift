import CoreAudio
import Foundation

struct AudioOutput {
    let id: AudioDeviceID
    let uid: String
    let name: String
}

enum AudioOutputs {
    static func selectedIndex(in outputs: [AudioOutput], preferredUID: String?, current: AudioDeviceID?) -> Int? {
        outputs.firstIndex { $0.uid == preferredUID } ?? outputs.firstIndex { $0.id == current }
    }

    private static let system = AudioObjectID(kAudioObjectSystemObject)

    static func list() throws -> [AudioOutput] {
        try list(retries: 2)
    }

    private static func list(retries: Int) throws -> [AudioOutput] {
        var address = property(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        try check(AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size))
        let idSize = UInt32(MemoryLayout<AudioDeviceID>.stride)
        guard size >= idSize else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size / idSize))
        let status = ids.withUnsafeMutableBufferPointer { buffer in
            AudioObjectGetPropertyData(system, &address, 0, nil, &size, buffer.baseAddress!)
        }
        if status == kAudioHardwareBadPropertySizeError, retries > 0 {
            return try list(retries: retries - 1)
        }
        try check(status)

        return ids.prefix(Int(size / idSize)).compactMap { id -> AudioOutput? in
            guard isSelectable(id),
                  let uid = try? stringProperty(kAudioDevicePropertyDeviceUID, of: id),
                  let name = try? stringProperty(kAudioObjectPropertyName, of: id)
            else { return nil }
            return AudioOutput(id: id, uid: uid, name: name)
        }.sorted { left, right in
            let order = left.name.localizedStandardCompare(right.name)
            return order == .orderedSame ? left.uid < right.uid : order == .orderedAscending
        }
    }

    static func observeChanges(_ update: @escaping @MainActor @Sendable () -> Void) -> () -> Void {
        let listener: AudioObjectPropertyListenerBlock = { _, _ in
            Task { @MainActor in update() }
        }
        let selectors = [kAudioHardwarePropertyDevices, kAudioHardwarePropertyDefaultOutputDevice]
        let registered = selectors.filter { selector in
            var address = property(selector)
            let status = AudioObjectAddPropertyListenerBlock(system, &address, .main, listener)
            if status != noErr {
                NSLog("Core Audio listener %u failed (%d)", selector, status)
            }
            return status == noErr
        }
        // Keep the picker up to date even if Core Audio rejects a subscription.
        let fallback: Task<Void, Never>? = registered.count == selectors.count ? nil : Task {
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
                await update()
            }
        }
        return {
            fallback?.cancel()
            for selector in registered {
                var address = property(selector)
                AudioObjectRemovePropertyListenerBlock(system, &address, .main, listener)
            }
        }
    }

    static func current() throws -> AudioDeviceID {
        try integerProperty(kAudioHardwarePropertyDefaultOutputDevice, of: system)
    }

    static func select(uid: String) throws -> (name: String, changed: Bool) {
        guard let output = try list().first(where: { $0.uid == uid }) else {
            throw AudioError.deviceUnavailable
        }
        return (name: output.name, changed: try select(output))
    }

    @discardableResult
    static func select(_ output: AudioOutput) throws -> Bool {
        guard isSelectable(output.id),
              (try? stringProperty(kAudioDevicePropertyDeviceUID, of: output.id)) == output.uid
        else { throw AudioError.deviceUnavailable }

        if try current() == output.id { return false }

        var address = property(kAudioHardwarePropertyDefaultOutputDevice)
        var id = output.id
        let size = UInt32(MemoryLayout.size(ofValue: id))
        // Both callers run this synchronous wait outside the AppKit event loop.
        let signal = DispatchSemaphore(value: 0)
        let queue = DispatchQueue.global(qos: .userInitiated)
        let listener: AudioObjectPropertyListenerBlock = { _, _ in signal.signal() }
        try check(AudioObjectAddPropertyListenerBlock(system, &address, queue, listener))
        defer { AudioObjectRemovePropertyListenerBlock(system, &address, queue, listener) }
        try check(AudioObjectSetPropertyData(system, &address, 0, nil, size, &id))
        try confirmSelection(matches: { try current() == id }, wait: { signal.wait(timeout: $0) })
        return true
    }

    static func confirmSelection(
        matches: () throws -> Bool, wait: (DispatchTime) -> DispatchTimeoutResult
    ) throws {
        let deadline = DispatchTime.now() + .seconds(2)
        while try !matches() {
            if DispatchTime.now() >= deadline || wait(deadline) == .timedOut {
                guard try matches() else { throw AudioError.selectionFailed }
                return
            }
        }
    }

    private static func isSelectable(_ id: AudioDeviceID) -> Bool {
        let outputScope = kAudioObjectPropertyScopeOutput
        return (try? integerProperty(kAudioDevicePropertyDeviceIsAlive, of: id)) == 1
            && (try? integerProperty(
                kAudioDevicePropertyDeviceCanBeDefaultDevice, of: id, scope: outputScope
            )) == 1
    }

    private static func property(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain
        )
    }

    private static func integerProperty(
        _ selector: AudioObjectPropertySelector,
        of id: AudioObjectID,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) throws -> UInt32 {
        var address = property(selector, scope: scope)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout.size(ofValue: value))
        try check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value))
        return value
    }

    private static func stringProperty(
        _ selector: AudioObjectPropertySelector, of id: AudioObjectID
    ) throws -> String {
        var address = property(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout.size(ofValue: value))
        try check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value))
        guard let value else { throw AudioError.deviceUnavailable }
        return value.takeRetainedValue() as String
    }

    private static func check(_ status: OSStatus) throws {
        guard status == noErr else { throw AudioError.coreAudio(status) }
    }
}

private enum AudioError: LocalizedError {
    case coreAudio(OSStatus)
    case deviceUnavailable
    case selectionFailed

    var errorDescription: String? {
        switch self {
        case .coreAudio(let status): SndLanguage.text("Core Audio error (%d).", status)
        case .deviceUnavailable: SndLanguage.text("The selected output is no longer available.")
        case .selectionFailed: SndLanguage.text("macOS did not confirm the output change.")
        }
    }
}
