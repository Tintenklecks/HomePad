import Darwin
import Foundation

enum Machine {
  static func cpuTicks() throws -> [UInt32] {
    var info = host_cpu_load_info()
    var size = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / 4)
    let status = withUnsafeMutablePointer(to: &info) { pointer in
      pointer.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
        host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &size)
      }
    }
    guard status == KERN_SUCCESS else { throw Failure.unavailable }
    let t = info.cpu_ticks
    return [t.0, t.1, t.2, t.3]
  }
  static func system() throws -> Card {
    let start = try cpuTicks()
    Thread.sleep(forTimeInterval: 0.4)
    let values = zip(try cpuTicks(), start).map { Double($0 &- $1) }
    let cpu = 100 * (1 - values[2] / max(1, values.reduce(0, +)))
    var vm = vm_statistics64()
    var size = mach_msg_type_number_t(MemoryLayout.size(ofValue: vm) / 4)
    let status = withUnsafeMutablePointer(to: &vm) { pointer in
      pointer.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
        host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &size)
      }
    }
    guard status == KERN_SUCCESS else { throw Failure.unavailable }
    let available = Double(vm.free_count + vm.inactive_count) * Double(getpagesize())
    let ram = 100 * (1 - available / Double(ProcessInfo.processInfo.physicalMemory))
    let disk = try FileManager.default.attributesOfFileSystem(forPath: Paths.home.path)
    guard let free = (disk[.systemFreeSize] as? NSNumber)?.doubleValue,
      let capacity = (disk[.systemSize] as? NSNumber)?.doubleValue, capacity > 0
    else { throw Failure.unavailable }
    func percent(_ value: Double) -> String { String(max(0, min(100, Int(value.rounded())))) }
    return Card(
      meters: [
        ["CPU", percent(cpu)], ["RAM", percent(ram)],
        ["Disk", percent(100 * (1 - free / capacity))],
      ], note: String(format: "%.1f GiB frei", free / 1_073_741_824))
  }
  static func network() throws -> Card {
    let lines = try Command.text("/usr/sbin/netstat", ["-ibn", "-I", "en0"]).split(separator: "\n")
    let fields =
      lines.first { $0.contains("<Link#") }?.split(whereSeparator: { $0.isWhitespace }) ?? []
    guard fields.count >= 10, let rx = Double(fields[6]), let tx = Double(fields[9]) else {
      throw Failure.unavailable
    }
    func gib(_ n: Double) -> String { String(format: "%.2f GiB", n / 1_073_741_824) }
    return Card(rows: [
      ["Empfangen", gib(rx)], ["Gesendet", gib(tx)], ["Schnittstelle", "en0 · kumuliert"],
    ])
  }
  static func services() throws -> Card {
    let count = try Command.text("/bin/ps", ["-axo", "pid="]).split(separator: "\n").count
    let sockets = try Command.text("/usr/sbin/lsof", ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fcn"])
    let ports = listeners(sockets)
    var boot = timeval()
    var size = MemoryLayout.size(ofValue: boot)
    guard sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0 else {
      throw Failure.unavailable
    }
    return Card(
      rows: [
        ["Prozesse", String(count)], ["TCP-Ports", String(ports.count)],
        ["Mac aktiv seit", stamp(Date(timeIntervalSince1970: Double(boot.tv_sec)))],
      ], lists: [PanelList("TCP-Ports", ports)])
  }
  static func listeners(_ sockets: String) -> [PanelList.Entry] {
    var names = [Int: Set<String>]()
    var process = ""
    for line in sockets.split(whereSeparator: \.isNewline) {
      if line.first == "p" { process = "" }
      if line.first == "c" { process = String(line.dropFirst()) }
      guard line.first == "n", let raw = line.split(separator: ":").last,
        let port = Int(raw), (1...65535).contains(port)
      else { continue }
      names[port, default: []].insert(process.isEmpty ? "Unbekannt" : process)
    }
    return names.keys.sorted().map {
      PanelList.Entry(
        title: names[$0, default: []].sorted().joined(separator: ", "), detail: String($0))
    }
  }
  static func docker() throws -> Card {
    let socket = Paths.home.appending(path: ".docker/run/docker.sock")
    guard FileManager.default.fileExists(atPath: socket.path) else {
      return Card(note: "Lokaler Docker-Socket nicht verfügbar")
    }
    let cli = "/usr/local/bin/docker"
    let host = ["--host", "unix://" + socket.path]
    do {
      let stats = try Command.text(
        cli, host + ["stats", "--no-stream", "--format", DockerContainer.format])
      return try DockerContainer.card(from: stats)
    } catch {
      let names = try Command.text(cli, host + ["ps", "--format", "{{.Names}}"])
      return try DockerContainer.card(from: names, namesOnly: true)
    }
  }
  static func printing() throws -> Card {
    let root = Paths.home.appending(path: "3D-Models")
    guard
      let files = FileManager.default.enumerator(
        at: root, includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey])
    else { throw Failure.unavailable }
    var dates = [Date]()
    for case let file as URL in files where file.pathExtension.lowercased() == "gcode" {
      if let v = try? file.resourceValues(forKeys: [.contentModificationDateKey, .isRegularFileKey]
      ), v.isRegularFile == true, let d = v.contentModificationDate {
        dates.append(d)
      }
    }
    return Card(rows: [
      ["G-Code-Dateien", String(dates.count)], ["Letzte Änderung", dates.max().map(stamp) ?? "–"],
      ["Druckstatus", "Unbekannt"],
    ])
  }
}
