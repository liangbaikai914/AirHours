import Foundation
import Compression

enum HealthExportError: LocalizedError {
    case invalidFile
    case invalidZip
    case exportXMLNotFound
    case unsupportedCompression
    case tooLarge
    case parseFailed

    var errorDescription: String? {
        switch self {
        case .invalidFile: return "无法读取该文件"
        case .invalidZip: return "ZIP 文件格式无法识别（若为 ZIP64 大文件，请解压后在 App 中选择 export.xml）"
        case .exportXMLNotFound: return "压缩包内未找到 XML 数据文件，请确认选择的是健康 App 导出的数据压缩包，或其中的 .xml 文件"
        case .unsupportedCompression: return "压缩包使用了不支持的压缩方式，请解压后直接选择 export.xml"
        case .tooLarge: return "export.xml 体积过大，无法解析"
        case .parseFailed: return "export.xml 解析失败"
        }
    }
}

enum HealthExportImporter {
    static func importSamples(from url: URL) throws -> [UsageSample] {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        var tempFile: URL?
        defer { if let tempFile { try? FileManager.default.removeItem(at: tempFile) } }

        // 按文件内容判断类型（不依赖文件名/扩展名与语言）
        let head = Self.readHead(of: url)
        let isZip = head.count >= 2
            && head[head.startIndex] == 0x50
            && head[head.startIndex + 1] == 0x4B

        let xmlURL: URL
        if isZip {
            xmlURL = try extractExportXML(from: url)
            tempFile = xmlURL
        } else {
            xmlURL = url
        }

        guard let parser = XMLParser(contentsOf: xmlURL) else {
            throw HealthExportError.invalidFile
        }
        let delegate = HealthExportParser()
        parser.delegate = delegate
        guard parser.parse() else {
            throw parser.parserError ?? HealthExportError.parseFailed
        }
        return delegate.samples
    }

    private static func readHead(of url: URL) -> Data {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return Data() }
        defer { try? handle.close() }
        return (try? handle.read(upToCount: 512)) ?? Data()
    }

    private static func extractExportXML(from zipURL: URL) throws -> URL {
        guard let data = try? Data(contentsOf: zipURL, options: .mappedIfSafe) else {
            throw HealthExportError.invalidFile
        }
        let entries = try ZipReader.entries(in: data)
        // 不依赖英文文件名：取压缩包里体积最大的 .xml 数据文件（排除 *_cda.xml）
        let xmlEntries = entries.filter {
            !$0.name.hasSuffix("/") && $0.name.lowercased().hasSuffix(".xml")
        }
        guard !xmlEntries.isEmpty else {
            throw HealthExportError.exportXMLNotFound
        }
        let primary = xmlEntries.filter { !$0.name.lowercased().contains("cda") }
        let pool = primary.isEmpty ? xmlEntries : primary
        guard let entry = pool.max(by: { $0.uncompressedSize < $1.uncompressedSize }) else {
            throw HealthExportError.exportXMLNotFound
        }
        let xmlData = try ZipReader.extract(entry, from: data)
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("airhours-export-\(UUID().uuidString).xml")
        try xmlData.write(to: tmp, options: .atomic)
        return tmp
    }
}

// MARK: - 最小 ZIP 读取器（支持 stored / deflate）

struct ZipEntry {
    let name: String
    let method: UInt16
    let compressedSize: Int
    let uncompressedSize: Int
    let localHeaderOffset: Int
}

