import CryptoKit
import Foundation
#if canImport(LiteRTLM)
import LiteRTLM
#endif
import NepaliCore
import os
import UIKit

/// What a free talk needs beside the app: the model that makes up what they say, and the two voices. 3.6 GB, so it only comes when someone asks for it.
/// One fixed version of each, and nothing is used that differs from it by a byte.
@MainActor @Observable final class Supplies {
    struct Part: Sendable { let name: String, bytes: Int64, hash: String, from: URL }
    enum State: Equatable { case missing, coming(Double), checking, ready, stopped(String) }
    static let shared = Supplies()
    nonisolated static let parts: [Part] = [
        Part(name: "gemma-4-E4B-it.litertlm", bytes: 3_486_040_064, hash: "5fe10535721076d52470ace26f54952b1648fbbaf5e56f707e5432a74dc5bd1d", from: URL(string: "https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/b36a48015f01c40eb6f973fc4dd3b7e67d1f734e/gemma-4-E4B-it.litertlm")!),
        Part(name: "mother.onnx", bytes: 76_786_611, hash: "4c917f2346a79d2f8d66eac1ecf5e7ca88777036e5930564d514c1e01f1e833c", from: URL(string: "https://huggingface.co/rhasspy/piper-voices/resolve/6992629d6fdfcf57cbf19cae34e747a532a390f6/ne/ne_NP/google/medium/ne_NP-google-medium.onnx")!),
        Part(name: "father.onnx", bytes: 63_221_984, hash: "093c497b0cbe9385bb3af2f2cf3fbc400fe1e07803b2ab43e369c49991ba7e82", from: URL(string: "https://huggingface.co/rhasspy/piper-voices/resolve/6992629d6fdfcf57cbf19cae34e747a532a390f6/ne/ne_NP/chitwan/medium/ne_NP-chitwan-medium.onnx")!)]
    nonisolated static let total = parts.map(\.bytes).reduce(0, +)
    nonisolated static let folder: URL = {
        var u = URL.applicationSupportDirectory.appending(path: "Talk", directoryHint: .isDirectory); try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        var v = URLResourceValues(); v.isExcludedFromBackup = true; try? u.setResourceValues(v); return u // it can be fetched again, so it isn't part of the iPhone's backup
    }()
    nonisolated static func file(_ name: String) -> URL { folder.appending(path: name) }
    /// A file only gets its name once it was checked.
    nonisolated static var isHere: Bool { parts.allSatisfy(isWhole) }

    private(set) var state: State = Supplies.isHere ? .ready : .missing
    /// Bytes that came in so far, by part.
    @ObservationIgnored private var bytes: [String: Int64] = [:]
    @ObservationIgnored private var isChecking = false
    @ObservationIgnored private lazy var courier = Courier()
    /// They asked for it, and it isn't all here: it goes on whenever the app opens.
    @ObservationIgnored private var isWanted: Bool { get { UserDefaults.standard.bool(forKey: "supplies") } set { UserDefaults.standard.set(newValue, forKey: "supplies") } }
    private init() { if state != .ready, isWanted { state = .coming(0); Task { await goOn() } } }

