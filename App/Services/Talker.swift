import CryptoKit
import Foundation
#if canImport(LiteRTLM)
import LiteRTLM
#endif
import NepaliCore
import os
import UIKit

/// What a free talk needs beside the app: the model that makes up what they say, the two voices, and what tells which memory a line is about. 3.9 GB, so it only comes when someone asks for it.
/// One fixed version of each, and nothing is used that differs from it by a byte.
@MainActor @Observable final class Supplies {
    struct Part: Sendable { let name: String, bytes: Int64, hash: String, from: URL }
    enum State: Equatable { case missing, coming(Double), checking, ready, stopped(String) }
    static let shared = Supplies()
    nonisolated static let parts: [Part] = [
        Part(name: "gemma-4-E4B-it.litertlm", bytes: 3_486_040_064, hash: "5fe10535721076d52470ace26f54952b1648fbbaf5e56f707e5432a74dc5bd1d", from: URL(string: "https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/b36a48015f01c40eb6f973fc4dd3b7e67d1f734e/gemma-4-E4B-it.litertlm")!),
        Part(name: "mother.onnx", bytes: 76_786_611, hash: "4c917f2346a79d2f8d66eac1ecf5e7ca88777036e5930564d514c1e01f1e833c", from: URL(string: "https://huggingface.co/rhasspy/piper-voices/resolve/6992629d6fdfcf57cbf19cae34e747a532a390f6/ne/ne_NP/google/medium/ne_NP-google-medium.onnx")!),
        Part(name: "father.safetensors", bytes: 159_142_672, hash: "52755248892a422350bc738874bb5454f669dbaa86fc913fedc58744cbfbc374", from: URL(string: "https://huggingface.co/paudelapil/nepali_tts/resolve/f20d12ae29ea77f59e6b067d706be59031eddb22/model.safetensors")!),
        Part(name: "meaning.litertlm", bytes: 164_626_432, hash: "2d079ee2f6f066b1f368e8d7c819f55214eaef1d0513b312321901f30ab286fb", from: URL(string: "https://huggingface.co/litert-community/embeddinggemma-2-text-270m-litert-lm/resolve/9be6e8b90982095dc05c2bd162e4b954ee4dbac7/embeddinggemma-2-text-270m.litertlm")!)]
    nonisolated static let total = parts.map(\.bytes).reduce(0, +)
    nonisolated static let folder: URL = {
        var u = URL.applicationSupportDirectory.appending(path: "Talk", directoryHint: .isDirectory); try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        var v = URLResourceValues(); v.isExcludedFromBackup = true; try? u.setResourceValues(v); return u // it can be fetched again, so it isn't part of the iPhone's backup
    }()
    nonisolated static func file(_ name: String) -> URL { folder.appending(path: name) }
    /// A file only gets its name once it was checked.
    nonisolated static var isAll: Bool { parts.allSatisfy(isWhole) }
    /// Enough for a talk. Without the last part the memory goes by the words alone, so nobody has to wait for that one.
    nonisolated static var isHere: Bool { parts.dropLast().allSatisfy(isWhole) }

    private(set) var state: State = Supplies.isHere ? .ready : .missing
    /// Bytes that came in so far, by part.
    @ObservationIgnored private var bytes: [String: Int64] = [:]
    @ObservationIgnored private var isChecking = false
    @ObservationIgnored private lazy var courier = Courier()
    /// They asked for it, and it isn't all here: it goes on whenever the app opens.
    @ObservationIgnored private var isWanted: Bool { get { UserDefaults.standard.bool(forKey: "supplies") } set { UserDefaults.standard.set(newValue, forKey: "supplies") } }
    private init() {
        // The model is here, and only something small was changed by an update: that comes without asking again.
        if state != .ready, let model = Self.parts.first, Self.isWhole(model) { isWanted = true }
        try? FileManager.default.removeItem(at: Self.file("father.onnx")) // the father's voice up to build 22
        if state == .ready, !Self.isAll { isWanted = true }
        if isWanted { if state != .ready { state = .coming(0) }; Task { await goOn() } }
    }

