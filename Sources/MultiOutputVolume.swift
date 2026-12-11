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

/// Accès au matériel audio. Adaptateurs : CoreAudioOutput (app), FakeAudio (tests).
protocol OutputAudio: AnyObject {
    /// Sortie par défaut, avec ses appareils quand c'est une sortie multiple.
    func defaultOutput() -> AudioOutput
    /// Volumes des appareils réglables de la sortie multiple par défaut ; vide sinon.
    func volumes() -> [Float]
    /// Règle tous les appareils réglables de la sortie multiple par défaut.
    func setVolume(_ value: Float)
    func observeDefaultOutput(_ onChange: @escaping () -> Void)
}

/// Volume global de la sortie multiple par défaut : 16 crans, muet gardé en mémoire,
/// niveau lu sur l'appareil le plus fort.
/// Les verbes renvoient le nouvel état, ou nil sans rien faire quand la sortie
/// par défaut n'est pas une sortie multiple.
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

    // En muet les appareils sont à 0 : on garde le niveau d'avant.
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
