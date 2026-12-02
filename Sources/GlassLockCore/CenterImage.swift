import CoreGraphics
import Foundation

/// The optional picture shown in the middle of the lock screen.
public struct CenterImageStore {
    public enum StoreError: Error, Equatable {
        case unsupportedType(String)
    }

    public static let supportedExtensions = ["png", "jpg", "jpeg", "heic", "tiff", "gif"]
    private static let baseName = "center-image"

    private let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /// The saved image, if one has been chosen.
    public var currentURL: URL? {
        Self.supportedExtensions
            .map { directory.appendingPathComponent("\(Self.baseName).\($0)") }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// Copies the image in, replacing any previous one. The extension is kept (lowercased).
    /// The new file is copied in under a temporary name first, so if the copy fails the
    /// current image is left exactly as it was.
    @discardableResult
    public func save(from source: URL) throws -> URL {
        let ext = source.pathExtension.lowercased()
        guard Self.supportedExtensions.contains(ext) else {
            throw StoreError.unsupportedType(ext)
        }
        try ensurePrivateDirectory(directory)
        let incoming = directory.appendingPathComponent(".incoming-\(UUID().uuidString).\(ext)")
        do {
            try FileManager.default.copyItem(at: source, to: incoming)
        } catch {
            try? FileManager.default.removeItem(at: incoming)
            throw error
        }
        try clear()
        let destination = directory.appendingPathComponent("\(Self.baseName).\(ext)")
        try FileManager.default.moveItem(at: incoming, to: destination)
        return destination
    }

    public func clear() throws {
        while let url = currentURL {
            try FileManager.default.removeItem(at: url)
        }
    }
}

public enum CenterImageLayout {
    /// Scales the image to fit within half the screen width and 30% of its height, keeping its
    /// shape — leaves clear space above the name and password field.
    public static func fittedSize(image: CGSize, screen: CGSize) -> CGSize {
        guard image.width > 0, image.height > 0 else { return .zero }
        let scale = min(screen.width * 0.5 / image.width, screen.height * 0.3 / image.height)
        return CGSize(width: image.width * scale, height: image.height * scale)
    }
}
