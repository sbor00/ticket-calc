import SwiftUI

struct InputsPanelView: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Inputs")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.text)
                Spacer()
                Button("Reset") {
                    store.resetKeepingMode()
                }
                .font(.system(size: 11, design: .monospaced))
                .tracking(0.88)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.textSecondary)
                .underline(true, color: AppTheme.textSecondary)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider().background(AppTheme.border)

            VStack(alignment: .leading, spacing: 16) {
                ticketPriceField

                if store.mode == .single {
                    singleInputs
                } else {
                    crewInputs
                }
            }
            .padding(18)
        }
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusCard, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusCard, style: .continuous))
        .onChange(of: store.ticketPrice) { _, _ in store.persist() }
        .onChange(of: store.hourlyRate) { _, _ in store.persist() }
        .onChange(of: store.regHours) { _, _ in store.persist() }
        .onChange(of: store.otHours) { _, _ in store.persist() }
        .onChange(of: store.splitMethod) { _, _ in store.persist() }
    }

    private var ticketPriceField: some View {
        InputGroup(
            label: "Ticket Price",
            hint: "Fixed job pool"
        ) {
            CurrencyNumberField(value: $store.ticketPrice, prefix: "$")
            PresetRow(
                values: store.ticketPresets,
                labels: ["$1.5k", "$3.5k", "$6k", "$10k"],
                activeValue: store.ticketPrice,
                action: { store.applyTicketPreset($0) }
            )
        }
    }

    private var singleInputs: some View {
        let m = store.singleResult
        let sliderMax = TicketMath.sliderMax(breakEvenHours: m.breakEvenHours, regHours: store.regHours)

        return VStack(alignment: .leading, spacing: 16) {
            InputGroup(
                label: "Hourly Rate",
                hint: "OT \(Formatters.currency(m.rate * 1.5))/hr"
            ) {
                CurrencyNumberField(value: $store.hourlyRate, prefix: "$", suffix: "/hr")
                PresetRow(
                    values: store.ratePresets,
                    labels: ["$25", "$35", "$45", "$55"],
                    activeValue: store.hourlyRate,
                    action: { store.applyRatePreset($0) }
                )
            }

            InputGroup(
                label: "Regular Hours",
                hint: "\(Formatters.number(m.regH / 8, decimals: 1)) days (8h)"
            ) {
                CurrencyNumberField(value: $store.regHours, suffix: "hrs", step: 0.5)
                VStack(spacing: 6) {
                    Slider(
                        value: Binding(
                            get: { min(store.regHours, sliderMax) },
                            set: { store.regHours = $0 }
                        ),
                        in: 1...sliderMax,
                        step: 1
                    )
                    .tint(AppTheme.accent)

                    HStack {
                        Text("1h")
                        Spacer()
                        Text("\(Int(round(sliderMax / 2)))h")
                        Spacer()
                        Text("\(Int(sliderMax))h")
                    }
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(AppTheme.textMuted)
                    .monospacedDigit()
                }
                .padding(.top, 4)
            }

            InputGroup(
                label: "Overtime Hours (1.5×)",
                hint: "Optional"
            ) {
                CurrencyNumberField(value: $store.otHours, suffix: "hrs", step: 0.5)
            }
        }
    }

    private var crewInputs: some View {
        VStack(alignment: .leading, spacing: 16) {
            InputGroup(label: "Bonus Split Rule", hint: nil) {
                Picker("Bonus Split Rule", selection: $store.splitMethod) {
                    ForEach(SplitMethod.allCases) { method in
                        Text(method.displayName).tag(method)
                    }
                }
                .pickerStyle(.menu)
                .tint(AppTheme.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.bg)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.radiusInner)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusInner))
            }

            ForEach($store.crew) { $member in
                CrewMemberCard(
                    member: $member,
                    canRemove: store.crew.count > 1,
                    onRemove: { store.removeInstaller(id: member.id) },
                    onChange: { store.persist() }
                )
            }

            Button {
                store.addInstaller()
            } label: {
                Text("+ Add Installer")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .tracking(0.72)
                    .textCase(.uppercase)
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusInner)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [5]))
                            .foregroundStyle(AppTheme.borderStrong)
                    )
            }
            .buttonStyle(.plain)
        }
    }
}

