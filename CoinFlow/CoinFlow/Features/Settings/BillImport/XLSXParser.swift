import Foundation
import ZIPFoundation

/// Minimal XLSX parser for reading WeChat bill export files.
///
/// XLSX is a ZIP archive of XML files. We only need two files from the archive:
/// - `xl/sharedStrings.xml` — all unique string values, indexed by position
/// - `xl/worksheets/sheet1.xml` — row/cell data, referencing shared strings by index
///
/// This parser uses Foundation's `XMLParser` (SAX-based) for XML parsing and
/// ZIPFoundation for archive extraction. No other dependencies required.
enum XLSXParser {

    /// One row from the sheet, keyed by column letter → cell value.
    typealias XLSXRow = [String: String]

    struct XLSXResult {
        /// Data rows after header, keyed by Chinese column name.
        let rows: [[String: String]]
        /// Header names (e.g. ["交易时间", "交易类型", ...])
        let headers: [String]
        /// 1-based row index of the header row in the sheet.
        let headerRowIndex: Int
        /// Total rows in the sheet (including metadata before header).
        let totalSheetRows: Int
    }

    // MARK: - Public API

    static func parse(url: URL) throws -> XLSXResult {
        guard let archive = Archive(url: url, accessMode: .read) else {
            throw ParseError(line: 0, message: "无法打开 XLSX 文件（ZIP 解压失败），请确认文件未损坏")
        }

        let sharedStrings = try parseSharedStrings(from: archive)
        let allRows = try parseSheet1(from: archive, sharedStrings: sharedStrings)

        guard !allRows.isEmpty else {
            throw ParseError(line: 0, message: "XLSX 文件中没有数据行，请确认是微信导出的账单文件")
        }

        guard let headerIdx = findHeaderRow(allRows) else {
            throw ParseError(line: 0, message: "未找到微信账单表头行（缺少「交易时间」和「交易类型」列），请确认文件为微信支付导出的账单")
        }

        let headerRow = allRows[headerIdx]
        let columnMap = buildColumnMap(headerRow)
        guard columnMap.count >= 2 else {
            throw ParseError(line: 0, message: "表头行列映射失败，请确认文件格式正确")
        }

        let dataRows: [[String: String]] = allRows[(headerIdx + 1)...].compactMap { row in
            let mapped = applyColumnMap(row, columnMap: columnMap)
            guard mapped.values.contains(where: { !$0.isEmpty }) else { return nil }
            return mapped
        }

        return XLSXResult(
            rows: dataRows,
            headers: columnMap.values.map { $0 },
            headerRowIndex: headerIdx + 1,
            totalSheetRows: allRows.count
        )
    }

    // MARK: - Shared Strings

    private static func parseSharedStrings(from archive: Archive) throws -> [String] {
        guard let entry = archive["xl/sharedStrings.xml"] else {
            throw ParseError(line: 0, message: "XLSX 文件缺少 sharedStrings.xml，请确认文件完整")
        }
        var data = Data()
        var totalBytes = 0
        _ = try archive.extract(entry, bufferSize: 4096) { chunk in
            data.append(chunk)
            totalBytes += chunk.count
        }
        guard totalBytes > 0 else {
            throw ParseError(line: 0, message: "sharedStrings.xml 为空，请确认文件完整")
        }

        let delegate = SharedStringsDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else {
            let err = parser.parserError?.localizedDescription ?? "未知错误"
            throw ParseError(line: 0, message: "解析 sharedStrings.xml 失败：\(err)")
        }
        return delegate.strings
    }

    // MARK: - Sheet Data

    private static func parseSheet1(from archive: Archive, sharedStrings: [String]) throws -> [XLSXRow] {
        guard let entry = archive["xl/worksheets/sheet1.xml"] else {
            throw ParseError(line: 0, message: "XLSX 文件缺少 sheet1.xml，请确认文件完整")
        }
        var data = Data()
        var totalBytes = 0
        _ = try archive.extract(entry, bufferSize: 4096) { chunk in
            data.append(chunk)
            totalBytes += chunk.count
        }
        guard totalBytes > 0 else {
            throw ParseError(line: 0, message: "sheet1.xml 为空，请确认文件完整")
        }

        let delegate = Sheet1Delegate(sharedStrings: sharedStrings)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else {
            let err = parser.parserError?.localizedDescription ?? "未知错误"
            throw ParseError(line: 0, message: "解析 sheet1.xml 失败：\(err)")
        }
        return delegate.rows
    }

    // MARK: - Header Detection

    /// Finds the first row containing both "交易时间" and "交易类型".
    private static func findHeaderRow(_ rows: [XLSXRow]) -> Int? {
        for (i, row) in rows.enumerated() {
            let vals = row.values.map { $0.trimmingCharacters(in: .whitespaces) }
            if vals.contains(where: { $0.contains("交易时间") })
                && vals.contains(where: { $0.contains("交易类型") }) {
                return i
            }
        }
        return nil
    }

    /// Maps column letters (A, B, C...) to header names.
    private static func buildColumnMap(_ headerRow: XLSXRow) -> [String: String] {
        var map: [String: String] = [:]
        for (col, value) in headerRow {
            let t = value.trimmingCharacters(in: .whitespaces)
            if !t.isEmpty { map[col] = t }
        }
        return map
    }

    /// Converts column-letter-keyed row → header-name-keyed row.
    private static func applyColumnMap(_ row: XLSXRow, columnMap: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (col, headerName) in columnMap {
            result[headerName] = row[col]?.trimmingCharacters(in: .whitespaces) ?? ""
        }
        return result
    }
}

// MARK: - XML Parser Delegates (SAX)

private final class SharedStringsDelegate: NSObject, XMLParserDelegate {
    var strings: [String] = []
    private var buf = ""
    private var inT = false
    private var inSI = false

    func parser(_ parser: XMLParser, didStartElement name: String,
                namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String] = [:]) {
        if name == "si" { inSI = true; buf = "" }
        else if inSI && name == "t" { inT = true; buf = "" }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inT { buf += string }
    }

    func parser(_ parser: XMLParser, didEndElement name: String,
                namespaceURI: String?, qualifiedName: String?) {
        if name == "si" { strings.append(buf); inSI = false }
        else if name == "t" { inT = false }
    }
}

private final class Sheet1Delegate: NSObject, XMLParserDelegate {
    let sharedStrings: [String]
    var rows: [XLSXParser.XLSXRow] = []

    private var curRow: XLSXParser.XLSXRow = [:]
    private var curCol = ""
    private var curType = ""
    private var curVal = ""
    private var inV = false
    private var inRow = false

    init(sharedStrings: [String]) { self.sharedStrings = sharedStrings }

    func parser(_ parser: XMLParser, didStartElement name: String,
                namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String] = [:]) {
        switch name {
        case "row": inRow = true; curRow = [:]
        case "c":
            if let ref = attributes["r"] {
                curCol = String(ref.prefix(while: { $0.isLetter }))
            }
            curType = attributes["t"] ?? ""
            curVal = ""
        case "v": if inRow { inV = true }
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inV { curVal += string }
    }

    func parser(_ parser: XMLParser, didEndElement name: String,
                namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "v": inV = false
        case "c":
            if curType == "s", let idx = Int(curVal), idx < sharedStrings.count {
                curRow[curCol] = sharedStrings[idx]
            } else {
                curRow[curCol] = curVal
            }
            curCol = ""; curType = ""; curVal = ""
        case "row": rows.append(curRow); inRow = false
        default: break
        }
    }
}
