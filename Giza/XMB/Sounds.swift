import AVFoundation

/// Synthesised XMB cues: tick, confirm, back, error. No bundled Sony audio.
final class Sounds {
    enum Cue {
        case tick, confirm, back, error
    }

    static let shared = Sounds()
    var enabled = true

    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private let sampleRate = 44100.0

    private init() {
        engine.attach(node)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        engine.connect(node, to: engine.mainMixerNode, format: format)

        buffers["tick"] = makeCue(0.035, from: 2800, to: 3400, amp: 0.10, noise: 0.06)
        buffers["confirm"] = makeCue(0.090, from: 520, to: 780, amp: 0.14, noise: 0.02)
        buffers["back"] = makeCue(0.090, from: 520, to: 300, amp: 0.12, noise: 0.02)
        buffers["error"] = makeCue(0.170, from: 150, to: 120, amp: 0.16, noise: 0.05)

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, options: [.mixWithOthers])
            try session.setActive(true)
            try engine.start()
        } catch {
            // Sound is cosmetic; if the engine will not start the UI still works.
        }
    }

    func play(_ cue: Cue) {
        guard enabled else { return }
        let key: String
        switch cue {
        case .tick: key = "tick"
        case .confirm: key = "confirm"
        case .back: key = "back"
        case .error: key = "error"
        }
        guard let buffer = buffers[key] else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !node.isPlaying {
            node.play()
        }
    }

    private func makeCue(_ duration: Double, from: Double, to: Double,
                         amp: Float, noise: Float) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(duration * sampleRate)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames

        var phase = 0.0
        for index in 0..<Int(frames) {
            let progress = Double(index) / Double(frames)
            let frequency = from + (to - from) * progress
            phase += 2 * Double.pi * frequency / sampleRate
            let envelope = Float(exp(-6.5 * progress))
            let tone = Float(sin(phase))
            let grain = Float.random(in: -1...1) * noise
            channel[index] = (tone * (1 - noise) + grain) * envelope * amp
        }
        return buffer
    }
}
