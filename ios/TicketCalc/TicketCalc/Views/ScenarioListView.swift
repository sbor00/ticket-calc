import SwiftUI

struct ScenarioListView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        let rows = TicketMath.scenarios(for: store.singleResult)

        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("COMPLETION SCENARIOS")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .tracking(1.32)
                    .foregroundStyle(AppTheme.textMuted)
                Spacer()
                Text("TAP TO APPLY")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .tracking(1.32)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(.top, 6)
            .padding(.bottom, 10)

            VStack(spacing: 0) {
                Divider().background(AppTheme.border)
                ForEach(Array(rows.enumerated()), id: \.element.id) { idx, row in
                    Button {
                        store.applyScenarioHours(row.hours)
                    } label: {
                        scenarioRow(row, index: idx)
                    }
                    .buttonStyle(.plain)
                    Divider().background(AppTheme.border)
                }
            }
        }
    }

    private func scenarioRow(_ row: ScenarioRow, index: Int) -> some View {
        let num = String(format: "%02d", index + 1)
        return HStack(alignment: .center, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                Text(num)
                    .font(.system(size: 11, weight: row.isCurrent ? .bold : .semibold, design: .monospaced))
                    .foregroundStyle(row.isCurrent ? AppTheme.accentInk : AppTheme.textMuted)
                    .frame(width: 26, height: 26)
                    .background(row.isCurrent ? AppTheme.accent : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(row.isCurrent ? AppTheme.accent : AppTheme.borderStrong, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                VStack(alignment: .leading, spacing: 2) {
                    Text(row.label)
                        .font(.system(size: 14, weight: row.isCurrent ? .bold : .medium))
                        .foregroundStyle(row.isCurrent ? AppTheme.text : AppTheme.textSecondary)
                    Text("\(Formatters.number(row.totalH, decimals: 1))h · Base \(Formatters.currency(row.basePay, decimals: 0))")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(AppTheme.textMuted)
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Formatters.currency(row.eff))/hr")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.text)
                    .monospacedDigit()
                Text("+\(Formatters.currency(row.bonus, decimals: 0)) bonus")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(row.bonus > 0 ? AppTheme.green : AppTheme.textMuted)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 2)
    }
}

struct CrewResultsView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        let c = store.crewResult

        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("INSTALLER PAYOUTS")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .tracking(1.32)
                    .foregroundStyle(AppTheme.textMuted)
                Spacer()
                Text("\(Formatters.number(c.totalHours, decimals: 1)) HRS")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .tracking(1.32)
                    .foregroundStyle(AppTheme.textMuted)
                    .monospacedDigit()
            }
            .padding(.top, 6)
            .padding(.bottom, 10)

            VStack(spacing: 0) {
                Divider().background(AppTheme.border)
                ForEach(Array(c.rows.enumerated()), id: \.element.id) { idx, row in
                    crewRow(row, index: idx)
                    Divider().background(AppTheme.border)
                }
            }
        }
    }

    private func crewRow(_ row: CrewMemberResult, index: Int) -> some View {
        let num = String(format: "%02d", index + 1)
        return HStack(alignment: .center, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                Text(num)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(AppTheme.accentInk)
                    .frame(width: 26, height: 26)
                    .background(AppTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                VStack(alignment: .leading, spacing: 2) {
                    Text(row.name.isEmpty ? "Installer" : row.name)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(AppTheme.text)
                    Text("\(Formatters.number(row.totalH, decimals: 1))h · Base \(Formatters.currency(row.basePay, decimals: 0)) + \(Formatters.currency(row.bonusShare, decimals: 0))")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(AppTheme.textMuted)
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Formatters.currency(row.effRate))/hr")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.text)
                    .monospacedDigit()
                Text("\(Formatters.currency(row.totalPay, decimals: 0)) total")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(AppTheme.textMuted)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 2)
    }
}

struct EditorialBlockView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("AT THIS PACE")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .tracking(1.32)
                .foregroundStyle(AppTheme.textMuted)

            Text(quote)
                .font(.system(size: 24, weight: .bold))
                .tracking(-0.6)
                .foregroundStyle(AppTheme.text)
                .monospacedDigit()
                .padding(.top, 8)

            HStack {
                Text("Base guaranteed · No negative balance")
                Spacer()
                Text("100% Offline")
            }
            .font(.system(size: 11, design: .monospaced))
            .foregroundStyle(AppTheme.textMuted)
            .padding(.top, 22)
        }
    }

    private var quote: String {
        if store.mode == .single {
            let m = store.singleResult
            if m.bonus > 0 {
                return "“\(Formatters.currency(m.effectiveRate))/hr effective with a \(Formatters.currency(m.bonus, decimals: 0)) bonus.”"
            }
            return "“Base rate guaranteed at \(Formatters.currency(m.effectiveRate))/hr — $0 bonus.”"
        } else {
            let c = store.crewResult
            if c.bonusPool > 0 {
                return "“\(Formatters.currency(c.bonusPool, decimals: 0)) crew bonus pool · \(Formatters.currency(c.blendedEffectiveRate))/hr blended.”"
            }
            return "“Crew base guaranteed at \(Formatters.currency(c.totalBaseWages, decimals: 0)) total.”"
        }
    }
}
