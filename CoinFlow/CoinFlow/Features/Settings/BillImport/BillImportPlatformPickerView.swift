import SwiftUI

/// Platform selection page shown before the file picker.
/// User chooses Alipay (CSV) or WeChat (XLSX) to determine allowed file type and parser path.
struct BillImportPlatformPickerView: View {

    let onSelect: (ImportPlatform) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            ThemedBackgroundLayer(kind: .settings)
            VStack(spacing: 0) {
                navBar
                ScrollView {
                    VStack(spacing: NotionTheme.space6) {
                        platformCard(
                            icon: "a.circle.fill",
                            iconColor: Color.accentBlue,
                            title: "支付宝账单",
                            subtitle: "CSV 格式",
                            detail: "自动识别 GBK / UTF-8 编码\n支持导入支付宝 App 导出的账单"
                        ) { onSelect(.alipay) }

                        platformCard(
                            icon: "w.circle.fill",
                            iconColor: Color.incomeGreen,
                            title: "微信账单",
                            subtitle: "Excel 格式",
                            detail: "自动解析微信支付导出的 XLSX 文件\n交易明细与金额"
                        ) { onSelect(.wechat) }

                        guideBanner
                    }
                    .padding(.horizontal, NotionTheme.space5)
                    .padding(.vertical, NotionTheme.space5)
                }
            }
        }
        .navigationBarHidden(true)
        .hideTabBar()
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        ZStack {
            Text("选择账单平台")
                .font(.custom("PingFangSC-Semibold", size: 17))
                .foregroundStyle(Color.inkPrimary)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inkPrimary)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressableSoft)
                .accessibilityLabel("返回")
                Spacer()
            }
            .padding(.horizontal, NotionTheme.space4)
        }
        .frame(height: NotionTheme.topbarHeight)
        .background(Color.appCanvas)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.divider).frame(height: NotionTheme.borderWidth)
        }
    }

    // MARK: - Platform Card

    private func platformCard(icon: String, iconColor: Color, title: String,
                               subtitle: String, detail: String,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: NotionTheme.space5) {
                // Icon badge — consistent with RecordRow.iconBadge pattern
                ZStack {
                    RoundedRectangle(cornerRadius: NotionTheme.radiusLG, style: .continuous)
                        .fill(iconColor.opacity(0.12))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.system(size: 24))
                        .foregroundStyle(iconColor)
                }

                // Title + subtitle + detail
                VStack(alignment: .leading, spacing: NotionTheme.space3) {
                    HStack(spacing: NotionTheme.space3) {
                        Text(title)
                            .font(.custom("PingFangSC-Semibold", size: 16))
                            .foregroundStyle(Color.inkPrimary)
                        Text(subtitle)
                            .font(NotionFont.small())
                            .foregroundStyle(Color.accentBlue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(Color.accentBlue.opacity(0.12))
                            )
                    }

                    Text(detail)
                        .font(NotionFont.small())
                        .foregroundStyle(Color.inkTertiary)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: NotionTheme.space4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.inkTertiary)
            }
            .padding(NotionTheme.space6)
            .cardSurface(
                cornerRadius: NotionTheme.radiusCard,
                notionFill: Color.surfaceOverlay,
                notionStroke: Color.border
            )
        }
        .buttonStyle(.pressableSoft)
    }

    // MARK: - Guide Banner

    private var guideBanner: some View {
        HStack(alignment: .top, spacing: NotionTheme.space4) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color.accentBlue)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("如何获取账单文件")
                    .font(.custom("PingFangSC-Semibold", size: 13))
                    .foregroundStyle(Color.inkPrimary)
                Text("支付宝：我的 → 账单 → 右上角 ⋯ → 开具交易流水证明 → 下载 CSV\n微信：我 → 服务 → 钱包 → 账单 → 右上角 ⋯ → 下载账单 → 用于个人对账")
                    .font(NotionFont.small())
                    .foregroundStyle(Color.inkSecondary)
                    .lineSpacing(2)
            }
            Spacer(minLength: 0)
        }
        .padding(NotionTheme.space5)
        .background(
            RoundedRectangle(cornerRadius: NotionTheme.radiusLG)
                .fill(Color.accentBlueBG)
        )
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        BillImportPlatformPickerView { _ in }
    }
    .preferredColorScheme(.dark)
}
#endif
