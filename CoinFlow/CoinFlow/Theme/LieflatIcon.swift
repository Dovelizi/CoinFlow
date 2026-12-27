// LieflatIcon.swift
//
// CoinFlow · Lieflat Mono 自绘图标库（Direction A · Ink Solid）
// 来源：design/lieflat/icons.mjs（24×24 网格、实心墨块 + 圆头线、无渐变无阴影）。
// 用 SwiftUI Canvas 直接绘制矢量路径，不依赖 SF Symbols / 位图资源。

import SwiftUI

// MARK: - 图标名

enum LieflatIconName: String, CaseIterable {
    // 导航
    case home, records, ai, aa, stats, me
    // 分类
    case food, transport, shopping, housing, fun, medical, edu, salary, transfer, other
    // 操作
    case add, send, search, camera, mic, filter, export
    // 品牌
    case brand
    // 设置与通用界面
    case palette, gear, shield, sync, info, chevron, check, warning, clock, grid, doc, wallet, tap, folder, download, pulse

    static func tab(_ tab: AppTab) -> LieflatIconName {
        switch tab {
        case .home:    return .home
        case .records: return .records
        case .ai:      return .ai
        case .aaSplit: return .aa
        case .stats:   return .stats
        case .me:      return .me
        }
    }

    /// 将业务里的 SF Symbol / 分类图标名映射到 Lieflat 图标。
    /// 分类预设优先精确命中，其余用关键词归族，兜底 other。
    static func category(systemName: String) -> LieflatIconName {
        let s = systemName.lowercased()
        let exact: [String: LieflatIconName] = [
            "fork.knife": .food,
            "car.fill": .transport,
            "bag.fill": .shopping,
            "house.fill": .housing,
            "gamecontroller.fill": .fun,
            "cross.case.fill": .medical,
            "graduationcap.fill": .edu,
            "ellipsis.circle": .other,
            "dollarsign.circle.fill": .salary,
            "gift.fill": .shopping,
            "arrow.left.arrow.right": .transfer,
            "arrow.uturn.backward": .transfer,
            "chart.line.uptrend.xyaxis": .stats,
            "creditcard.fill": .shopping,
            "house": .housing,
            "fork.knife.circle": .food
        ]
        if let hit = exact[s] { return hit }
        if s.contains("food") || s.contains("fork") || s.contains("cup") || s.contains("mug") || s.contains("cake") || s.contains("wine") || s.contains("carrot") || s.contains("fish") || s.contains("takeout") {
            return .food
        }
        if s.contains("car") || s.contains("bus") || s.contains("tram") || s.contains("train") || s.contains("bicycle") || s.contains("fuel") || s.contains("airplane") || s.contains("taxi") || s.contains("steeringwheel") || s.contains("scooter") {
            return .transport
        }
        if s.contains("bag") || s.contains("cart") || s.contains("basket") || s.contains("tshirt") || s.contains("shippingbox") || s.contains("gift") || s.contains("tag") {
            return .shopping
        }
        if s.contains("house") || s.contains("building") || s.contains("bed") || s.contains("sofa") || s.contains("lamp") || s.contains("key") {
            return .housing
        }
        if s.contains("game") || s.contains("film") || s.contains("music") || s.contains("sport") || s.contains("popcorn") || s.contains("ticket") || s.contains("party") || s.contains("play") {
            return .fun
        }
        if s.contains("cross") || s.contains("medical") || s.contains("pill") || s.contains("heart") || s.contains("bandage") || s.contains("stethoscope") || s.contains("hospital") {
            return .medical
        }
        if s.contains("book") || s.contains("graduation") || s.contains("pencil") || s.contains("school") || s.contains("student") {
            return .edu
        }
        if s.contains("dollar") || s.contains("yen") || s.contains("money") || s.contains("banknote") || s.contains("wallet") {
            return .salary
        }
        if s.contains("arrow") || s.contains("transfer") || s.contains("swap") {
            return .transfer
        }
        if s.contains("chart") || s.contains("graph") {
            return .stats
        }
        if s.contains("camera") {
            return .camera
        }
        if s.contains("mic") {
            return .mic
        }
        if s.contains("person") {
            return .me
        }
        return .other
    }
}

// MARK: - 矢量形状模型

