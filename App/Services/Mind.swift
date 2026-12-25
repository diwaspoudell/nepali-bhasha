import CryptoKit
import Foundation
import NepaliCore
import Observation

/// The bigger download a learner can choose, so people in the scenes also understand them in their own words.
/// Without it nothing changes: lines are matched by sound, as before. Nothing they say leaves the iPhone either way.
@MainActor @Observable final class Mind {
    static let shared = Mind()
    enum State: Equatable { case unsuited, absent, fetching(Double), checking, waking, ready, failed(String) }
    private(set) var state: State

    /// One exact version of the file, checked after it arrives. Apache 2.0.
    static let source = URL(string: "https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/b36a48015f01c40eb6f973fc4dd3b7e67d1f734e/gemma-4-E4B-it.litertlm")!
    static let bytes: Int64 = 3_486_040_064
    static let mark = "5fe10535721076d52470ace26f54952b1648fbbaf5e56f707e5432a74dc5bd1d"
    static var size: String { bytes.formatted(.byteCount(style: .file)) }
    nonisolated static let folder = URL.applicationSupportDirectory.appending(path: "Mind"), file = folder.appending(path: "gemma-4-e4b.litertlm"), cache = URL.cachesDirectory.appending(path: "Mind")

    @ObservationIgnored private var fetch: Fetch?
    #if canImport(LiteRTLM)
    @ObservationIgnored private var gemma: Gemma?
    static let isBuiltIn = true
    #else
    static let isBuiltIn = false
    #endif
    /// Stands in for the model in tests, and on simulators that can't run it.
    @ObservationIgnored var pretend: (@Sendable (String) -> Understood?)?

    var isReady: Bool { pretend != nil || state == .ready }

    init() {
        let isHere = FileManager.default.fileExists(atPath: Self.file.path)
        state = !Self.isBuiltIn || ProcessInfo.processInfo.physicalMemory < 5_500_000_000 ? .unsuited : isHere ? .ready : .absent
    }

    // MARK: understanding

    /// Reads up on the scene while the learner is still arriving in it.
    func prepare(_ scene: String) { guard pretend == nil, state == .ready else { return }; Task { try? await awake()?.prepare(scene) } }
    /// Nil when it can't tell, or takes longer than anyone would wait for an answer.
    func understand(_ sound: [Float], in scene: String) async -> Understood? {
        if let pretend { return pretend(scene) }
        guard state == .ready, sound.count > Int(Ear.rate / 4) else { return nil }
        #if canImport(LiteRTLM)
        guard let g = try? await awake() else { return nil }
        return await withTaskGroup(of: Understood?.self) { t in
            t.addTask { try? await g.understand(sound, in: scene) }
            t.addTask { try? await Task.sleep(for: .seconds(8)); return nil }
            defer { t.cancelAll() }
            return await t.next() ?? nil
        }
        #else
        return nil
        #endif
    }
    #if canImport(LiteRTLM)
    private func awake() async throws -> Gemma? {
        if let gemma { return gemma }
        let g = try await Gemma(model: Self.file, cache: Self.cache); gemma = g; return g
    }
    /// Gives the memory back once an evening is over.
    func rest() { gemma = nil }
    #else
    private struct None { func prepare(_: String) async throws {} }
    private func awake() async throws -> None? { nil }
    func rest() {}
    #endif

    // MARK: the download

    func download() {
        guard state == .absent || isFailed else { return }
        let room = (try? URL.homeDirectory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage ?? 0
        guard room > Self.bytes + 1_000_000_000 else { state = .failed("Your iPhone needs \((Self.bytes + 1_000_000_000).formatted(.byteCount(style: .file))) free."); return }
        state = .fetching(0)
        fetch = Fetch(from: Self.source, to: Self.file, expecting: Self.bytes, mark: Self.mark) { [weak self] s in Task { @MainActor in self?.heard(s) } }
        fetch?.start()
    }
    func stop() { fetch?.cancel(); fetch = nil; state = .absent }
    func remove() { rest(); try? FileManager.default.removeItem(at: Self.folder); try? FileManager.default.removeItem(at: Self.cache); state = .absent }
    private var isFailed: Bool { if case .failed = state { true } else { false } }
    private func heard(_ s: Fetch.Step) {
        guard fetch != nil else { return } // stopped meanwhile
        switch s {
        case .part(let p): state = .fetching(p)
        case .arrived: state = .checking
        case .done: fetch = nil; state = .ready
        case .failed(let why): fetch = nil; state = .failed(why)
        }
    }
}

/// Fetches one big file over Wi-Fi, picks up where it stopped, and keeps it only if it's exactly the right one.
final class Fetch: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    enum Step: Sendable { case part(Double), arrived, done, failed(String) }
    private let from: URL, to: URL, bytes: Int64, mark: String, tell: @Sendable (Step) -> Void
    private var task: URLSessionDownloadTask?, last = 0.0, tries = 0
    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.default; c.allowsExpensiveNetworkAccess = false; c.allowsConstrainedNetworkAccess = false; c.waitsForConnectivity = true; c.timeoutIntervalForRequest = 120
        let q = OperationQueue(); q.maxConcurrentOperationCount = 1
        return URLSession(configuration: c, delegate: self, delegateQueue: q)
    }()

    init(from: URL, to: URL, expecting: Int64, mark: String, tell: @escaping @Sendable (Step) -> Void) { self.from = from; self.to = to; bytes = expecting; self.mark = mark; self.tell = tell }
    func start() { task = session.downloadTask(with: from); task?.resume() }
    func cancel() { session.invalidateAndCancel() }

    func urlSession(_: URLSession, downloadTask: URLSessionDownloadTask, didWriteData: Int64, totalBytesWritten n: Int64, totalBytesExpectedToWrite: Int64) {
        let p = min(1, Double(n) / Double(bytes)); if p - last > 0.002 { last = p; tell(.part(p)) }
    }
    func urlSession(_: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo here: URL) {
        tell(.arrived)
        do {
            guard try Self.sum(here) == mark else { return finish(.failed("The download came through damaged. Try again.")) }
            var folder = to.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var v = URLResourceValues(); v.isExcludedFromBackup = true; try folder.setResourceValues(v)
            try? FileManager.default.removeItem(at: to); try FileManager.default.moveItem(at: here, to: to)
            finish(.done)
        } catch { finish(.failed("It couldn't be kept on this iPhone.")) }
    }
    func urlSession(_: URLSession, task t: URLSessionTask, didCompleteWithError e: Error?) {
        guard let e = e as NSError?, e.code != NSURLErrorCancelled else { return }
        if let so = e.userInfo[NSURLSessionDownloadTaskResumeData] as? Data, tries < 20 { tries += 1; task = session.downloadTask(withResumeData: so); task?.resume(); return }
        finish(.failed("The download stopped. Check your Wi-Fi and try again."))
    }
    private func finish(_ s: Step) { tell(s); session.finishTasksAndInvalidate() }

    static func sum(_ f: URL) throws -> String {
        let h = try FileHandle(forReadingFrom: f); defer { try? h.close() }
        var s = SHA256()
        while let d = try autoreleasepool(invoking: { try h.read(upToCount: 4 << 20) }), !d.isEmpty { s.update(data: d) }
        return s.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
