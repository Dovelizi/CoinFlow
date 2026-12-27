import Foundation

enum ImportPlatform: String {
    case alipay = "支付宝"
    case wechat = "微信"
}

struct ImportedBill: Identifiable {
    let id = UUID()
    let occurredAt: Date
    let amount: Decimal
    let direction: CategoryKind
    var categoryId: String
    var billGroupId: String
    let note: String
    let merchantChannel: String
    let originalCategory: String?
    let isDuplicate: Bool
}

struct ParseError: Identifiable, Error {
    let id = UUID()
    let line: Int
    let message: String
}

struct BillImportResult {
    let platform: ImportPlatform
    var bills: [ImportedBill]
    let duplicateCount: Int
    let parseErrors: [ParseError]
    let totalRowCount: Int  // total rows before filtering
    let skippedCount: Int   // rows skipped by rule (closed / non-refund "不计收支" / zero amount)
}

/// Progress reported during parsing.
struct ParseProgress: Equatable {
    let parsed: Int
    let total: Int
}

/// Callback signature for real-time parsing progress updates.
/// Called from a background thread — dispatch to MainActor before updating UI.
typealias ParseProgressCallback = @Sendable (Int, Int) -> Void

enum BillImportParser {

    // MARK: - Main Entry

    /// Parse a bill file with explicit platform (no auto-detection needed).
    /// - `.alipay`: reads CSV (UTF-8 BOM / UTF-8 / GBK fallback).
    /// - `.wechat`: reads XLSX via `XLSXParser`.
    /// - Parameter onProgress: Optional callback `(parsed, total)` called from a background thread
    ///   after each row is processed. Dispatch to `MainActor` before updating UI.
    static func parse(url: URL, platform: ImportPlatform, existingRecords: [Record],
                      onProgress: ParseProgressCallback? = nil) throws -> BillImportResult {
        switch platform {
        case .alipay:
            let data = try Data(contentsOf: url)
            let text = try decodeCSV(data: data).replacingOccurrences(of: "\u{FEFF}", with: "")
            let records = parseCSVRecords(text)
            guard let headerIdx = records.firstIndex(where: { isAlipayHeader($0.fields) }) else {
                throw ParseError(line: 0, message: "未找到支付宝账单表头行（缺少「交易时间/记录时间」与「收/支/收支类型」列）")
            }
            let headers = records[headerIdx].fields.map(normalizeField)
            let dataRecords = records[(headerIdx + 1)...].filter { record in
                !record.fields.allSatisfy { normalizeField($0).isEmpty }
            }
            return parseAlipayRecords(Array(dataRecords), headers: headers,
                                      existingRecords: existingRecords, onProgress: onProgress)

        case .wechat:
            let xlsx = try XLSXParser.parse(url: url)
            let total = xlsx.rows.count
            var bills: [ImportedBill] = []
            var errors: [ParseError] = []
            var dupCount = 0

            for (i, row) in xlsx.rows.enumerated() {
                let line = xlsx.headerRowIndex + 1 + i
                do {
                    let bill = try parseWechatRow(row, line: line, existingRecords: existingRecords)
                    bills.append(bill)
                    if bill.isDuplicate { dupCount += 1 }
                } catch let e as ParseError {
                    errors.append(e)
                } catch {
                    errors.append(ParseError(line: line, message: error.localizedDescription))
                }
                onProgress?(i + 1, total)
            }

            return BillImportResult(platform: .wechat, bills: bills,
                                    duplicateCount: dupCount, parseErrors: errors,
                                    totalRowCount: xlsx.totalSheetRows, skippedCount: 0)
        }
    }

    // MARK: - CSV Row Iteration

    private struct CSVRecord {
        let fields: [String]
        let line: Int
    }

    private static func parseAlipayRecords(_ records: [CSVRecord], headers: [String],
                                            existingRecords: [Record],
                                            onProgress: ParseProgressCallback? = nil) -> BillImportResult {
        var bills: [ImportedBill] = []
        var errors: [ParseError] = []
        var dupCount = 0
        var skippedCount = 0
        let totalRows = records.count
        let requiredCount = (headers.lastIndex { !$0.isEmpty } ?? 0) + 1
        var processedRowCount = 0

        for record in records {
            processedRowCount += 1
            guard record.fields.count >= requiredCount else {
                errors.append(ParseError(line: record.line, message: "列数不足（期望 \(requiredCount) 列，实际 \(record.fields.count) 列）"))
                onProgress?(processedRowCount, max(totalRows, 1))
                continue
            }
            let row = makeRow(headers: headers, fields: record.fields)
            if shouldSkipAlipayRow(row) {
                skippedCount += 1
                onProgress?(processedRowCount, max(totalRows, 1))
                continue
            }
            do {
                let bill = try parseAlipayRow(row, line: record.line, existingRecords: existingRecords)
                bills.append(bill)
                if bill.isDuplicate { dupCount += 1 }
            } catch let e as ParseError {
                errors.append(e)
            } catch {
                errors.append(ParseError(line: record.line, message: error.localizedDescription))
            }
            onProgress?(processedRowCount, max(totalRows, 1))
        }

        return BillImportResult(platform: .alipay, bills: bills,
                                duplicateCount: dupCount, parseErrors: errors,
                                totalRowCount: totalRows, skippedCount: skippedCount)
    }

