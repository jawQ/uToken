import Foundation

/// 进程执行抽象协议
public protocol ProcessExecuting: Sendable {
    func executeCLI(
        executablePath: String,
        arguments: [String],
        requests: [String],
        timeoutInterval: TimeInterval
    ) async throws -> [String: Any]
}

/// 默认本地进程执行器
public struct DefaultProcessExecutor: ProcessExecuting, Sendable {
    public init() {}

    public func executeCLI(
        executablePath: String,
        arguments: [String],
        requests: [String],
        timeoutInterval: TimeInterval
    ) async throws -> [String: Any] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()

        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        do {
            try process.run()
        } catch {
            throw CoreError.cliExecutionFailed("启动 CLI 进程失败: \(error.localizedDescription)")
        }

        // 向 stdin 异步写入 JSON-RPC 请求
        let writeTask = Task.detached {
            for req in requests {
                if let data = (req + "\n").data(using: .utf8) {
                    try? stdinPipe.fileHandleForWriting.write(contentsOf: data)
                }
            }
            try? stdinPipe.fileHandleForWriting.close()
        }

        // 读取 stdout 内容
        let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        await writeTask.value

        if process.terminationStatus != 0 {
            let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            let errStr = String(data: errData, encoding: .utf8) ?? "未知 CLI 错误"
            throw CoreError.cliExecutionFailed("退出码 \(process.terminationStatus): \(errStr)")
        }

        let stdoutStr = String(data: stdoutData, encoding: .utf8) ?? ""
        let lines = stdoutStr.components(separatedBy: .newlines)

        var combinedResult: [String: Any] = [:]
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { continue }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let resultDict = json["result"] as? [String: Any] {
                    combinedResult.merge(resultDict) { current, _ in current }
                } else {
                    combinedResult.merge(json) { current, _ in current }
                }
            }
        }

        return combinedResult
    }
}

/// 基于 CLI `codex app-server` JSON-RPC 的用量获取策略
public struct CodexCLIFetcher: ProviderFetchStrategy, Sendable {
    public var name: String { "CLI AppServer Strategy" }
    public var priority: StrategyPriority { .fallback }

    private let fileManager: SendableFileManager
    private let executor: any ProcessExecuting
    private let parser: CodexUsageParser

    public init(
        fileManager: SendableFileManager = SendableFileManager(),
        executor: any ProcessExecuting = DefaultProcessExecutor(),
        parser: CodexUsageParser = CodexUsageParser()
    ) {
        self.fileManager = fileManager
        self.executor = executor
        self.parser = parser
    }

    /// 在系统 PATH 和常见二进制目录中查找 codex 可执行文件
    public static func findCodexExecutable(fileManager: SendableFileManager = SendableFileManager()) -> String? {
        var searchPaths: [String] = []

        if let pathEnv = ProcessInfo.processInfo.environment["PATH"] {
            searchPaths.append(contentsOf: pathEnv.components(separatedBy: ":"))
        }

        let fm = fileManager.raw
        let homeDir = fm.homeDirectoryForCurrentUser.path
        searchPaths.append((homeDir as NSString).appendingPathComponent(".local/bin"))
        searchPaths.append("/opt/homebrew/bin")
        searchPaths.append("/usr/local/bin")

        for dir in searchPaths {
            guard !dir.isEmpty else { continue }
            let fullPath = (dir as NSString).appendingPathComponent("codex")
            if fm.isExecutableFile(atPath: fullPath) {
                return fullPath
            }
        }
        return nil
    }

    public func isAvailable() async -> Bool {
        Self.findCodexExecutable(fileManager: fileManager) != nil
    }

    public func fetchUsage(providerID: ProviderID) async throws -> UsageSnapshot {
        guard let executablePath = Self.findCodexExecutable(fileManager: fileManager) else {
            throw CoreError.cliNotFound
        }

        let arguments = ["-s", "read-only", "-a", "untrusted", "app-server"]
        let rpcRequests = [
            #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}"#,
            #"{"jsonrpc":"2.0","id":2,"method":"account/read","params":{}}"#,
            #"{"jsonrpc":"2.0","id":3,"method":"account/rateLimits/read","params":{}}"#
        ]

        CoreLogger.shared.debug("使用 CLI 从路径 \(executablePath) 获取用量...")

        let rpcData = try await executor.executeCLI(
            executablePath: executablePath,
            arguments: arguments,
            requests: rpcRequests,
            timeoutInterval: 15.0
        )

        return try parser.parse(dict: rpcData, fetchSource: .cliAppServer)
    }
}
