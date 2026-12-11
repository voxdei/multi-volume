import Foundation

struct OutputDevice: Equatable {
    let name: String
    let hasVolume: Bool
}

struct AudioOutput: Equatable {
    let name: String
    let isMulti: Bool
    let devices: [OutputDevice]
}

struct VolumeState: Equatable {
    let output: AudioOutput
    let level: Float
    let muted: Bool
}

enum VolumeStep {
    case up, down
}

/// Access to the audio hardware. Adapters: CoreAudioOutput (app), FakeAudio (tests).
protocol OutputAudio: AnyObject {
    /// Default output, with its devices when it is a multi-output device.
    func defaultOutput() -> AudioOutput
    /// Volumes of the settable devices of the default multi-output device; empty otherwise.
    func volumes() -> [Float]
    /// Sets every settable device of the default multi-output device.
    func setVolume(_ value: Float)
    func observeDefaultOutput(_ onChange: @escaping () -> Void)
}

/// Global volume of the default multi-output device: 16 steps, mute kept in memory,
/// level read from the loudest device.
/// The verbs return the new state, or do nothing and return nil when the default
/// output is not a multi-output device.
final class MultiOutputVolume {
    private let audio: OutputAudio
    private let steps: Float = 16
    private var level: Float = 0.5
    private var muted = false

    init(audio: OutputAudio, onOutputChange: @escaping (VolumeState) -> Void) {
        self.audio = audio
        audio.observeDefaultOutput { [weak self] in
            guard let self else { return }
            onOutputChange(self.state)
        }
    }

    var state: VolumeState {
        syncLevel()
        return VolumeState(output: audio.defaultOutput(), level: level, muted: muted)
    }

    func step(_ direction: VolumeStep) -> VolumeState? {
        syncLevel()
        let notch = (level * steps).rounded() + (direction == .up ? 1 : -1)
        return change(level: min(steps, max(0, notch)) / steps, muted: false)
    }

    func set(_ newLevel: Float) -> VolumeState? {
        change(level: min(1, max(0, newLevel)), muted: false)
    }

    func toggleMute() -> VolumeState? {
        change(level: level, muted: !muted)
    }

    // When muted the devices are at 0: keep the previous level.
    private func syncLevel() {
        if !muted, let loudest = audio.volumes().max() { level = loudest }
    }

    private func change(level newLevel: Float, muted newMuted: Bool) -> VolumeState? {
        let output = audio.defaultOutput()
        guard output.isMulti else { return nil }
        level = newLevel
        muted = newMuted
        audio.setVolume(muted ? 0 : level)
        return VolumeState(output: output, level: level, muted: muted)
    }
}
