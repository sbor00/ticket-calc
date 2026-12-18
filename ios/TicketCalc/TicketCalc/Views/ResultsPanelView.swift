import SwiftUI

struct ResultsPanelView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().background(AppTheme.border)
            effectiveSection
            Divider().background(AppTheme.border)
            bonusSection
        }
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusCard, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusCard, style: .continuous))
    }

    private var breakEvenText: String {
        if store.mode == .single {
            return "BE \(Formatters.number(store.singleResult.breakEvenHours, decimals: 1))h"
        }
        return "BE \(Formatters.number(store.crewResult.breakEvenCrewHours, decimals: 1))h"
    }

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Text("$")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(AppTheme.green)
                    .frame(width: 18, height: 18)
                    .background(AppTheme.greenDim)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(AppTheme.greenBorder, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                Text("TICKET · payout")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.text)
            }
            Spacer()
            Text(breakEvenText)
                .font(.system(size: 11, design: .monospaced))
                .tracking(0.44)
                .foregroundStyle(AppTheme.textMuted)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private var effectiveSection: some View {
        let isSingle = store.mode == .single
        let m = store.singleResult
        let c = store.crewResult

        let status = statusInfo(isSingle: isSingle, m: m, c: c)
        let effective = isSingle ? m.effectiveRate : c.blendedEffectiveRate
        let lift = isSingle ? m.liftPerHr : c.liftPerHr
        let liftPct = isSingle ? m.liftPct : c.liftPct
        let blended = isSingle ? m.blendedBaseRate : c.blendedBaseRate
        let totalHours = isSingle ? m.totalHours : c.totalHours

        VStack(alignment: .leading, spacing: 0) {
            MicroTag(text: status.title, style: status.style)
                .padding(.bottom, 10)

            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(Formatters.currency(effective))
                        .font(.system(size: 38, weight: .bold))
                        .tracking(-1.33)
                        .foregroundStyle(AppTheme.text)
                        .monospacedDigit()
                    Text("/hr")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(AppTheme.textMuted)
                }
                Spacer()
                Text("\(lift >= 0 ? "+" : "")\(Formatters.currency(lift))/hr")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(lift > 0.005 ? AppTheme.green : AppTheme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(lift > 0.005 ? AppTheme.greenDim : AppTheme.surfaceElevated)
                    .overlay(
                        Capsule().stroke(lift > 0.005 ? AppTheme.greenBorder : AppTheme.borderStrong, lineWidth: 1)
                    )
                    .clipShape(Capsule())
                    .monospacedDigit()
            }

            Text(
                totalHours > 0
                    ? "+\(Formatters.number(liftPct, decimals: 1))% above \(Formatters.currency(blended))/hr \(isSingle ? "base" : "blended")"
                    : (isSingle ? "Enter hours worked to calculate rate" : "Enter crew hours to calculate rate")
            )
            .font(.system(size: 13))
            .foregroundStyle(AppTheme.textSecondary)
            .monospacedDigit()
            .padding(.top, 6)
        }
        .padding(18)
    }

    @ViewBuilder
    private var bonusSection: some View {
        let isSingle = store.mode == .single
        let m = store.singleResult
        let c = store.crewResult

        let bonus = isSingle ? m.bonus : c.bonusPool
        let bonusSub = bonusSubtitle(isSingle: isSingle, m: m, c: c)
        let total = isSingle ? m.totalPayout : c.totalPayout
        let base = isSingle ? m.baseWages : c.totalBaseWages
        let burn = isSingle ? m.burnPct : c.burnPct

        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    MicroTag(text: isSingle ? "BONUS AMOUNT" : "BONUS POOL", style: .neutral)
                    Text(Formatters.currency(bonus))
                        .font(.system(size: 24, weight: .bold))
                        .tracking(-0.6)
                        .foregroundStyle(bonus > 0.005 ? AppTheme.green : AppTheme.textMuted)
                        .monospacedDigit()
                    Text(bonusSub)
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textMuted)
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    MicroTag(text: "TOTAL PAYOUT", style: .neutral)
                    Text(Formatters.currency(total))
                        .font(.system(size: 24, weight: .bold))
                        .tracking(-0.6)
                        .foregroundStyle(AppTheme.text)
                        .monospacedDigit()
                    Text("Base \(Formatters.currency(base))")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textMuted)
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            VStack(spacing: 6) {
                HStack {
                    Text("LABOR BURN VS. TICKET")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(AppTheme.textMuted)
                    Spacer()
                    Text("\(Formatters.number(burn, decimals: 1))%")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(AppTheme.textMuted)
                        .monospacedDigit()
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.surfacePill)
                        Capsule()
                            .fill(burnColor(burn))
                            .frame(width: geo.size.width * min(1, max(0, burn / 100)))
                    }
                }
                .frame(height: 6)
            }
            .padding(.top, 12)

            HStack {
                Button {
                    store.copySummary()
                } label: {
                    Text("→ Copy summary")
                        .font(.system(size: 13, weight: .bold))
                        .tracking(-0.13)
                        .foregroundStyle(AppTheme.accentInk)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(AppTheme.accent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Text("Base guaranteed")
                    .font(.system(size: 11, design: .monospaced))
                    .tracking(0.44)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(.top, 14)
        }
        .padding(18)
    }

    private func burnColor(_ burn: Double) -> Color {
        if burn >= 100 { return AppTheme.coral }
        if burn >= 80 { return AppTheme.amber }
        return AppTheme.green
    }

    private func statusInfo(isSingle: Bool, m: SingleResult, c: CrewResult) -> (title: String, style: MicroTag.Style) {
        if isSingle {
            if m.rawDiff > 0.005 {
                return ("IN THE MONEY", .inverted)
            } else if abs(m.rawDiff) <= 0.005 && m.ticket > 0 {
                return ("BREAK-EVEN", .warn)
            } else {
                return ("BASE GUARANTEED", .warn)
            }
        } else {
            if c.rawDiff > 0.005 {
                return ("IN THE MONEY", .inverted)
            }
            return ("BASE GUARANTEED", .warn)
        }
    }

    private func bonusSubtitle(isSingle: Bool, m: SingleResult, c: CrewResult) -> String {
        if isSingle {
            if m.rawDiff > 0.005 {
                let remPct = m.ticket > 0 ? (m.bonus / m.ticket) * 100 : 0
                return "\(Formatters.number(remPct, decimals: 1))% of ticket left"
            } else if abs(m.rawDiff) <= 0.005 && m.ticket > 0 {
                return "Exact ticket burn"
            } else {
                return "Over by \(Formatters.currency(abs(m.rawDiff), decimals: 0)) · $0 cut"
            }
        } else {
            if c.rawDiff > 0.005 {
                let remPct = c.ticket > 0 ? (c.bonusPool / c.ticket) * 100 : 0
                return "\(Formatters.number(remPct, decimals: 1))% across \(c.rows.count) crew"
            }
            return "Over by \(Formatters.currency(abs(c.rawDiff), decimals: 0)) · $0 cut"
        }
    }
}

struct MicroTag: View {
    enum Style { case neutral, inverted, warn }
    let text: String
    var style: Style = .neutral

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .tracking(1.0)
            .textCase(.uppercase)
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(border, lineWidth: style == .neutral ? 0 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var foreground: Color {
        switch style {
        case .neutral: return AppTheme.textSecondary
        case .inverted: return AppTheme.green
        case .warn: return AppTheme.amber
        }
    }

    private var background: Color {
        switch style {
        case .neutral: return AppTheme.surfacePill
        case .inverted: return AppTheme.greenDim
        case .warn: return AppTheme.amberDim
        }
    }

    private var border: Color {
        switch style {
        case .neutral: return .clear
        case .inverted: return AppTheme.greenBorder
        case .warn: return AppTheme.amberBorder
        }
    }
}