enum ZipReader {
    static func entries(in data: Data) throws -> [ZipEntry] {
        let minEOCD = 22
        guard data.count >= minEOCD else { throw HealthExportError.invalidZip }

        var eocdOffset = -1
        var cursor = data.count - minEOCD
        let lowerBound = max(0, data.count - 65557)
        while cursor >= lowerBound {
            if data.readUInt32LE(cursor) == 0x06054b50 {
                eocdOffset = cursor
                break
            }
            cursor -= 1
        }
        guard eocdOffset >= 0 else { throw HealthExportError.invalidZip }

        let totalEntries = Int(data.readUInt16LE(eocdOffset + 10))
        let cdSize = Int(data.readUInt32LE(eocdOffset + 12))
        let cdOffset = Int(data.readUInt32LE(eocdOffset + 16))
        guard cdOffset >= 0, cdSize >= 0, cdOffset + cdSize <= data.count else {
            throw HealthExportError.invalidZip
        }

        var entries: [ZipEntry] = []
        var p = cdOffset
        for _ in 0..<totalEntries {
            guard p + 46 <= data.count, data.readUInt32LE(p) == 0x02014b50 else {
                throw HealthExportError.invalidZip
            }
            let method = data.readUInt16LE(p + 10)
            let compSize = Int(data.readUInt32LE(p + 20))
            let uncompSize = Int(data.readUInt32LE(p + 24))
            let nameLen = Int(data.readUInt16LE(p + 28))
            let extraLen = Int(data.readUInt16LE(p + 30))
            let commentLen = Int(data.readUInt16LE(p + 32))
            let localOffset = Int(data.readUInt32LE(p + 42))
            guard p + 46 + nameLen <= data.count else { throw HealthExportError.invalidZip }
            let name = String(
                data: data.subdata(in: (p + 46)..<(p + 46 + nameLen)),
                encoding: .utf8
            ) ?? ""
            entries.append(
                ZipEntry(
                    name: name,
                    method: method,
                    compressedSize: compSize,
                    uncompressedSize: uncompSize,
                    localHeaderOffset: localOffset
                )
            )
            p += 46 + nameLen + extraLen + commentLen
        }
        return entries
    }

    static func extract(_ entry: ZipEntry, from data: Data) throws -> Data {
        let lh = entry.localHeaderOffset
        guard lh >= 0, lh + 30 <= data.count, data.readUInt32LE(lh) == 0x04034b50 else {
            throw HealthExportError.invalidZip
        }
        let nameLen = Int(data.readUInt16LE(lh + 26))
        let extraLen = Int(data.readUInt16LE(lh + 28))
        let start = lh + 30 + nameLen + extraLen
        let end = start + entry.compressedSize
        guard start >= 0, end <= data.count, end >= start else {
            throw HealthExportError.invalidZip
        }
        let payload = data.subdata(in: start..<end)
        switch entry.method {
        case 0:
            return payload
        case 8:
            return try inflate(payload, uncompressedSize: entry.uncompressedSize)
        default:
            throw HealthExportError.unsupportedCompression
        }
    }