    func fetch() {
        guard state != .ready else { return }
        let has = Self.parts.reduce(Int64(0)) { $0 + (Self.isWhole($1) ? $1.bytes : 0) }
        let free = (try? Self.folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage ?? .max
        guard free > Self.total - has + 1_000_000_000 else { state = .stopped("There isn't enough room on this iPhone. It takes 3.9 GB, and a little more while it comes in."); return }
        isWanted = true; state = .coming(0); Task { await goOn() }
    }
    func stop() { isWanted = false; state = .missing; Task { await courier.stop() } }
    func remove() { stop(); for p in Self.parts { try? FileManager.default.removeItem(at: Self.file(p.name)); try? FileManager.default.removeItem(at: Self.file(p.name + ".part")) }; try? FileManager.default.removeItem(at: Self.folder.appending(path: "cache")); state = .missing }

    /// Takes up whatever is still on its way, looks through what came in, and asks for the rest.
    fileprivate func goOn() async {
        guard isWanted, !isChecking else { return }; isChecking = true; defer { isChecking = false }
        while isWanted {
            while let p = Self.parts.first(where: Self.isIn) {
                if p.bytes > 1_000_000_000 { state = .checking }
                let got = Self.file(p.name + ".part")
                guard (try? await Self.isRight(got, p)) == true else { try? FileManager.default.removeItem(at: got); isWanted = false; if !Self.isHere { state = .stopped("What came in isn't the file we expect, so it was thrown away.") }; return }
                try? FileManager.default.removeItem(at: Self.file(p.name)); try? FileManager.default.moveItem(at: got, to: Self.file(p.name))
            }
            if Self.isHere, state != .ready { state = .ready }; if Self.isAll { isWanted = false; return }
            await courier.bring(Self.parts.filter { !Self.isWhole($0) && !Self.isIn($0) })
            if !Self.parts.contains(where: Self.isIn) { if isWanted, !Self.isHere { show() }; return } // one may have come in meanwhile
        }
    }
    /// It came in, and nobody has looked at it yet.
    private nonisolated static func isIn(_ p: Part) -> Bool { !isWhole(p) && FileManager.default.fileExists(atPath: file(p.name + ".part").path) }
    private func show() { state = .coming(Double(Self.parts.reduce(Int64(0)) { $0 + (Self.isWhole($1) ? $1.bytes : min($1.bytes, bytes[$1.name] ?? 0)) }) / Double(Self.total)) }
    @ObservationIgnored private var tries = 0
    fileprivate func came(_ n: Int64, of name: String) { if n > bytes[name] ?? 0 { tries = 0 }; bytes[name] = n; if case .coming = state { show() } }
    fileprivate func broke(_ e: any Error) { guard isWanted else { return }; Openings.note("the download broke off: \(e)"); tries += 1; if tries > 2 { courier.isOwn = true }
        guard tries < 12 else { tries = 0; if !Self.isHere { state = .stopped("It stopped on the way. What's here already is kept.") }; return }
        Task { try? await Task.sleep(for: .seconds(2 << min(tries, 5))); await goOn() } // a line that breaks off for a moment is nothing to tell anybody
    }
    nonisolated static func isWhole(_ p: Part) -> Bool { ((try? FileManager.default.attributesOfItem(atPath: file(p.name).path)[.size]) as? NSNumber)?.int64Value == p.bytes }

    private nonisolated static func isRight(_ u: URL, _ p: Part) async throws -> Bool {
        try await Task.detached(priority: .utility) {
            let h = try FileHandle(forReadingFrom: u); defer { try? h.close() }; var s = SHA256()
            while let d = try h.read(upToCount: 8 << 20), !d.isEmpty { try Task.checkCancellation(); s.update(data: d) }
            return s.finalize().map { String(format: "%02x", $0) }.joined() == p.hash
        }.value
    }
}

/// Brings the files over Wi-Fi. The iPhone itself does it, so it goes on when the app is closed, and it takes up again what broke off.
private final class Courier: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private lazy var steady = make(.background(withIdentifier: "com.diwaspoudel.nepalibhasha.talk"))
    /// The iPhone's own way broke off again and again without a byte: then the app fetches it itself, as long as it's open.
    private lazy var own = make(.default)
    @MainActor var isOwn = false
    private func make(_ c: URLSessionConfiguration) -> URLSession {
        c.allowsExpensiveNetworkAccess = false; c.allowsCellularAccess = false; c.isDiscretionary = false; c.sessionSendsLaunchEvents = true
        return URLSession(configuration: c, delegate: self, delegateQueue: nil)
    }
    private static func rest(_ n: String) -> URL { Supplies.file(n + ".rest") }