enum LieflatInkRole {
    case ink, hair, slot
}

struct LieflatShape {
    let path: Path
    var fill: LieflatInkRole? = nil
    var stroke: LieflatInkRole? = nil
    var lineWidth: CGFloat = 2
    var lineCap: CGLineCap = .round
    var lineJoin: CGLineJoin = .round
}

// MARK: - 图标绘制

struct LieflatIcon: View {
    let name: LieflatIconName
    var size: CGFloat = 24
    /// 主墨色；nil 时跟随当前色彩体系
    var color: Color? = nil
    /// 次级发丝细节色；nil 时跟随当前色彩体系
    var hairColor: Color? = nil
    /// 负形镂空色；默认取当前纸灰底
    var slotColor: Color? = nil

    var body: some View {
        let palette = LieflatPalette.current
        let ink = color ?? palette.glyph
        let hair = hairColor ?? palette.glyphHair
        let slot = slotColor ?? palette.bg

        Canvas { context, canvasSize in
            let scale = min(canvasSize.width, canvasSize.height) / 24
            context.scaleBy(x: scale, y: scale)
            for shape in LieflatIconData.shapes(for: name) {
                if let fill = shape.fill {
                    context.fill(shape.path, with: .color(resolve(fill, ink: ink, hair: hair, slot: slot)))
                }
                if let stroke = shape.stroke {
                    context.stroke(
                        shape.path,
                        with: .color(resolve(stroke, ink: ink, hair: hair, slot: slot)),
                        style: StrokeStyle(lineWidth: shape.lineWidth,
                                           lineCap: shape.lineCap,
                                           lineJoin: shape.lineJoin)
                    )
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func resolve(_ role: LieflatInkRole, ink: Color, hair: Color, slot: Color) -> Color {
        switch role {
        case .ink:  return ink
        case .hair: return hair
        case .slot: return slot
        }
    }
}

/// 带默认色彩体系的便捷构造（用于品牌标 / 导航 / 分类入口）
struct LieflatBrandMark: View {
    var size: CGFloat = 28
    var color: Color? = nil
    var body: some View {
        LieflatIcon(name: .brand, size: size, color: color)
    }
}

// MARK: - 图标数据（Direction A）

enum LieflatIconData {

    private static let cache: [LieflatIconName: [LieflatShape]] = buildAll()

    static func shapes(for name: LieflatIconName) -> [LieflatShape] {
        cache[name] ?? []
    }

    private static func buildAll() -> [LieflatIconName: [LieflatShape]] {
        var map: [LieflatIconName: [LieflatShape]] = [:]
        map[.home] = [
            strokePath("M3.9 10.7 12 3.7l8.1 7", width: 2),
            fillRect(5.9, 15.2, 2.8, 5, rx: 1.4),
            fillRect(10.6, 12.2, 2.8, 8, rx: 1.4),
            fillRect(15.3, 16.6, 2.8, 3.6, rx: 1.4)
        ]
        map[.records] = [
            strokeRect(4, 3.4, 16, 17.2, rx: 2.6, width: 1.7),
            strokePath("M7.3 8.2h4.2M7.3 12h3.4M7.3 15.8h4.8", width: 1.9),
            fillCircle(16.3, 8.2, 1.15),
            fillCircle(16.3, 12, 1.15),
            fillCircle(16.3, 15.8, 1.15)
        ]
        map[.aa] = [
            fillCircle(8, 7.6, 2.5),
            fillPath("M4.1 19.8c0-4.1 1.6-6.2 3.9-6.2s3.9 2.1 3.9 6.2Z"),
            strokeCircle(16.6, 8.8, 1.95, width: 1.6),
            strokePath("M13.7 19.8c0-3.1 1.2-4.8 2.9-4.8s2.9 1.7 2.9 4.8", width: 1.6)
        ]
        map[.stats] = [
            fillRect(3.8, 13.2, 3.1, 7, rx: 1.55),
            fillRect(8.5, 9.2, 3.1, 11, rx: 1.55),
            fillRect(13.2, 4.6, 3.1, 15.6, rx: 1.55),
            fillRect(17.9, 11, 3.1, 9.2, rx: 1.55)
        ]
        map[.me] = [
            fillCircle(12, 7.6, 3.1),
            fillPath("M4.7 20c0-4.3 2.5-6.5 7.3-6.5s7.3 2.2 7.3 6.5Z")
        ]
        map[.food] = [
            fillPath("M4 12h16c0 4.5-3.6 7.8-8 7.8S4 16.5 4 12Z"),
            strokePath("M8.5 4.3v3.2M12 3.4v4.2M15.5 4.3v3.2", width: 1.5, role: .hair),
            strokePath("M7.6 21.1h8.8", width: 1.2, role: .hair)
        ]
        map[.transport] = [
            fillRect(7.6, 4.6, 8.8, 6.2, rx: 2.2),
            fillRect(3.4, 9.4, 17.2, 7, rx: 2.8),
            fillCircle(7.8, 17.4, 2.4),
            fillCircle(16.2, 17.4, 2.4)
        ]
        map[.shopping] = [
            strokePath("M8.5 8.4V6.8c0-2 1.4-3.6 3.5-3.6s3.5 1.6 3.5 3.6v1.6", width: 1.7),
            fillRect(4.5, 8.4, 15, 12.4, rx: 2.6),
            fillCircle(12, 14.6, 1.6, role: .slot)
        ]
        map[.housing] = [
            fillPath("M12 3.5 21 10.9v9.3H3v-9.3Z"),
            fillRect(10.2, 13.6, 3.6, 6.6, rx: 1, role: .slot)
        ]
        map[.fun] = [
            fillCircle(12, 12, 8.8),
            fillPath("M10.1 8.3 16.2 12l-6.1 3.7Z", role: .slot)
        ]
        map[.medical] = [
            fillCircle(12, 12, 8.8),
            strokePath("M12 7.6v8.8M7.6 12h8.8", width: 2.2, role: .slot)
        ]
        map[.edu] = [
            fillPath("M12 6.4C10.2 4.7 7.4 4.2 4.2 4.8v13.8c3.2-.6 6-.1 7.8 1.6 1.8-1.7 4.6-2.2 7.8-1.6V4.8c-3.2-.6-6-.1-7.8 1.6Z"),
            strokePath("M12 6.4v13.8", width: 1.5, role: .slot, cap: .butt, join: .miter),
            strokePath("M7.4 9.2h2.2M7.4 12.4h2.2M14.4 9.2h2.2M14.4 12.4h2.2", width: 1.4, role: .slot)
        ]
        map[.salary] = [
            fillCircle(12, 12, 8.8),
            strokePath("M9.4 7.4 12 11.4l2.6-4M12 11.4v5.8M9 12.6h6M9 15h6", width: 1.8, role: .slot)
        ]
        map[.transfer] = [
            strokePath("M4.6 8.8h14.2M15.6 5.6l3.2 3.2-3.2 3.2M19.4 15.2H5.2M8.4 12l-3.2 3.2 3.2 3.2", width: 2.1)
        ]
        map[.other] = [
            fillCircle(6.6, 12, 1.8),
            fillCircle(12, 12, 1.8),
            fillCircle(17.4, 12, 1.8)
        ]
        map[.add] = [
            strokePath("M12 4.6v14.8M4.6 12h14.8", width: 2.5)
        ]
        map[.search] = [
            strokeCircle(10.6, 10.6, 6.1, width: 1.9),
            strokePath("M15.2 15.2 19.8 19.8", width: 2.5)
        ]
        map[.camera] = [
            strokeRect(3.2, 6.3, 17.6, 13.4, rx: 3, width: 1.8),
            fillCircle(12, 13, 3.2),
            fillCircle(17.1, 9.3, 0.95)
        ]
        map[.mic] = [
            fillRect(9, 3, 6, 10.4, rx: 3),
            strokePath("M5.6 11.2c0 3.8 2.6 6.4 6.4 6.4s6.4-2.6 6.4-6.4", width: 1.8),
            strokePath("M12 17.6v3.1M8.8 20.7h6.4", width: 1.8)
        ]
        map[.filter] = [
            strokePath("M3.4 7.2h17.2M3.4 12h17.2M3.4 16.8h17.2", width: 1.4, role: .hair),
            fillCircle(15.2, 7.2, 2.1),
            fillCircle(8.4, 12, 2.1),
            fillCircle(13.4, 16.8, 2.1)
        ]
        map[.export] = [
            strokePath("M4 13v5.2c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V13", width: 1.8),
            strokePath("M12 3.6v9.8M8.5 7.1 12 3.6l3.5 3.5", width: 2.2)
        ]
        map[.brand] = [
            brandArc(),
            fillCircle(12, 12, 2.5)
        ]
        map[.palette] = [
            strokeRect(4.2, 4.2, 6.6, 6.6, rx: 1.8, width: 1.7),
            fillRect(13.2, 4.2, 6.6, 6.6, rx: 1.8),
            fillRect(4.2, 13.2, 6.6, 6.6, rx: 1.8),
            strokeRect(13.2, 13.2, 6.6, 6.6, rx: 1.8, width: 1.7)
        ]
        map[.gear] = [
            strokeCircle(12, 12, 3.3, width: 1.9),
            strokePath("M12 3.2v2.6M12 18.2v2.6M3.2 12h2.6M18.2 12h2.6M5.8 5.8l1.8 1.8M16.4 16.4l1.8 1.8M18.2 5.8l-1.8 1.8M7.6 16.4l-1.8 1.8", width: 1.9)
        ]
        map[.shield] = [
            strokePath("M12 3.4 19.2 6v5.3c0 4.3-2.8 7.6-7.2 9.2-4.4-1.6-7.2-4.9-7.2-9.2V6L12 3.4Z", width: 1.8),
            strokePath("M8.7 12.1 11 14.4l4.4-4.7", width: 1.9)
        ]
        map[.sync] = [
            strokePath("M5.2 10.4C6.4 6.8 10.8 4.9 14.8 5.6c1.2.2 2.4.9 3.4 1.9", width: 1.9),
            strokePath("M18.4 4.2v3.7h-3.7", width: 1.9),
            strokePath("M18.8 13.6c-1.2 3.6-5.6 5.5-9.6 4.8-1.2-.2-2.4-.9-3.4-1.9", width: 1.9),
            strokePath("M5.6 19.8v-3.7h3.7", width: 1.9)
        ]
        map[.info] = [
            strokeCircle(12, 12, 8.5, width: 1.8),
            fillCircle(12, 7.9, 1.15),
            strokePath("M12 11.1v5.4", width: 2)
        ]
        map[.chevron] = [
            strokePath("M9.2 5.8 15.4 12l-6.2 6.2", width: 2)
        ]
        map[.check] = [
            strokePath("M5.2 12.6 9.7 17l9.1-10.1", width: 2.2)
        ]
        map[.warning] = [
            strokePath("M12 3.8 21.2 19.6H2.8L12 3.8Z", width: 1.8),
            strokePath("M12 9.4v4.2", width: 2),
            fillCircle(12, 16.6, 1.1)
        ]
        map[.clock] = [
            strokeCircle(12, 12, 8.4, width: 1.8),
            strokePath("M12 6.8v5.4l3.6 2.2", width: 2)
        ]
        map[.grid] = [
            strokeRect(4, 4, 6.6, 6.6, rx: 1.6, width: 1.8),
            strokeRect(13.4, 4, 6.6, 6.6, rx: 1.6, width: 1.8),
            strokeRect(4, 13.4, 6.6, 6.6, rx: 1.6, width: 1.8),
            fillRect(13.4, 13.4, 6.6, 6.6, rx: 1.6)
        ]
        map[.doc] = [
            strokeRect(5, 3.4, 14, 17.2, rx: 2.4, width: 1.7),
            strokePath("M8.4 8.2h7.2M8.4 12h5.4M8.4 15.8h6.2", width: 1.8)
        ]
        map[.wallet] = [
            strokePath("M4.2 9.2V7.4c0-1.1.9-2 2-2h11.6c1.1 0 2 .9 2 2v1.8", width: 1.8),
            strokeRect(3.4, 9.2, 17.2, 10.6, rx: 2.6, width: 1.8),
            fillCircle(16.6, 14.5, 1.3)
        ]
        map[.tap] = [
            strokeCircle(12, 12, 2.4, width: 1.8),
            strokeCircle(12, 12, 5.6, width: 1.3, role: .hair),
            strokeCircle(12, 12, 8.6, width: 1.1, role: .hair)
        ]
        map[.folder] = [
            strokePath("M3.6 7.4c0-1.1.9-2 2-2h4l2 2.2h6.8c1.1 0 2 .9 2 2v8.2c0 1.1-.9 2-2 2H5.6c-1.1 0-2-.9-2-2V7.4Z", width: 1.8)
        ]
        map[.download] = [
            strokePath("M4 13v5.2c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V13", width: 1.8),
            strokePath("M12 3.6v9.8M8.5 9.9 12 13.4l3.5-3.5", width: 2.2)
        ]
        map[.pulse] = [
            strokePath("M3.2 12.4h3.9l2.1-5.4 4.2 10.4 2.1-5h5.3", width: 2)
        ]
        map[.ai] = [
            fillPath("M10.4 3.2 12 8.2l5 1.6-5 1.6-1.6 5-1.6-5-5-1.6 5-1.6 1.6-5Z"),
            fillPath("M18.2 13.6 19 16l2.4.8-2.4.8-.8 2.4-.8-2.4-2.4-.8 2.4-.8.8-2.4Z", role: .hair)
        ]
        map[.send] = [
            strokePath("M4 11.4 20.2 4l-6.4 16.2-2.9-6.8L4 11.4Z", width: 1.8),
            strokePath("M10.9 13.4 20.2 4", width: 2)
        ]
        return map
    }

    // MARK: Shape builders

    private static func fillPath(_ d: String, role: LieflatInkRole = .ink) -> LieflatShape {
        LieflatShape(path: SVGPathData.parse(d), fill: role)
    }

    private static func strokePath(_ d: String,
                                   width: CGFloat,
                                   role: LieflatInkRole = .ink,
                                   cap: CGLineCap = .round,
                                   join: CGLineJoin = .round) -> LieflatShape {
        LieflatShape(path: SVGPathData.parse(d), stroke: role, lineWidth: width, lineCap: cap, lineJoin: join)
    }

    private static func fillRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                                 rx: CGFloat = 0, role: LieflatInkRole = .ink) -> LieflatShape {
        let rect = CGRect(x: x, y: y, width: w, height: h)
        let path = rx > 0
            ? Path(roundedRect: rect, cornerRadius: rx)
            : Path(rect)
        return LieflatShape(path: path, fill: role)
    }

    private static func strokeRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                                   rx: CGFloat = 0, width: CGFloat, role: LieflatInkRole = .ink) -> LieflatShape {
        let rect = CGRect(x: x, y: y, width: w, height: h)
        let path = rx > 0
            ? Path(roundedRect: rect, cornerRadius: rx)
            : Path(rect)
        return LieflatShape(path: path, stroke: role, lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    private static func fillCircle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, role: LieflatInkRole = .ink) -> LieflatShape {
        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
        return LieflatShape(path: Path(ellipseIn: rect), fill: role)
    }

    private static func strokeCircle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat,
                                     width: CGFloat, role: LieflatInkRole = .ink) -> LieflatShape {
        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
        return LieflatShape(path: Path(ellipseIn: rect), stroke: role, lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    /// 品牌标：右侧开口的 C 形弧 + 实心圆点（对应 icons.mjs 中的 A 弧线）
    private static func brandArc() -> LieflatShape {
        var path = Path()
        path.addArc(center: CGPoint(x: 11.45, y: 12),
                    radius: 7.4,
                    startAngle: .degrees(36.5),
                    endAngle: .degrees(323.5),
                    clockwise: false)
        return LieflatShape(path: path, stroke: .ink, lineWidth: 3.2, lineCap: .round, lineJoin: .round)
    }
}

// MARK: - 轻量 SVG path 解析器（仅路径命令，坐标 24×24）

enum SVGPathData {

    static func parse(_ d: String) -> Path {
        var path = Path()
        let chars = Array(d)
        var i = 0

        func isSeparator(_ c: Character) -> Bool {
            c == " " || c == "," || c == "\n" || c == "\t" || c == "\r"
        }
        func skipSeparators() {
            while i < chars.count && isSeparator(chars[i]) { i += 1 }
        }
        func readNumber() -> CGFloat? {
            skipSeparators()
            guard i < chars.count else { return nil }
            var s = ""
            var seenDot = false
            while i < chars.count {
                let c = chars[i]
                if c == "-" || c == "+" {
                    if s.isEmpty { s.append(c); i += 1 } else { break }
                } else if c == "." {
                    if seenDot { break }
                    seenDot = true; s.append(c); i += 1
                } else if c.isNumber {
                    s.append(c); i += 1
                } else {
                    break
                }
            }
            guard !s.isEmpty, let v = Double(s) else { return nil }
            return CGFloat(v)
        }

        var cmd: Character = "M"
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        var lastControl: CGPoint? = nil
        var lastCommand: Character = " "
        let cubicCommands: Set<Character> = ["C", "c", "S", "s"]
        let quadCommands: Set<Character> = ["Q", "q", "T", "t"]

        while true {
            skipSeparators()
            guard i < chars.count else { break }
            let ch = chars[i]
            if ch.isLetter {
                cmd = ch
                i += 1
            }
            let lower = Character(cmd.lowercased())
            let relative = cmd.isLowercase

            switch lower {
            case "m":
                guard let x = readNumber(), let y = readNumber() else { return path }
                let p = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                current = p
                subpathStart = p
                path.move(to: p)
                // 同一 M 后续坐标对按 L 处理
                cmd = relative ? "l" : "L"
                lastControl = nil

            case "l":
                guard let x = readNumber(), let y = readNumber() else { return path }
                let p = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addLine(to: p)
                current = p
                lastControl = nil

            case "h":
                guard let x = readNumber() else { return path }
                let p = CGPoint(x: relative ? current.x + x : x, y: current.y)
                path.addLine(to: p)
                current = p
                lastControl = nil

            case "v":
                guard let y = readNumber() else { return path }
                let p = CGPoint(x: current.x, y: relative ? current.y + y : y)
                path.addLine(to: p)
                current = p
                lastControl = nil

            case "c":
                guard let x1 = readNumber(), let y1 = readNumber(),
                      let x2 = readNumber(), let y2 = readNumber(),
                      let x = readNumber(), let y = readNumber() else { return path }
                let c1 = relative ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let c2 = relative ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let p = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: p, control1: c1, control2: c2)
                lastControl = c2
                current = p

            case "s":
                guard let x2 = readNumber(), let y2 = readNumber(),
                      let x = readNumber(), let y = readNumber() else { return path }
                let prevCubic = cubicCommands.contains(lastCommand)
                let c1: CGPoint
                if prevCubic, let lc = lastControl {
                    c1 = CGPoint(x: current.x * 2 - lc.x, y: current.y * 2 - lc.y)
                } else {
                    c1 = current
                }
                let c2 = relative ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let p = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: p, control1: c1, control2: c2)
                lastControl = c2
                current = p

            case "q":
                guard let x1 = readNumber(), let y1 = readNumber(),
                      let x = readNumber(), let y = readNumber() else { return path }
                let c = relative ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let p = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addQuadCurve(to: p, control: c)
                lastControl = c
                current = p

            case "t":
                guard let x = readNumber(), let y = readNumber() else { return path }
                let prevQuad = quadCommands.contains(lastCommand)
                let c: CGPoint
                if prevQuad, let lc = lastControl {
                    c = CGPoint(x: current.x * 2 - lc.x, y: current.y * 2 - lc.y)
                } else {
                    c = current
                }
                let p = relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addQuadCurve(to: p, control: c)
                lastControl = c
                current = p

            case "z":
                path.closeSubpath()
                current = subpathStart
                lastControl = nil

            default:
                // 不支持的命令（例如 A）中止，避免死循环
                return path
            }
            lastCommand = cmd
        }
        return path
    }
}

// MARK: - 图标 + 文案组合（便于统一排版）

struct LieflatIconLabel: View {
    let icon: LieflatIconName
    let title: String
    var subtitle: String? = nil
    var iconSize: CGFloat = 22

    var body: some View {
        let p = LieflatPalette.current
        VStack(spacing: 6) {
            LieflatIcon(name: icon, size: iconSize)
            Text(title)
                .font(LieflatFont.small(13))
                .foregroundStyle(p.ink)
            if let subtitle {
                Text(subtitle)
                    .font(LieflatFont.tick(9))
                    .tracking(0.5)
                    .foregroundStyle(p.inkTertiary)
            }
        }
    }
}