    // MARK: - RFC 4180 CSV Records

    private static func parseCSVRecords(_ text: String) -> [CSVRecord] {
        var records: [CSVRecord] = []
        var fields: [String] = []
        var current = ""
        var inQuotes = false
        var line = 1
        var recordStartLine = 1
        let chars = Array(text)
        var i = 0

        while i < chars.count {
            let ch = chars[i]
            if ch == "\"" {
                if inQuotes && i + 1 < chars.count && chars[i + 1] == "\"" {
                    current.append("\"")
                    i += 2
                    continue
                }
                inQuotes.toggle()
                i += 1
                continue
            }
            if ch == "," && !inQuotes {
                fields.append(current)
                current = ""
                i += 1
                continue
            }
            if ch.isNewline && !inQuotes {
                fields.append(current)
                current = ""
                records.append(CSVRecord(fields: fields, line: recordStartLine))
                fields = []
                line += 1
                recordStartLine = line
                i += 1
                continue
            }
            if ch.isNewline {
                current.append("\n")
                line += 1
                i += 1
                continue
            }
            current.append(ch)
            i += 1
        }
        if !current.isEmpty || !fields.isEmpty {
            fields.append(current)
            records.append(CSVRecord(fields: fields, line: recordStartLine))
        }
        return records
    }