    func bring(_ parts: [Supplies.Part]) async {
        let isMine = await isOwn, session = isMine ? own : steady
        if isMine { for t in await steady.allTasks { t.cancel() } }
        let on = Set(await session.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap(\.taskDescription))
        for p in parts where !on.contains(p.name) {
            let t = (try? Data(contentsOf: Self.rest(p.name))).map { session.downloadTask(withResumeData: $0) } ?? session.downloadTask(with: p.from)
            t.taskDescription = p.name; t.countOfBytesClientExpectsToReceive = p.bytes; t.resume()
        }
    }
    func stop() async { for t in await steady.allTasks + own.allTasks { if let d = t as? URLSessionDownloadTask, let n = d.taskDescription, let r = await d.cancelByProducingResumeData() { try? r.write(to: Self.rest(n)) } else { t.cancel() } } }

    func urlSession(_: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData _: Int64, totalBytesWritten n: Int64, totalBytesExpectedToWrite _: Int64) { if let p = t.taskDescription { Task { @MainActor in Supplies.shared.came(n, of: p) } } }
    func urlSession(_: URLSession, downloadTask t: URLSessionDownloadTask, didResumeAtOffset n: Int64, expectedTotalBytes _: Int64) { if let p = t.taskDescription { Task { @MainActor in Supplies.shared.came(n, of: p) } } }
    func urlSession(_: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo u: URL) {
        guard let n = t.taskDescription, (t.response as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) ?? true else { return }
        let to = Supplies.file(n + ".part"); try? FileManager.default.removeItem(at: to); try? FileManager.default.moveItem(at: u, to: to)
    }
    func urlSession(_: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) {
        guard let n = t.taskDescription else { return }
        if let e { if (e as? URLError)?.code == .cancelled { return }; if let d = (e as NSError).userInfo[NSURLSessionDownloadTaskResumeData] as? Data { try? d.write(to: Self.rest(n)) } else { try? FileManager.default.removeItem(at: Self.rest(n)) }; Task { @MainActor in Supplies.shared.broke(e) }; return }
        try? FileManager.default.removeItem(at: Self.rest(n)); let isHere = FileManager.default.fileExists(atPath: Supplies.file(n + ".part").path)
        Task { @MainActor in if isHere { await Supplies.shared.goOn() } else { Supplies.shared.broke(URLError(.badServerResponse)) } }
    }
}

