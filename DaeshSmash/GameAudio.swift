//
//  GameAudio.swift
//  DaeshSmash
//

import AVFoundation
import Foundation

/// Game sound effects. The shared session is configured and activated once,
/// asynchronously, before gameplay. Shot playback uses preloaded buffers on
/// `AVAudioEngine` so `touchesEnded` does not activate `AVAudioSession`.
final class GameAudio: @unchecked Sendable {
    static let shared = GameAudio()

    private let engine = AVAudioEngine()
    private let voiceCount = 8

    private var rifleBuffer: AVAudioPCMBuffer?
    private var tankBuffer: AVAudioPCMBuffer?
    private var rifleVoices: [AVAudioPlayerNode] = []
    private var tankVoices: [AVAudioPlayerNode] = []
    private var rifleVoiceIndex = 0
    private var tankVoiceIndex = 0

    private var graphReady = false
    private var sessionReady = false
    private var prepareTask: Task<Bool, Never>?
    private var observers: [NSObjectProtocol] = []

    private init() {
        observeAudioLifecycle()
    }

    /// Starts category setup, async session activation, and sound preload.
    /// Safe to call more than once. Does not block the caller.
    func prepareForGameplay() {
        runOnMain {
            _ = self.startPrepareIfNeeded()
        }
    }

    func playRifle() {
        play(kind: .rifle)
    }

    func playTank() {
        play(kind: .tank)
    }

    private enum SoundKind {
        case rifle
        case tank
    }

    private func play(kind: SoundKind) {
        runOnMain {
            if self.sessionReady, self.graphReady, self.engine.isRunning {
                self.schedule(kind)
                return
            }

            Task { @MainActor in
                guard await self.ensureReady() else { return }
                self.schedule(kind)
            }
        }
    }

    private func startPrepareIfNeeded() -> Task<Bool, Never> {
        if sessionReady, graphReady, engine.isRunning {
            return Task { true }
        }
        if let prepareTask {
            return prepareTask
        }

        let task = Task { @MainActor in
            let ready = await self.prepareNow()
            self.prepareTask = nil
            return ready
        }
        prepareTask = task
        return task
    }

    private func ensureReady() async -> Bool {
        await startPrepareIfNeeded().value
    }

    private func prepareNow() async -> Bool {
        do {
            try await configureAndActivateSession()
            sessionReady = true
            try loadBuffersIfNeeded()
            try buildGraphIfNeeded()
            if !engine.isRunning {
                engine.prepare()
                try engine.start()
            }
            try startVoices()
            graphReady = true
            return true
        } catch {
            print("Could not prepare game audio: \(error)")
            sessionReady = false
            graphReady = false
            return false
        }
    }

    private func configureAndActivateSession() async throws {
        // Category setup can also talk to mediaserverd. Keep it off the main thread.
        try await Task.detached(priority: .userInitiated) {
            try AVAudioSession.sharedInstance().setCategory(.soloAmbient, mode: .default)
        }.value

        let activated = try await AVAudioSession.sharedInstance().activate()
        if !activated {
            throw GameAudioError.activationFailed
        }
    }

    private func loadBuffersIfNeeded() throws {
        if rifleBuffer == nil {
            rifleBuffer = try loadBuffer(named: "rifle.caf")
        }
        if tankBuffer == nil {
            tankBuffer = try loadBuffer(named: "tank.caf")
        }
    }

    private func loadBuffer(named filename: String) throws -> AVAudioPCMBuffer {
        guard let url = Bundle.main.url(forResource: filename, withExtension: nil) else {
            throw GameAudioError.missingFile(filename)
        }

        let file = try AVAudioFile(forReading: url)
        let frameCount = AVAudioFrameCount(file.length)
        guard frameCount > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
            throw GameAudioError.unreadableFile(filename)
        }
        try file.read(into: buffer)
        return buffer
    }

    private func buildGraphIfNeeded() throws {
        guard !graphReady else { return }
        guard let rifleBuffer, let tankBuffer else {
            throw GameAudioError.unreadableFile("rifle.caf")
        }

        if rifleVoices.isEmpty {
            rifleVoices = try makeVoices(format: rifleBuffer.format)
        }
        if tankVoices.isEmpty {
            tankVoices = try makeVoices(format: tankBuffer.format)
        }
    }

    private func makeVoices(format: AVAudioFormat) throws -> [AVAudioPlayerNode] {
        var nodes: [AVAudioPlayerNode] = []
        do {
            for _ in 0..<voiceCount {
                let node = AVAudioPlayerNode()
                engine.attach(node)
                nodes.append(node)
                try engine.connectNode(node, to: engine.mainMixerNode, format: format)
            }
            return nodes
        } catch {
            for node in nodes {
                engine.detach(node)
            }
            throw error
        }
    }

    private func startVoices() throws {
        for node in rifleVoices + tankVoices where !node.isPlaying {
            try node.playAudio()
        }
    }

    private func schedule(_ kind: SoundKind) {
        switch kind {
        case .rifle:
            guard let rifleBuffer else { return }
            schedule(rifleBuffer, voices: rifleVoices, index: &rifleVoiceIndex)
        case .tank:
            guard let tankBuffer else { return }
            schedule(tankBuffer, voices: tankVoices, index: &tankVoiceIndex)
        }
    }

    private func schedule(_ buffer: AVAudioPCMBuffer, voices: [AVAudioPlayerNode], index: inout Int) {
        guard engine.isRunning, !voices.isEmpty else { return }

        // Round-robin so rapid shots can overlap, matching playSoundFileNamed.
        let node = voices[index % voices.count]
        index += 1
        node.stop()
        node.scheduleBuffer(buffer, completionHandler: nil)
        do {
            try node.playAudio()
        } catch {
            print("Could not play game audio: \(error)")
        }
    }

    private func observeAudioLifecycle() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: AVAudioSession.didBecomeInactiveNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            self?.handleSessionBecameInactive(notification)
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.resumptionRecommendationNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            self?.handleResumptionRecommendation(notification)
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] _ in
            self?.handleMediaServicesReset()
        })
        observers.append(center.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            self?.handleEngineConfigurationChange()
        })
    }

    private func handleSessionBecameInactive(_ notification: Notification) {
        guard let context = notification.userInfo?[AVAudioSession.deactivationContextKey]
                as? AVAudioSession.DeactivationContext else {
            return
        }

        switch context.source {
        case .system:
            sessionReady = false
            prepareTask = nil
        case .app:
            break
        @unknown default:
            break
        }
    }

    private func handleResumptionRecommendation(_ notification: Notification) {
        guard let context = notification.userInfo?[AVAudioSession.resumptionContextKey]
                as? AVAudioSession.ResumptionContext else {
            return
        }

        switch context.recommendation {
        case .shouldResume:
            prepareTask = nil
            prepareForGameplay()
        case .shouldNotResume:
            break
        @unknown default:
            break
        }
    }

    private func handleMediaServicesReset() {
        engine.stop()
        for node in rifleVoices + tankVoices {
            engine.detach(node)
        }
        sessionReady = false
        graphReady = false
        prepareTask = nil
        rifleVoices.removeAll()
        tankVoices.removeAll()
        rifleBuffer = nil
        tankBuffer = nil
        prepareForGameplay()
    }

    private func handleEngineConfigurationChange() {
        guard sessionReady else { return }
        do {
            if !engine.isRunning {
                try engine.start()
            }
            try startVoices()
        } catch {
            print("Could not restart game audio engine: \(error)")
        }
    }

    private func runOnMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }
}

private enum GameAudioError: Error {
    case missingFile(String)
    case unreadableFile(String)
    case activationFailed
}
