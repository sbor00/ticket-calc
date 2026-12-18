import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.bg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    TopBarView()
                        .padding(.bottom, 24)

                    HeroView()
                        .padding(.bottom, 22)

                    ResultsPanelView()
                        .padding(.bottom, 20)

                    InputsPanelView()
                        .padding(.bottom, 20)

                    if store.mode == .single {
                        RateChartCard()
                            .padding(.bottom, 20)
                        ScenarioListView()
                    } else {
                        CrewResultsView()
                    }

                    EditorialBlockView()
                        .padding(.top, 28)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 36)
                .frame(maxWidth: 440)
                .frame(maxWidth: .infinity)
            }

            if store.showToast, let msg = store.toastMessage {
                ToastView(message: msg)
                    .padding(.top, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                    .zIndex(60)
            }
        }
    }
}

struct TopBarView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        HStack {
            Text(store.mode == .single ? "01/02" : "02/02")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .tracking(0.96)
                .foregroundStyle(AppTheme.textSecondary)

            Spacer()

            ModeToggleView()
        }
    }
}

struct ModeToggleView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        HStack(spacing: 0) {
            modeButton("Single", selected: store.mode == .single) {
                store.setMode(.single)
            }
            modeButton("Crew", selected: store.mode == .crew) {
                store.setMode(.crew)
            }
        }
        .padding(3)
        .background(AppTheme.surface)
        .overlay(
            Capsule().stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(Capsule())
    }

    private func modeButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .tracking(0.88)
                .textCase(.uppercase)
                .foregroundStyle(selected ? AppTheme.accentInk : AppTheme.textMuted)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? AppTheme.accent : Color.clear)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct HeroView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("INSTALL OPERATIONS · OFFLINE READY")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .tracking(1.32)
                .foregroundStyle(AppTheme.textMuted)
                .padding(.bottom, 6)

            Text("Ticket Calculator")
                .font(.system(size: 34, weight: .bold))
                .tracking(-1.02)
                .foregroundStyle(AppTheme.text)
                .padding(.bottom, 8)

            Text("Enter ticket price, hourly rate, and hours to see ")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.textSecondary)
            + Text("effective pay and bonus")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.text)
            + Text(". Base wages are always guaranteed.")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 12, weight: .semibold, design: .monospaced))
            .foregroundStyle(AppTheme.accentInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(AppTheme.accent)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.45), radius: 12, y: 8)
    }
}

#Preview {
    ContentView()
        .environmentObject(CalculatorStore())
}
