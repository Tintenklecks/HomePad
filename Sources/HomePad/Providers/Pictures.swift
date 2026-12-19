import Foundation
import ImageIO
import UniformTypeIdentifiers

actor Pictures {
  private var cache = [URL: (Date, Data)]()
  func image(index: Int, personal: Bool) throws -> Data {
    let list: [URL]
    if personal {
      guard try Paths.gallery.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true
      else { throw Failure.invalid }
      list = Array(
        try Development.children(Paths.gallery).filter { file in
          guard ["jpg", "jpeg", "png"].contains(file.pathExtension.lowercased()),
            let v = try? file.resourceValues(forKeys: [
              .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey,
            ])
          else { return false }
          return v.isRegularFile == true && v.isSymbolicLink == false
            && (v.fileSize ?? Int.max) < 25_000_000
        }.sorted { $0.lastPathComponent < $1.lastPathComponent }.prefix(100))
    } else {
      list = ["Sonoma", "Mac Blue", "iMac Orange", "Mac Purple"].map {
        URL(filePath: "/System/Library/Desktop Pictures/" + $0 + ".heic")
      }.filter { FileManager.default.fileExists(atPath: $0.path) }
    }
    guard index >= 0, !list.isEmpty else { throw Failure.unavailable }
    let file = list[index % list.count]
    let date =
      try file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
      ?? Date.now
    if let (stored, data) = cache[file], stored == date { return data }
    let data = try Self.thumbnail(file)
    if cache.count >= 6, let old = cache.keys.first { cache[old] = nil }
    cache[file] = (date, data)
    return data
  }
  static func thumbnail(_ file: URL) throws -> Data {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1024,
    ]
    let buffer = NSMutableData()
    guard let src = CGImageSourceCreateWithURL(file as CFURL, nil),
      let info = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
      let width = info[kCGImagePropertyPixelWidth] as? Double,
      let height = info[kCGImagePropertyPixelHeight] as? Double,
      width * height <= 32_000_000 || file.pathExtension == "heic",
      let image = CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary),
      let output = CGImageDestinationCreateWithData(
        buffer, UTType.jpeg.identifier as CFString, 1, nil)
    else { throw Failure.invalid }
    CGImageDestinationAddImage(
      output, image, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
    guard CGImageDestinationFinalize(output) else { throw Failure.invalid }
    return buffer as Data
  }
}