#if canImport(LiteRTLM)
/// Google's Gemma 4 E4B on this iPhone. It makes up what the people in a free talk say. No network, no account.
actor Talker: Mind {
    static let shared = Talker()
    enum Trouble: Error { case noModel, letGo, didntOpen(String) }
    private var engine: Engine?, watch: Task<Void, Never>?
    /// Only one opening and one letting go at a time, and never both. How many answers are being written with the engine right now.
    private var opening: Task<Void, any Error>?, leaving: Task<Void, Never>?, uses = 0

    /// Opening takes several seconds, and longer the first time. Whoever asks while it opens waits for the same opening.
    func wake() async throws {
        look()
        while true {
            if let leaving { await leaving.value; continue }
            if engine != nil { return }
            if opening == nil { try await front() } // the graphics chip isn't for apps in the background, so nothing opens there
            if leaving != nil || engine != nil { continue }
            if opening == nil { opening = Task { defer { opening = nil }; try await openUp() } }
            try await opening?.value
        }
    }
    private func openUp() async throws {
        guard Supplies.isHere else { throw Trouble.noModel }
        let cache = Supplies.folder.appending(path: "cache", directoryHint: .isDirectory), file = Supplies.file(Supplies.parts[0].name).path
        // The quickest way first. Where a phone won't have it, the next one, so that a talk is slow at worst.
        var ways: [(String, Backend, Bool)] = [("processor", .cpu(), true)]
        #if !targetEnvironment(simulator)
        ways = [("graphics chip", .gpu, true), ("graphics chip, one word at a time", .gpu, false), ("processor", .cpu(), false)]
        #endif
        var why: any Error = Trouble.noModel
        var wentAway = 0
        for round in 0..<2 { // the second time without what the first openings left on the disk, in case that's broken
            if round == 1 { try? FileManager.default.removeItem(at: cache) }
            try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
            var i = 0; while i < ways.count {
                let (name, on, ahead) = ways[i]; i += 1; aways = 0
                let had = Self.left, at = ContinuousClock.now, took = { Int((ContinuousClock.now - at) / .milliseconds(1)) }
                do {
                    let e = Engine(engineConfig: ahead ? try EngineConfig(modelPath: file, backend: on, maxNumTokens: 4096, cacheDir: cache.path, speculativeDecodingConfig: SpeculativeDecodingConfig(mode: .adaptive)) : try EngineConfig(modelPath: file, backend: on, maxNumTokens: 4096, cacheDir: cache.path))
                    try await e.initialize(); engine = e; UserDefaults.standard.set(name, forKey: "talker"); Openings.note("opened on the \(name) in \(took()) ms, \(had) MB left before, \(Self.left) after, \(heldMegabytes()) MB held"); return
                } catch { why = error; Openings.note("didn't open on the \(name) after \(took()) ms, \(had) MB left before, \(Self.left) after: \(error)") }
                await settle(); if aways > 0, wentAway < 3 { wentAway += 1; i -= 1; try await front() } // that was us looking at something else, and no fault of this way
            }
        }
        throw Trouble.didntOpen("\(why)")
    }
    /// iOS closes an app that holds this much in the background. A look at something else for half a minute keeps it, a longer one doesn't.
    private func look() {
        guard watch == nil else { return }
        watch = Task {
            await withTaskGroup(of: Void.self) { g in
                g.addTask { for await _ in NotificationCenter.default.notifications(named: UIApplication.didEnterBackgroundNotification).map({ _ in true }) { await self.away() } }
                g.addTask { for await _ in NotificationCenter.default.notifications(named: UIApplication.willEnterForegroundNotification).map({ _ in true }) { await self.back() } }
            }
        }
    }
    private var grace: Task<Void, Never>?
    /// The app isn't in front. `aways` counts how often that happened, for whoever was in the middle of something.
    private var isAway = false, aways = 0
    /// An answer was broken off in the middle. Google's runtime can then sit on that conversation for minutes, so the model is opened afresh before the next one.
    private var isSpent = false
    private func front() async throws { while isAway { try await Task.sleep(for: .milliseconds(150)) } } // whoever is called off while it waits stops waiting
    private func away() {
        isAway = true; aways += 1
        isSpent = isSpent || uses > 0; for c in running { try? c.cancel() } // the graphics chip isn't for apps in the background
        grace?.cancel(); grace = Task {
            let id = await UIApplication.shared.beginBackgroundTask(withName: "talk"); defer { Task { await UIApplication.shared.endBackgroundTask(id) } }
            // As long as iOS lets the app work on, about half a minute: then it has to be gone, or iOS closes the whole app.
            for _ in 0..<120 where !Task.isCancelled { if await UIApplication.shared.backgroundTimeRemaining < 9 { break }; try? await Task.sleep(for: .milliseconds(500)) }
            if !Task.isCancelled { await rest(Self.behind) }
        }
    }
    private static let behind = "in the background"
    private func back() { isAway = false; grace?.cancel(); grace = nil }

    /// The talk that's going on, and how it was before the last line, in case the answer to that doesn't count.
    private var now: Conversation?, before: Conversation?
    private var running: [Conversation] = []
    /// Lets the model go, and only comes back once it's really gone: a second one beside it wouldn't fit.
    func rest(_ why: String = "asked to") async {
        if leaving == nil { leaving = Task { await letGo(why); leaving = nil } }
        await leaving?.value
    }
    private func letGo(_ why: String) async {
        _ = try? await opening?.value; guard engine != nil, why != Self.behind || isAway else { return } // they may be back by now
        let had = Self.left, at = ContinuousClock.now; for c in running { try? c.cancel() }
        while uses > 0 { try? await Task.sleep(for: .milliseconds(20)) }
        drop(); await Sayer.shared.rest(); await Senses.shared.rest(); weak var old = engine; engine = nil; var n = 0
        while old != nil, n < 200 { n += 1; try? await Task.sleep(for: .milliseconds(25)) }
        await settle(); Openings.note("let go, \(why): \(had) MB left before, \(Self.left) after\(old == nil ? "" : ", and something still held it"), \(Int((ContinuousClock.now - at) / .milliseconds(1))) ms")
    }
    /// The talk is over: what was read for it needn't stay beside what's worked out afterwards.
    func end() async { await alone { drop() } }
    private func drop() { now?.close(); before?.close(); now = nil; before = nil }
    /// One thing after the other: a line that's still being written has to be finished before anybody touches its conversation.
    private var isBusy = false, line: [CheckedContinuation<Void, Never>] = []
    private func alone<T>(_ work: () async throws -> T) async rethrows -> T {
        if isBusy { await withCheckedContinuation { line.append($0) } } else { isBusy = true }
        defer { if line.isEmpty { isBusy = false } else { line.removeFirst().resume() } }
        return try await work()
    }
    /// The phone gives memory back a little later than the app does.
    private func settle() async { var last = -1, n = 0; while abs(Self.left - last) > 20, n < 20 { last = Self.left; n += 1; try? await Task.sleep(for: .milliseconds(150)) } }
    private nonisolated static func ms(_ a: ContinuousClock.Instant, _ b: ContinuousClock.Instant?) -> Int { b.map { Int(($0 - a) / .milliseconds(1)) } ?? -1 }
    private nonisolated static var left: Int { os_proc_available_memory() / 1_048_576 }

    /// Everything that writes goes through here, so that nobody lets go of the engine under it.
    private func using<T>(_ work: (Engine) async throws -> T) async throws -> T {
        while true {
            try await wake(); try await front(); if isSpent { isSpent = false; await rest("after breaking off"); continue }; guard leaving == nil, let engine else { continue }
            uses += 1; defer { uses -= 1 }
            let r = try await work(engine); try Task.checkCancellation(); if leaving != nil { throw Trouble.letGo }; return r
        }
    }
    private func open(_ e: Engine, _ r: Request, _ messages: [Part], seed: Int) async throws -> Conversation {
        let how = try SamplerConfig(topK: r.warmth == 0 ? 1 : 64, topP: 0.95, temperature: Float(max(r.warmth, 0.01)), seed: seed)
        let all = messages.map { Message($0.text, role: $0.fromModel ? .model : .user) }
        return try await e.createConversation(with: ConversationConfig(systemMessage: Message(r.system, role: .system), initialMessages: all, samplerConfig: how))
    }
    /// One line out of a conversation. Broken off in the middle is an error, never a shorter line.
    /// What nobody wants any more is still written to its end, a line or two, and then thrown away: after a cancel the conversation is dead, and the next answer would have to read the whole talk again. Only leaving the app breaks it off.
    private func hear(_ c: Conversation, _ text: String, _ most: Int, _ tell: @escaping @Sendable (String) -> Void = { _ in }) async throws -> String {
        running.append(c); defer { running.removeAll { $0 === c } }; try Task.checkCancellation()
        let all = Task { var out = "", isWhole = false
            for try await m in c.sendMessageStream(Message(text), maxOutputTokens: most) { if m.finishReason != nil { isWhole = true }; let t = m.toString; if !t.isEmpty { out += t; tell(out) } }
            if !isWhole { throw Trouble.letGo }; return out
        }
        let out = try await all.value; try Task.checkCancellation(); return out
    }

    func load(_ r: Request) async throws { try await alone { try Task.checkCancellation(); drop(); try await using { e in now = try await open(e, r, r.messages, seed: 5) } } }
    func isLoaded() -> Bool { leaving == nil && !isSpent && now?.isAlive == true }
    nonisolated func say(_ text: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { c in
            let t = Task { do { try await self.answer(text, most, again) { c.yield($0) }; c.finish() } catch { c.finish(throwing: error) } }
            c.onTermination = { _ in t.cancel() }
        }
    }
    private func answer(_ text: String, _ most: Int, _ again: Bool, _ tell: @escaping @Sendable (String) -> Void) async throws {
        try await alone {
            try Task.checkCancellation(); if again, let b = before { now?.close(); now = b; before = nil }
            try await using { _ in
                guard let c = now, c.isAlive else { throw Trouble.letGo }
                let from = ContinuousClock.now; before?.close(); before = try c.clone(); let at = ContinuousClock.now, began = Once()
                let out = try await hear(c, text, most) { began.mark(); tell($0) }
                Openings.note("an answer: first word after \(Self.ms(at, began.at)) ms, done after \(Self.ms(at, .now)) ms, \(out.count) letters for \(text.count); \(Self.ms(from, at)) ms to keep the talk as it was") // how quick this iPhone is, and no word of the talk
            }
        }
    }

    /// The small models read and write on the processor, so that Gemma has the graphics chip for itself.
    nonisolated func nepali(_ english: String) async throws -> [String] { try await Sayer.shared.say(english) }
    nonisolated func sense(_ text: String) async -> [Float]? { await Senses.shared.of(text) }

    func write(_ r: Request, seed: Int) async throws -> String {
        try await alone { try Task.checkCancellation(); return try await using { e in
            let c = try await open(e, r, Array(r.messages.dropLast()), seed: seed); defer { c.close() }
            return try await hear(c, r.messages.last!.text, r.most)
        } }
    }
}
/// When something happened the first time.
private final class Once: @unchecked Sendable { private let l = NSLock(); private var t: ContinuousClock.Instant?; func mark() { l.withLock { if t == nil { t = .now } } }; var at: ContinuousClock.Instant? { l.withLock { t } } }
/// Google's EmbeddingGemma 2, 270 million numbers: says in numbers what a line is about. For finding what a line brings up in the family's memory.
actor Senses {
    static let shared = Senses()
    private var engine: EmbeddingEngine?, isBroken = false
    func wake() async {
        guard engine == nil, !isBroken, let p = Supplies.parts.first(where: { $0.name == "meaning.litertlm" }), Supplies.isWhole(p) else { return }
        let at = ContinuousClock.now, cache = Supplies.folder.appending(path: "cache", directoryHint: .isDirectory); try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        do { let e = EmbeddingEngine(config: try EmbeddingEngineConfig(modelPath: Supplies.file(p.name).path, backend: .cpu(threadCount: 2), cacheDir: cache.path, maxInputLength: 256)); try await e.initialize(); engine = e; Openings.note("the meaning opened in \(Int((ContinuousClock.now - at) / .milliseconds(1))) ms, \(heldMegabytes()) MB held") }
        catch { isBroken = true; Openings.note("the meaning didn't open: \(error)") }
    }
    func of(_ text: String) async -> [Float]? { await wake(); return try? await engine?.computeEmbedding(contents: [.text(text)]).embedding }
    /// It's small and quick to open, but in the background every bit counts.
    func rest() { engine = nil }
}
#else
/// Google's runtime doesn't run on the simulator of an Intel Mac, so a build for that one goes without it.
actor Talker: Mind { static let shared = Talker(); enum Trouble: Error { case noModel, letGo, didntOpen(String) }; func wake() async throws { throw Trouble.noModel }; func rest(_ why: String = "") {}; func end() async {}; func isLoaded() -> Bool { false }; func write(_: Request, seed: Int) async throws -> String { throw Trouble.noModel }; func load(_: Request) async throws { throw Trouble.noModel }; func nepali(_: String) async throws -> [String] { throw Trouble.noModel }; nonisolated func say(_: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error> { .init { $0.finish(throwing: Trouble.noModel) } } }
actor Senses { static let shared = Senses(); func wake() async {}; func of(_: String) async -> [Float]? { nil }; func rest() {} }
#endif

extension Talker {
    /// How much room is left for the app beside the model, for whoever tries it.
    nonisolated static var room: String { "Memory left: \(os_proc_available_memory() / 1_048_576) MB, held: \(heldMegabytes()) MB. " + (UserDefaults.standard.string(forKey: "talker").map { "Runs on the \($0)." } ?? "") }
}

/// What happened each time the model was opened or let go, and when the learner left a talk or came back, the newest 240 lines. It stays on this iPhone and goes along when the learner sends their talks.
enum Openings {
    static var all: [String] { UserDefaults.standard.stringArray(forKey: "openings") ?? [] }
    static func note(_ s: String) { print(s); UserDefaults.standard.set(Array((all + ["\(Date.now.formatted(.iso8601)) \(s)"]).suffix(240)), forKey: "openings") }
    /// For whoever should find out why it went wrong: what was opened and when, and no word of a talk.
    @MainActor static var written: String {
        var u = utsname(); uname(&u); let phone = withUnsafeBytes(of: &u.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return "Nepali Teacher, build \(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"), \(phone), iOS \(UIDevice.current.systemVersion). \(Talker.room)\n" + all.reversed().joined(separator: "\n")
    }
}

/// Our own small model on this iPhone: an English line in, the same in Nepali out, the way people talk at home. It's part of the app, 165 MB. tools/small taught it.
actor Sayer {
    static let shared = Sayer()
    private var model: Pair?
    private var before: [String: [String]] = [:]
    func wake() throws { if model == nil { let at = ContinuousClock.now; model = try Pair(listen: Self.file("listen"), say: Self.file("say"), threads: 2); Openings.note("the small model opened in \(Int((ContinuousClock.now - at) / .milliseconds(1))) ms, \(heldMegabytes()) MB held") } }
    private static func file(_ n: String) throws -> String { guard let u = Bundle.main.url(forResource: n, withExtension: "onnx") else { throw Runtime.Trouble(text: "\(n) isn't in the app") }; return u.path }
    func say(_ english: String) throws -> [String] {
        if let b = before[english] { return b }; try wake(); let s = Saying.shared; guard let model else { return [] }
        try model.hear(s.numbers(english)); let out = try s.best { last, from in try model.next(last, from) }; model.end(); if before.count > 200 { before = [:] }; before[english] = out; return out
    }
    func rest() { model = nil }
}
