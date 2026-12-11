// Tests de MultiOutputVolume, contre un faux matériel audio.

import Foundation

final class FakeAudio: OutputAudio {
    var output = AudioOutput(name: "Multi", isMulti: true,
                             devices: [OutputDevice(name: "A", hasVolume: true), OutputDevice(name: "B", hasVolume: true)])
    var deviceVolumes: [Float] = [0.5, 0.25]
    var written: [Float] = []
    var observer: (() -> Void)?

    func defaultOutput() -> AudioOutput { output }
    func volumes() -> [Float] { output.isMulti ? deviceVolumes : [] }
    func setVolume(_ value: Float) {
        written.append(value)
        deviceVolumes = deviceVolumes.map { _ in value }
    }
    func observeDefaultOutput(_ onChange: @escaping () -> Void) { observer = onChange }
}

var failures = 0

func check(_ ok: Bool, _ name: String) {
    print((ok ? "ok    " : "FAIL  ") + name)
    if !ok { failures += 1 }
}

func make(_ audio: FakeAudio = FakeAudio()) -> (MultiOutputVolume, FakeAudio) {
    (MultiOutputVolume(audio: audio) { _ in }, audio)
}

do {
    let (volume, _) = make()
    check(volume.state.level == 0.5, "state reads the loudest device")
}
do {
    let (volume, audio) = make()
    let state = volume.step(.up)
    check(state?.level == 9 / 16 && audio.written == [9 / 16], "step up adds one notch on every device")
}
do {
    let (volume, audio) = make()
    audio.deviceVolumes = [0.51, 0.1]
    check(volume.step(.up)?.level == 9 / 16, "step snaps to the notch grid")
}
do {
    let (volume, audio) = make()
    audio.deviceVolumes = [0, 0]
    check(volume.step(.down)?.level == 0, "step down stops at 0")
    audio.deviceVolumes = [1, 1]
    check(volume.step(.up)?.level == 1, "step up stops at 1")
}
do {
    let (volume, audio) = make()
    audio.deviceVolumes = [0.75, 0.75]
    check(volume.step(.up)?.level == 13 / 16, "step starts from an outside volume change")
}
do {
    let (volume, audio) = make()
    let muted = volume.toggleMute()
    check(muted?.muted == true && muted?.level == 0.5 && audio.written == [0], "mute sets devices to 0, keeps the level")
    check(volume.state.level == 0.5, "state while muted keeps the level")
    let unmuted = volume.toggleMute()
    check(unmuted?.muted == false && audio.written.last == 0.5, "unmute restores the level")
}
do {
    let (volume, audio) = make()
    _ = volume.toggleMute()
    let state = volume.step(.up)
    check(state?.muted == false && audio.written.last == 9 / 16, "step while muted unmutes")
}
do {
    let (volume, audio) = make()
    check(volume.set(1.4)?.level == 1 && volume.set(-1)?.level == 0 && audio.written == [1, 0], "set clamps to 0...1")
}
do {
    let audio = FakeAudio()
    audio.output = AudioOutput(name: "Haut-parleurs", isMulti: false, devices: [])
    let (volume, _) = make(audio)
    let results = [volume.step(.up), volume.set(0.3), volume.toggleMute()]
    check(results.allSatisfy { $0 == nil } && audio.written.isEmpty, "not a multi-output: does nothing")
}
do {
    let audio = FakeAudio()
    var seen: VolumeState?
    let volume = MultiOutputVolume(audio: audio) { seen = $0 }
    audio.output = AudioOutput(name: "Autre", isMulti: false, devices: [])
    withExtendedLifetime(volume) { audio.observer?() }
    check(seen?.output.name == "Autre", "output change sends the new state")
}

print(failures == 0 ? "\nAll tests pass." : "\n\(failures) test(s) failed.")
exit(failures == 0 ? 0 : 1)