struct InputGroup<Content: View>: View {
    let label: String
    let hint: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .tracking(0.88)
                    .textCase(.uppercase)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                if let hint {
                    Text(hint)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(AppTheme.textMuted)
                        .monospacedDigit()
                }
            }
            content
        }
    }
}

struct CurrencyNumberField: View {
    @Binding var value: Double
    var prefix: String? = nil
    var suffix: String? = nil
    var step: Double = 1

    @State private var text: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 0) {
            if let prefix {
                Text(prefix)
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(.leading, 14)
            }
            TextField("", text: $text)
                .keyboardType(.decimalPad)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.text)
                .monospacedDigit()
                .focused($focused)
                .padding(.leading, prefix == nil ? 14 : 6)
                .padding(.trailing, suffix == nil ? 14 : 6)
                .padding(.vertical, 12)
                .onChange(of: text) { _, newValue in
                    if let parsed = Double(newValue), parsed >= 0, parsed.isFinite {
                        value = parsed
                    } else if newValue.isEmpty {
                        value = 0
                    }
                }
                .onChange(of: value) { _, newValue in
                    if !focused {
                        syncText(from: newValue)
                    }
                }
                .onChange(of: focused) { _, isFocused in
                    if !isFocused {
                        syncText(from: value)
                    }
                }
            if let suffix {
                Text(suffix)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(.trailing, 14)
            }
        }
        .background(AppTheme.bg)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusInner)
                .stroke(focused ? AppTheme.green : AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusInner))
        .onAppear { syncText(from: value) }
    }

    private func syncText(from value: Double) {
        if value == floor(value) {
            text = String(Int(value))
        } else {
            text = String(value)
        }
    }
}

struct PresetRow: View {
    let values: [Double]
    let labels: [String]
    let activeValue: Double
    let action: (Double) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(values.enumerated()), id: \.offset) { idx, value in
                let active = abs(value - activeValue) < 0.01
                Button {
                    action(value)
                } label: {
                    Text(labels[idx])
                        .font(.system(size: 12, weight: active ? .semibold : .medium, design: .monospaced))
                        .foregroundStyle(active ? AppTheme.accentInk : AppTheme.textSecondary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(active ? AppTheme.accent : AppTheme.surfaceElevated)
                        .overlay(
                            Capsule().stroke(active ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                        )
                        .clipShape(Capsule())
                        .monospacedDigit()
                        .animation(.easeInOut(duration: 0.14), value: active)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? [.isSelected] : [])
            }
        }
        .padding(.top, 2)
        .id("presets-\(activeValue)")
    }
}

struct CrewMemberCard: View {
    @Binding var member: CrewMember
    let canRemove: Bool
    let onRemove: () -> Void
    let onChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Installer name", text: $member.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.text)
                    .onChange(of: member.name) { _, _ in onChange() }
                if canRemove {
                    Button("Remove", action: onRemove)
                        .font(.system(size: 10, design: .monospaced))
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(AppTheme.textMuted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                        .buttonStyle(.plain)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                miniField("Rate $/hr", value: $member.rate, step: 1)
                miniField("Reg Hours", value: $member.regHours, step: 0.5)
                miniField("OT Hours", value: $member.otHours, step: 0.5)
                miniField("Weight", value: $member.weight, step: 0.1)
            }
        }
        .padding(12)
        .background(AppTheme.bg)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusInner)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusInner))
    }

    private func miniField(_ label: String, value: Binding<Double>, step: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, design: .monospaced))
                .tracking(0.8)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.textMuted)
            CurrencyNumberField(value: value, step: step)
                .onChange(of: value.wrappedValue) { _, _ in onChange() }
        }
    }
}