    private static func inflate(_ input: Data, uncompressedSize: Int) throws -> Data {
        guard uncompressedSize > 0, uncompressedSize <= 1_200_000_000, !input.isEmpty else {
            throw HealthExportError.tooLarge
        }
        var output = Data(count: uncompressedSize)
        let decoded: Int = output.withUnsafeMutableBytes { dst -> Int in
            input.withUnsafeBytes { src -> Int in
                guard let dstBase = dst.bindMemory(to: UInt8.self).baseAddress,
                      let srcBase = src.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                return compression_decode_buffer(dstBase, uncompressedSize, srcBase, input.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard decoded > 0 else { throw HealthExportError.unsupportedCompression }
        if decoded < uncompressedSize {
            output.removeSubrange(decoded..<uncompressedSize)
        }
        return output
    }
}

private extension Data {
    func readUInt16LE(_ offset: Int) -> UInt16 {
        UInt16(self[startIndex + offset]) | (UInt16(self[startIndex + offset + 1]) << 8)
    }

    func readUInt32LE(_ offset: Int) -> UInt32 {
        let b0 = UInt32(self[startIndex + offset])
        let b1 = UInt32(self[startIndex + offset + 1]) << 8
        let b2 = UInt32(self[startIndex + offset + 2]) << 16
        let b3 = UInt32(self[startIndex + offset + 3]) << 24
        return b0 | b1 | b2 | b3
    }
}

// MARK: - export.xml 流式解析

final class HealthExportParser: NSObject, XMLParserDelegate {
    private(set) var samples: [UsageSample] = []

    private static let targetType = "HKQuantityTypeIdentifierHeadphoneAudioExposure"
    private static let unknownDevice = "未知蓝牙耳机"
    private static let dateFormats = ["yyyy-MM-dd HH:mm:ss Z", "yyyy-MM-dd HH:mm:ss ZZZZ"]

    private lazy var formatters: [DateFormatter] = Self.dateFormats.map { format in
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = format
        return df
    }

    private var inRecord = false
    private var startDate: Date?
    private var endDate: Date?
    private var sourceName: String?
    private var metadataDevice: String?
    private var metadataValues: [String] = []
    private var deviceName: String?
    private var deviceModel: String?

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName == "Record" {
            inRecord = attributeDict["type"] == Self.targetType
            guard inRecord else { return }
            startDate = parseDate(attributeDict["startDate"])
            endDate = parseDate(attributeDict["endDate"])
            sourceName = attributeDict["sourceName"]
            metadataDevice = nil
            metadataValues = []
            if let device = attributeDict["device"] {
                deviceName = Self.extractDeviceField("name", from: device)
                deviceModel = Self.extractDeviceField("model", from: device)
            } else {
                deviceName = nil
                deviceModel = nil
            }
        } else if inRecord && elementName == "MetadataEntry" {
            let key = attributeDict["key"] ?? ""
            let value = attributeDict["value"] ?? ""
            if !value.isEmpty {
                metadataValues.append(value)
                if key == "HKDeviceName" || key == "DeviceName" || key == "HKMetadataKeyDeviceName" {
                    metadataDevice = value
                }
            }
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        guard elementName == "Record", inRecord else { return }
        inRecord = false
        guard let start = startDate, let end = endDate, end > start else { return }
        let key = resolveDeviceKey()
        samples.append(UsageSample(deviceKey: key, start: start, end: end))
    }

    private func resolveDeviceKey() -> String {
        if let meta = metadataDevice?.trimmingCharacters(in: .whitespacesAndNewlines), !meta.isEmpty {
            return meta
        }
        // 元数据里带品牌/型号关键词的值优先
        for value in metadataValues {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && Self.looksLikeHeadphone(trimmed) { return trimmed }
        }
        var deviceCandidates: [String] = []
        for candidate in [deviceName, deviceModel, sourceName] {
            if let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
                deviceCandidates.append(trimmed)
            }
        }
        for name in deviceCandidates where Self.looksLikeHeadphone(name) {
            return name
        }
        for name in deviceCandidates where !Self.isAppleSourceDevice(name) {
            return name
        }
        return Self.unknownDevice
    }

    private static func isAppleSourceDevice(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.contains("iphone") || lower.contains("ipad") || lower.contains("watch")
    }

    private static func looksLikeHeadphone(_ name: String) -> Bool {
        if HeadphoneCatalog.match(name: name) != nil { return true }
        let lower = name.lowercased()
        let hints = ["airpods", "freebuds", "enco", "redmi", "xiaomi", "buds", "beats", "headphone", "耳机"]
        return hints.contains { lower.contains($0) }
    }

    private static func extractDeviceField(_ field: String, from device: String) -> String? {
        for part in device.split(separator: ",") {
            let piece = part.trimmingCharacters(in: .whitespaces)
            if piece.hasPrefix(field + ":") {
                let value = piece.dropFirst(field.count + 1).trimmingCharacters(in: .whitespaces)
                return value.isEmpty ? nil : value
            }
        }
        return nil
    }

    private func parseDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        for formatter in formatters {
            if let date = formatter.date(from: raw) { return date }
        }
        return nil
    }
}
