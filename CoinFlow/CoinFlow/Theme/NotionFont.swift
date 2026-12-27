//  NotionFont.swift
//  CoinFlow · 字体桥接
//
//  默认：PingFang SC（中文优先，显式字重）。
//  Lieflat Mono 主题激活时：系统无衬线 + 更重字重 + 数字等宽。
//

import SwiftUI
import UIKit

enum NotionFont {

    // MARK: - 主题感知字体桥接

    /// Lieflat Mono 主题激活时：Inter 语感的系统无衬线（默认字形），字重更重、数字等宽。
    private static var useLieflat: Bool { LGAThemeStore.shared.kind == .lieflat }

    static func title()    -> Font {
        if useLieflat { return .system(size: 34, weight: .heavy) }
        return .custom("PingFangSC-Semibold", size: 36)
    }
    static func h1()       -> Font {
        if useLieflat { return .system(size: 24, weight: .bold) }
        return .custom("PingFangSC-Semibold", size: 24)
    }
    static func h2()       -> Font {
        if useLieflat { return .system(size: 20, weight: .bold) }
        return .custom("PingFangSC-Medium",   size: 20)
    }
    static func h3()       -> Font {
        if useLieflat { return .system(size: 17, weight: .semibold) }
        return .custom("PingFangSC-Medium",   size: 17)
    }
    static func body()     -> Font {
        if useLieflat { return .system(size: 15, weight: .medium) }
        return .custom("PingFangSC-Regular",  size: 15)
    }
    static func bodyBold() -> Font {
        if useLieflat { return .system(size: 15, weight: .semibold) }
        return .custom("PingFangSC-Medium",   size: 15)
    }
    static func small()    -> Font {
        if useLieflat { return .system(size: 13, weight: .medium) }
        return .custom("PingFangSC-Regular",  size: 13)
    }
    static func micro()    -> Font {
        if useLieflat { return .system(size: 11, weight: .medium) }
        return .custom("PingFangSC-Regular",  size: 11)
    }

    /// 金额专用：永远等宽数字便于纵向对齐。
    static func amount(size: CGFloat = 15) -> Font {
        let weight: Font.Weight = useLieflat ? .semibold : .medium
        return .system(size: size, weight: weight, design: useLieflat ? .default : .rounded).monospacedDigit()
    }
    static func amountBold(size: CGFloat = 15) -> Font {
        let weight: Font.Weight = useLieflat ? .bold : .semibold
        return .system(size: size, weight: weight, design: useLieflat ? .default : .rounded).monospacedDigit()
    }

    /// UIKit 等价（金额加粗 · monospaced 数字 · rounded design）。
    static func amountBoldUIKit(size: CGFloat = 15) -> UIFont {
        let weight: UIFont.Weight = .semibold
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        let descriptor = base.fontDescriptor
            .withDesign(useLieflat ? .default : .rounded)?
            .addingAttributes([
                .featureSettings: [
                    [
                        UIFontDescriptor.FeatureKey.type: kNumberSpacingType,
                        UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector,
                    ]
                ]
            ])
        if let d = descriptor {
            return UIFont(descriptor: d, size: size)
        }
        return base
    }

    /// UIKit 等价 body 字体。
    static func bodyUIKit(size: CGFloat = 15) -> UIFont {
        if useLieflat {
            return UIFont.systemFont(ofSize: size, weight: .medium)
        }
        return UIFont(name: "PingFangSC-Regular", size: size)
            ?? UIFont.systemFont(ofSize: size)
    }
}
