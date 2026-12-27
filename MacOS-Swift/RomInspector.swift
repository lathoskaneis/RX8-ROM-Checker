import Foundation
import CryptoKit

struct RomInspection: Encodable {
    let fileName: String
    let sizeBytes: Int
    let expectedSize: Bool
    let strategyID: String?
    let calibrationIDs: [String]
    let invalidCalibrationMarkers: Int
    let sha256: String

    static let expectedROMSize = 512 * 1024
    static let maxFileSize = 32 * 1024 * 1024
    private static let marker = Array("Copr.DENSO2000SSW-".utf8)

    static func inspect(data: Data, fileName: String) throws -> RomInspection {
        guard !data.isEmpty else { throw InspectionError.emptyFile }
        guard data.count <= maxFileSize else { throw InspectionError.fileTooLarge }
        let bytes = [UInt8](data)
        func identifier(_ range: Range<Int>) -> String? {
            guard range.lowerBound >= 0, range.upperBound <= bytes.count else { return nil }
            let slice = bytes[range]
            guard slice.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) }) else {
                return nil
            }
            return String(bytes: slice, encoding: .ascii)
        }

        let strategy = identifier(0x2000..<0x2008)
        var ids = [String]()
        var invalid = 0
        if bytes.count >= marker.count {
            for offset in 0...(bytes.count - marker.count) {
                guard bytes[offset..<(offset + marker.count)].elementsEqual(marker) else { continue }
                let start = offset + marker.count
                if let id = identifier(start..<(start + 9)) {
                    if !ids.contains(id) { ids.append(id) }
                } else {
                    invalid += 1
                }
            }
        }
        return RomInspection(fileName: fileName, sizeBytes: data.count,
                             expectedSize: data.count == expectedROMSize,
                             strategyID: strategy, calibrationIDs: ids,
                             invalidCalibrationMarkers: invalid,
                             sha256: SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined())
    }

    static func inspect(file url: URL) throws -> RomInspection {
        guard url.isFileURL else { throw InspectionError.notAFile }
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw InspectionError.notAFile
        }
        guard let size = (attributes[.size] as? NSNumber)?.int64Value else {
            throw InspectionError.cannotReadSize
        }
        guard size <= Int64(maxFileSize) else { throw InspectionError.fileTooLarge }
        return try inspect(data: Data(contentsOf: url), fileName: url.lastPathComponent)
    }
}

enum InspectionError: LocalizedError {
    case emptyFile, fileTooLarge, notAFile, cannotReadSize
    var errorDescription: String? {
        switch self {
        case .emptyFile: return "The selected file is empty."
        case .fileTooLarge: return "The file exceeds the 32 MB limit."
        case .notAFile: return "Choose a regular file, not a folder."
        case .cannotReadSize: return "The file size could not be read."
        }
    }
}