    private static func normalizeField(_ raw: String) -> String {
        raw.replacingOccurrences(of: "\u{FEFF}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func makeRow(headers: [String], fields: [String]) -> [String: String] {
        var row: [String: String] = [:]
        for (idx, header) in headers.enumerated() where !header.isEmpty && idx < fields.count {
            row[header] = normalizeField(fields[idx])
        }
        return row
    }

    // MARK: - Encoding Detection

    private static func decodeCSV(data: Data) throws -> String {
        // 1. UTF-8 BOM (EF BB BF)
        if data.count >= 3 && data[0] == 0xEF && data[1] == 0xBB && data[2] == 0xBF {
            let stripped = data.subdata(in: 3..<data.count)
            if let text = String(data: stripped, encoding: .utf8) { return text }
        }
        // 2. Plain UTF-8
        if let text = String(data: data, encoding: .utf8) { return text }
        // 3. GBK / GB18030 — Alipay default encoding
        if let text = decodeGBK(data) { return text }
        throw ParseError(line: 0, message: "无法识别文件编码（尝试 UTF-8 BOM / UTF-8 / GBK 均失败）")
    }

    private static func decodeGBK(_ data: Data) -> String? {
        // Try multiple Chinese encodings: GB18030 → GBK → GB2312
        let cfEncodings: [CFStringEncoding] = [0x0634, 0x0632, 0x0620]
        for cfEnc in cfEncodings {
            let nsEnc = CFStringConvertEncodingToNSStringEncoding(cfEnc)
            guard nsEnc != UInt(kCFStringEncodingInvalidId) else { continue }
            if let text = NSString(data: data, encoding: nsEnc) as String? {
                return text
            }
        }
        return nil
    }

    // MARK: - Header Detection (CSV only)

    private static func isAlipayHeader(_ fields: [String]) -> Bool {
        let set = Set(fields.map(normalizeField))
        let hasTime = set.contains("交易时间") || set.contains("记录时间")
        let hasDirection = set.contains("收/支") || set.contains("收支类型")
        return hasTime && hasDirection && set.contains("金额")
    }

    // MARK: - Row Parsing

    private static func parseAlipayRow(_ row: [String: String], line: Int, existingRecords: [Record]) throws -> ImportedBill {
        guard let timeStr = row["交易时间"] ?? row["记录时间"], let occurredAt = parseTime(timeStr) else {
            throw ParseError(line: line, message: "缺少或无法解析记录时间")
        }
        guard let amountStr = row["金额"], let amount = parseAlipayAmount(amountStr) else {
            throw ParseError(line: line, message: "缺少或无法解析金额")
        }
        let merchant = row["交易对方"] ?? ""
        let product = row["商品说明"] ?? ""
        let remark = row["备注"] ?? ""
        let note = [merchant, product, remark]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != "/" }
            .joined(separator: " - ")
        let originalCat = row["交易分类"] ?? row["分类"]
        let rawDirection = (row["收/支"] ?? row["收支类型"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let direction: CategoryKind = (rawDirection == "收入" || rawDirection == "不计收支" && isRefundRow(row)) ? .income : .expense
        let isDup = checkDuplicate(occurredAt: occurredAt, amount: amount, channel: ImportPlatform.alipay.rawValue, existingRecords: existingRecords)

        return ImportedBill(
            occurredAt: occurredAt, amount: amount, direction: direction,
            categoryId: "", billGroupId: DefaultSeeder.defaultBillGroupId,
            note: note, merchantChannel: ImportPlatform.alipay.rawValue,
            originalCategory: originalCat, isDuplicate: isDup
        )
    }

    private static func isRefundRow(_ row: [String: String]) -> Bool {
        let category = row["交易分类"] ?? row["分类"] ?? ""
        let status = row["交易状态"] ?? row["当前状态"] ?? ""
        let detail = [row["商品说明"] ?? "", row["备注"] ?? ""].joined(separator: " ")
        return category.contains("退款") || status.contains("退款")
            || detail.contains("退款") || detail.contains("退-")
    }

    private static func shouldSkipAlipayRow(_ row: [String: String]) -> Bool {
        let status = row["交易状态"] ?? row["当前状态"] ?? ""
        if status.contains("关闭") || status.contains("失败") { return true }
        let rawDirection = (row["收/支"] ?? row["收支类型"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if rawDirection == "不计收支" && !isRefundRow(row) { return true }
        if let amountStr = row["金额"], let amount = parseAlipayAmount(amountStr), amount <= 0 {
            return true
        }
        return false
    }

    private static func parseWechatRow(_ row: [String: String], line: Int, existingRecords: [Record]) throws -> ImportedBill {
        guard let timeStr = row["交易时间"], let occurredAt = parseTime(timeStr) else {
            throw ParseError(line: line, message: "缺少或无法解析交易时间")
        }
        guard let amountStr = row["金额(元)"], let amount = Decimal(string: amountStr) else {
            throw ParseError(line: line, message: "缺少或无法解析金额")
        }
        let merchant = row["交易对方"] ?? ""
        let product = row["商品"] ?? ""
        let rawNote = row["备注"] ?? ""
        var parts: [String] = []
        if !merchant.isEmpty { parts.append(merchant) }
        if !product.isEmpty && product != "/" { parts.append(product) }
        if !rawNote.isEmpty && rawNote != "/" { parts.append(rawNote) }
        let note = parts.joined(separator: " - ")

        let direction: CategoryKind = row["收/支"] == "收入" ? .income : .expense
        let isDup = checkDuplicate(occurredAt: occurredAt, amount: amount, channel: ImportPlatform.wechat.rawValue, existingRecords: existingRecords)

        return ImportedBill(
            occurredAt: occurredAt, amount: amount, direction: direction,
            categoryId: "", billGroupId: DefaultSeeder.defaultBillGroupId,
            note: note, merchantChannel: ImportPlatform.wechat.rawValue,
            originalCategory: row["交易类型"], isDuplicate: isDup
        )
    }

    // MARK: - Helpers

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static func parseTime(_ s: String) -> Date? {
        let trimmed = s.trimmingCharacters(in: .whitespaces)
        if let date = dateFormatter.date(from: trimmed) { return date }
        // XLSX stores dates as Excel serial numbers (days since 1899-12-30)
        if let serial = Double(trimmed) { return parseExcelDate(serial) }
        return nil
    }

    /// Convert Excel serial date number to Date.
    /// Excel epoch: 1899-12-30 (accounts for the 1900 leap year bug).
    private static func parseExcelDate(_ serial: Double) -> Date {
        let seconds = serial * 86400
        return excelEpoch.addingTimeInterval(seconds)
    }

    private static let excelEpoch: Date = {
        var comps = DateComponents()
        comps.year = 1899; comps.month = 12; comps.day = 30
        comps.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return Calendar(identifier: .gregorian).date(from: comps)!
    }()

    private static func parseAlipayAmount(_ s: String) -> Decimal? {
        var n = s.replacingOccurrences(of: "，", with: "")
                 .replacingOccurrences(of: "￥", with: "")
                 .replacingOccurrences(of: "¥", with: "")
                 .replacingOccurrences(of: " ", with: "")
                 .trimmingCharacters(in: .whitespaces)
        if n.hasPrefix("+") { n.removeFirst() }
        return Decimal(string: n)
    }

    private static func checkDuplicate(occurredAt: Date, amount: Decimal, channel: String, existingRecords: [Record]) -> Bool {
        let cal = Calendar.current
        return existingRecords.contains { record in
            record.merchantChannel == channel &&
            record.amount == amount &&
            cal.isDate(record.occurredAt, inSameDayAs: occurredAt)
        }
    }

    // MARK: - RFC 4180 CSV Line Splitter

    /// Splits a CSV line respecting quoted fields and escaped quotes (`""` → `"`).
    static func splitCSVLine(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        let chars = Array(line)
        var i = 0

        while i < chars.count {
            let ch = chars[i]
            if ch == "\"" {
                if inQuotes && i + 1 < chars.count && chars[i + 1] == "\"" {
                    // Escaped quote: "" → literal "
                    current.append("\"")
                    i += 2
                    continue
                }
                inQuotes.toggle()
                i += 1
                continue
            }
            if ch == "," && !inQuotes {
                result.append(current)
                current = ""
                i += 1
                continue
            }
            current.append(ch)
            i += 1
        }
        result.append(current)
        return result
    }
}
