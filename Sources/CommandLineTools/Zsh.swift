import Darwin
import Foundation
import Synchronization

public enum Zsh {
    enum Error: Swift.Error {
        case commandFailure(command: String, directory: URL?)
    }

    /// The currently running process, used to allow a SIGINT to terminate a long running task.
    private static let currentProcess = Mutex<Process?>(nil)

    /// A default directory to used when `run(command:)` is called without a directory specified.
    private static let _defaultDirectory = Mutex<URL?>(nil)
    public static var defaultDirectory: URL? {
        get { _defaultDirectory.withLock { $0 } }
        set { _defaultDirectory.withLock { $0 = newValue } }
    }

    @discardableResult
    /// Runs the given command, waiting for it to complete before returning.
    /// - Parameters:
    ///   - command: The command to be run.
    ///   - directory: An optional working directory in which to run the command. When omitted, ``defaultDirectory`` will be used if set.
    ///   - environment: The environment to use when running the command. When omitted, the environment will be inherited from the caller's process.
    ///   - captureStandardOutput: A flag to control whether or not the command output is captured or printed to the terminal
    /// - Returns: The output of the command if `captureStandardOutput == true` and the command printed something.
    public static func run(command: String, directory: URL? = nil, environment: [String: String]? = nil, captureStandardOutput: Bool = true) throws -> String? {
        let process = Process()
        let outputPipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-cu", command]
        process.currentDirectoryURL = directory ?? defaultDirectory
        
        if let environment {
            // Despite this property being optional, setting it to nil behaves like setting it to [:] 🤨
            process.environment = environment
        }
        
        if captureStandardOutput {
            process.standardOutput = outputPipe
        }
        
        currentProcess.withLock { $0 = process }
        defer { currentProcess.withLock { $0 = nil } }
        signal(SIGINT) { _ in Zsh.currentProcess.withLock { $0?.terminate() } }
        
        try process.run()
        
        // Read the output before calling waitUntilExit, otherwise the process would suspend and never
        // resume if it had more data to write than the pipe's buffer can hold.
        var readError: Swift.Error?
        var outputData: Data?
        do {
            outputData = captureStandardOutput ? try outputPipe.fileHandleForReading.readToEnd() : nil
        } catch {
            readError = error
        }
        
        process.waitUntilExit()
        
        guard process.terminationReason == .exit, process.terminationStatus == 0 else {
            throw Error.commandFailure(command: command, directory: directory ?? defaultDirectory)
        }
        
        if let readError {
            throw readError
        }
        
        guard let outputData else { return nil }
        return String(data: outputData, encoding: .utf8)
    }
}
