import Foundation

/// Synchronous macOS utilities run off the cooperative Swift executor.
func background<T: Sendable>(_ body: @escaping @Sendable () throws -> T) async throws -> T {
  try await withCheckedThrowingContinuation { continuation in
    DispatchQueue.global(qos: .utility).async { continuation.resume(with: Result { try body() }) }
  }
}

enum Command {
  static func run(
    _ path: String, _ args: [String] = [], seconds: Double = 6, limit: Int = 1_048_576,
    plugin: Bool = false
  ) throws -> Data {
    let task = Process()
    task.executableURL = URL(filePath: path)
    task.arguments = args
    task.environment = [
      "PATH": "/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin:/opt/homebrew/bin",
      "LANG": "en_US.UTF-8", "HOME": Paths.home.path, "GIT_TERMINAL_PROMPT": "0",
    ]
    task.currentDirectoryURL = plugin ? URL(filePath: path).deletingLastPathComponent() : Paths.home
    task.standardInput = FileHandle.nullDevice
    task.standardError = FileHandle.nullDevice
    let pipe = Pipe()
    task.standardOutput = pipe
    let fh = pipe.fileHandleForReading
    defer { try? fh.close() }
    let fd = fh.fileDescriptor
    guard fcntl(fd, F_SETFL, O_NONBLOCK) != -1 else { throw Failure.unavailable }
    try task.run()
    defer { if task.isRunning { kill(task.processIdentifier, SIGKILL) } }
    let deadline = ContinuousClock.now.advanced(by: .seconds(seconds))
    var result = Data()
    var chunk = [UInt8](repeating: 0, count: 8192)
    while ContinuousClock.now < deadline {
      let length = read(fd, &chunk, chunk.count)
      if length > 0 {
        guard length + result.count <= limit else { throw Failure.invalid }
        result.append(contentsOf: chunk.prefix(length))
      } else if length == 0 && !task.isRunning {
        guard task.terminationStatus == 0 else { throw Failure.unavailable }
        return result
      } else {
        Thread.sleep(forTimeInterval: 0.012)
      }
    }
    throw Failure.timedOut
  }
  static func text(_ path: String, _ args: [String] = []) throws -> String {
    String(decoding: try run(path, args), as: UTF8.self)
  }
}
