import Foundation
import Observation
import QuartzCore

/// Spelar upp en låt som den är, så att man kan lyssna på den innan den sparas.
/// Tonerna går samma väg som i Lyssna-läget: till pianot eller enheten enligt inställningen.
@MainActor
@Observable
final class SongPreviewPlayer {

    /// Vilken låt som spelas, eller nil när det är tyst.
    private(set) var playingID: Int?
    /// Hur långt låten har kommit, 0–1.
    private(set) var progress: Double = 0

    @ObservationIgnored private let sound = SoundEngine.shared
    @ObservationIgnored private var midi: MIDIManager?
    @ObservationIgnored private var toPiano = false
    @ObservationIgnored private var toDevice = true
    @ObservationIgnored private var notes: [Note] = []
    @ObservationIgnored private var next = 0
    /// Toner som klingar just nu och när de ska släppas.
    @ObservationIgnored private var sounding: [(pitch: Int, end: Double)] = []
    @ObservationIgnored private var songStart = 0.0
    @ObservationIgnored private var songEnd = 0.0
    @ObservationIgnored private var clockStart = 0.0
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var linkTarget: DisplayLinkTarget?

    /// Startar låten, eller stoppar den om det är den som redan spelas.
    func toggle(_ song: Song, id: Int = 0, midi: MIDIManager, settings: AppSettings) {
        let wasPlaying = playingID == id
        stop()
        guard !wasPlaying else { return }

        let sorted = song.notes.sorted { $0.start < $1.start }
        guard let first = sorted.first else { return }
        notes = sorted
        next = 0
        // Hoppa över tystnad i början, så att låten hörs direkt.
        songStart = first.start
        songEnd = max(first.end, sorted.map(\.end).max() ?? first.end)
        clockStart = CACurrentMediaTime()
        self.midi = midi
        toPiano = settings.soundOutput.playsOnPiano(connected: midi.canSend)
        toDevice = settings.soundOutput.playsOnDevice(pianoConnected: midi.canSend)
        playingID = id
        progress = 0

        let target = DisplayLinkTarget { [weak self] in self?.tick() }
        let l = CADisplayLink(target: target, selector: #selector(DisplayLinkTarget.step))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 120, preferred: 60)
        l.add(to: .main, forMode: .common)
        link = l
        linkTarget = target
    }

    func stop() {
        link?.invalidate()
        link = nil
        linkTarget = nil
        for s in sounding { noteOff(s.pitch) }
        sounding = []
        notes = []
        midi = nil
        playingID = nil
        progress = 0
    }

    private func tick() {
        let t = songStart + CACurrentMediaTime() - clockStart

        sounding.removeAll { s in
            guard s.end <= t else { return false }
            noteOff(s.pitch)
            return true
        }
        while next < notes.count, notes[next].start <= t {
            let n = notes[next]
            next += 1
            // Appen har legat still (t.ex. bakom en systemruta): spela inte upp allt som missats på en gång.
            guard n.end > t else { continue }
            // Samma ton igen: släpp den gamla först, annars slår pianot inte an den på nytt.
            if let i = sounding.firstIndex(where: { $0.pitch == n.pitch }) {
                noteOff(n.pitch)
                sounding.remove(at: i)
            }
            if toPiano { midi?.sendNoteOn(n.pitch, velocity: n.velocity) }
            if toDevice { sound.noteOn(n.pitch, velocity: n.velocity) }
            sounding.append((n.pitch, n.end))
        }

        if next >= notes.count && sounding.isEmpty {
            stop()
        } else {
            progress = min(1, max(0, (t - songStart) / max(0.001, songEnd - songStart)))
        }
    }

    private func noteOff(_ pitch: Int) {
        if toPiano { midi?.sendNoteOff(pitch) }
        sound.noteOff(pitch)
    }
}