    func fetch() {
        guard state != .ready else { return }
        let has = Self.parts.reduce(Int64(0)) { $0 + (Self.isWhole($1) ? $1.bytes : 0) }
        let free = (try? Self.folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage ?? .max
        guard free > Self.total - has + 1_000_000_000 else { state = .stopped("There isn't enough room on this iPhone. It takes 3.6 GB, and a little more while it comes in."); return }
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
                guard (try? await Self.isRight(got, p)) == true else { try? FileManager.default.removeItem(at: got); isWanted = false; state = .stopped("What came in isn't the file we expect, so it was thrown away."); return }
                try? FileManager.default.removeItem(at: Self.file(p.name)); try? FileManager.default.moveItem(at: got, to: Self.file(p.name))
            }
            if Self.isHere { isWanted = false; state = .ready; return }
            await courier.bring(Self.parts.filter { !Self.isWhole($0) && !Self.isIn($0) })
            if !Self.parts.contains(where: Self.isIn) { if isWanted { show() }; return } // one may have come in meanwhile
        }
    }
    /// It came in, and nobody has looked at it yet.
    private nonisolated static func isIn(_ p: Part) -> Bool { !isWhole(p) && FileManager.default.fileExists(atPath: file(p.name + ".part").path) }
    private func show() { state = .coming(Double(Self.parts.reduce(Int64(0)) { $0 + (Self.isWhole($1) ? $1.bytes : min($1.bytes, bytes[$1.name] ?? 0)) }) / Double(Self.total)) }
    fileprivate func came(_ n: Int64, of name: String) { bytes[name] = n; if case .coming = state { show() } }
    fileprivate func broke(_ e: any Error) { guard isWanted else { return }; print("the download stopped: \(e)"); state = .stopped("It stopped on the way. What's here already is kept.") }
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
    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.background(withIdentifier: "com.diwaspoudel.nepalibhasha.talk")
        c.allowsExpensiveNetworkAccess = false; c.allowsCellularAccess = false; c.isDiscretionary = false; c.sessionSendsLaunchEvents = true
        return URLSession(configuration: c, delegate: self, delegateQueue: nil)
    }()
    private static func rest(_ n: String) -> URL { Supplies.file(n + ".rest") }

    func bring(_ parts: [Supplies.Part]) async {
        let on = Set(await session.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap(\.taskDescription))
        for p in parts where !on.contains(p.name) {
            let t = (try? Data(contentsOf: Self.rest(p.name))).map { session.downloadTask(withResumeData: $0) } ?? session.downloadTask(with: p.from)
            t.taskDescription = p.name; t.countOfBytesClientExpectsToReceive = p.bytes; t.resume()
        }
    }
    func stop() async { for t in await session.allTasks { if let d = t as? URLSessionDownloadTask, let n = d.taskDescription, let r = await d.cancelByProducingResumeData() { try? r.write(to: Self.rest(n)) } else { t.cancel() } } }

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
    private var engine: Engine?, watch: Task<Void, Never>?
    enum Trouble: Error { case noModel }

    /// Opening takes several seconds, and longer the first time.
    func wake() async throws {
        if engine != nil { return }
        guard Supplies.isHere else { throw Trouble.noModel }
        let cache = Supplies.folder.appending(path: "cache", directoryHint: .isDirectory); try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        // The quickest way first. Where a phone won't have it, the next one, so that a talk is slow at worst.
        var ways: [(String, Backend, Bool)] = [("processor", .cpu(), true)]
        #if !targetEnvironment(simulator)
        ways = [("graphics chip", .gpu, true), ("graphics chip, one word at a time", .gpu, false), ("processor", .cpu(), false)]
        #endif
        var why: (any Error)?
        for (name, on, ahead) in ways {
            do {
                let file = Supplies.file(Supplies.parts[0].name).path
                let e = Engine(engineConfig: ahead ? try EngineConfig(modelPath: file, backend: on, maxNumTokens: 4096, cacheDir: cache.path, speculativeDecodingConfig: SpeculativeDecodingConfig(mode: .adaptive)) : try EngineConfig(modelPath: file, backend: on, maxNumTokens: 4096, cacheDir: cache.path))
                try await e.initialize(); engine = e; UserDefaults.standard.set(name, forKey: "talker"); why = nil; break
            } catch { try Task.checkCancellation(); print("the model didn't open on the \(name): \(error)"); why = error }
        }
        if let why { throw why }
        if watch == nil { watch = Task { for await _ in NotificationCenter.default.notifications(named: UIApplication.didEnterBackgroundNotification).map({ _ in true }) { rest() } } } // iOS closes an app that holds this much in the background
    }
    /// The talk that's going on, and how it was before the last line, in case the answer to that doesn't count.
    private var now: Conversation?, before: Conversation?
    func rest() { now?.close(); before?.close(); now = nil; before = nil; engine = nil }

    private func open(_ r: Request, _ messages: [Part], seed: Int) async throws -> Conversation {
        try await wake(); try Task.checkCancellation(); guard let engine else { throw Trouble.noModel }
        let how = try SamplerConfig(topK: r.warmth == 0 ? 1 : 64, topP: 0.95, temperature: Float(max(r.warmth, 0.01)), seed: seed)
        let all = messages.map { Message($0.text, role: $0.fromModel ? .model : .user) }
        return try await engine.createConversation(with: ConversationConfig(systemMessage: Message(r.system, role: .system), initialMessages: all, samplerConfig: how))
    }
    func load(_ r: Request) async throws { now?.close(); before?.close(); before = nil; now = nil; now = try await open(r, r.messages, seed: 5) }
    nonisolated func say(_ text: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { c in
            let t = Task { do { try await self.answer(text, most, again) { c.yield($0) }; c.finish() } catch { c.finish(throwing: error) } }
            c.onTermination = { _ in t.cancel() }
        }
    }
    private func answer(_ text: String, _ most: Int, _ again: Bool, _ tell: (String) -> Void) async throws {
        if again, let b = before { now?.close(); now = b; before = nil }
        guard let c = now, c.isAlive else { throw Trouble.noModel }
        before?.close(); before = try c.clone(); var out = ""
        for try await m in c.sendMessageStream(Message(text), maxOutputTokens: most) { try Task.checkCancellation(); let t = m.toString; if !t.isEmpty { out += t; tell(out) } }
    }

    func write(_ r: Request, seed: Int) async throws -> String {
        let c = try await open(r, Array(r.messages.dropLast()), seed: seed); defer { c.close() }
        var out = ""
        for try await m in c.sendMessageStream(Message(r.messages.last!.text), maxOutputTokens: r.most) { out += m.toString }
        return out
    }
}
#else
/// Google's runtime doesn't run on the simulator of an Intel Mac, so a build for that one goes without it.
actor Talker: Mind { static let shared = Talker(); enum Trouble: Error { case noModel }; func wake() async throws { throw Trouble.noModel }; func rest() {}; func write(_: Request, seed: Int) async throws -> String { throw Trouble.noModel }; func load(_: Request) async throws { throw Trouble.noModel }; nonisolated func say(_: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error> { .init { $0.finish(throwing: Trouble.noModel) } } }
#endif

extension Talker {
    /// How much room is left for the app beside the model, for whoever tries it.
    nonisolated static var room: String { "Memory left: \(os_proc_available_memory() / 1_048_576) MB. " + (UserDefaults.standard.string(forKey: "talker").map { "Runs on the \($0)." } ?? "") }
}
