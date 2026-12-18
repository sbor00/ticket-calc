import Foundation
import SwiftUI
import Combine
import UIKit

/// Persisted calculator state — mirrors `DEFAULT_STATE` / localStorage key `neff_ticket_calc_v2`.
struct PersistedState: Codable, Equatable {
    var mode: CalculatorMode
    var ticketPrice: Double
    var hourlyRate: Double
    var regHours: Double
    var otHours: Double
    var splitMethod: SplitMethod
    var crew: [CrewMember]
    var nextCrewId: Int

    static let storageKey = "neff_ticket_calc_v2"

    static let `default` = PersistedState(
        mode: .single,
        ticketPrice: 3500,
        hourlyRate: 35,
        regHours: 60,
        otHours: 0,
        splitMethod: .hoursWeight,
        crew: [
            CrewMember(id: 1, name: "Lead Installer", rate: 45, regHours: 40, otHours: 0, weight: 1.0),
            CrewMember(id: 2, name: "Helper / #2", rate: 25, regHours: 40, otHours: 0, weight: 1.0)
        ],
        nextCrewId: 3
    )
}

@MainActor
final class CalculatorStore: ObservableObject {
    @Published var mode: CalculatorMode
    @Published var ticketPrice: Double
    @Published var hourlyRate: Double
    @Published var regHours: Double
    @Published var otHours: Double
    @Published var splitMethod: SplitMethod
    @Published var crew: [CrewMember]
    @Published var nextCrewId: Int
    @Published var toastMessage: String?
    @Published var showToast = false

    private let defaults: UserDefaults
    private var toastTask: Task<Void, Never>?
    private var suppressSave = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loaded = Self.load(from: defaults)
        mode = loaded.mode
        ticketPrice = loaded.ticketPrice
        hourlyRate = loaded.hourlyRate
        regHours = loaded.regHours
        otHours = loaded.otHours
        splitMethod = loaded.splitMethod
        crew = loaded.crew
        nextCrewId = loaded.nextCrewId
    }

    var singleResult: SingleResult {
        TicketMath.calcSingle(
            ticketPrice: ticketPrice,
            hourlyRate: hourlyRate,
            regHours: regHours,
            otHours: otHours
        )
    }

    var crewResult: CrewResult {
        TicketMath.calcCrew(
            ticketPrice: ticketPrice,
            crew: crew,
            splitMethod: splitMethod
        )
    }

    var ticketPresets: [Double] { [1500, 3500, 6000, 10000] }
    var ratePresets: [Double] { [25, 35, 45, 55] }

    func isTicketPresetActive(_ value: Double) -> Bool {
        abs(value - ticketPrice) < 0.01
    }

    func isRatePresetActive(_ value: Double) -> Bool {
        abs(value - hourlyRate) < 0.01
    }

    func applyTicketPreset(_ value: Double) {
        ticketPrice = value
        persist()
    }

    func applyRatePreset(_ value: Double) {
        hourlyRate = value
        persist()
    }

    func applyScenarioHours(_ hours: Double) {
        regHours = hours
        persist()
    }

    func setMode(_ newMode: CalculatorMode) {
        mode = newMode
        persist()
    }

    func resetKeepingMode() {
        let currentMode = mode
        let d = PersistedState.default
        suppressSave = true
        mode = currentMode
        ticketPrice = d.ticketPrice
        hourlyRate = d.hourlyRate
        regHours = d.regHours
        otHours = d.otHours
        splitMethod = d.splitMethod
        crew = d.crew
        nextCrewId = d.nextCrewId
        suppressSave = false
        persist()
        presentToast("Reset to defaults")
    }

    func addInstaller() {
        let member = CrewMember(
            id: nextCrewId,
            name: "Installer #\(crew.count + 1)",
            rate: 30,
            regHours: 40,
            otHours: 0,
            weight: 1.0
        )
        nextCrewId += 1
        crew.append(member)
        persist()
    }

    func removeInstaller(id: Int) {
        guard crew.count > 1 else { return }
        crew.removeAll { $0.id == id }
        persist()
    }

    func updateCrewMember(_ member: CrewMember) {
        guard let idx = crew.firstIndex(where: { $0.id == member.id }) else { return }
        crew[idx] = member
        persist()
    }

    func persist() {
        guard !suppressSave else { return }
        let state = PersistedState(
            mode: mode,
            ticketPrice: ticketPrice,
            hourlyRate: hourlyRate,
            regHours: regHours,
            otHours: otHours,
            splitMethod: splitMethod,
            crew: crew,
            nextCrewId: nextCrewId
        )
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: PersistedState.storageKey)
        }
    }

    func presentToast(_ message: String) {
        toastMessage = message
        withAnimation(.easeInOut(duration: 0.18)) {
            showToast = true
        }
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showToast = false
                }
            }
        }
    }

    func buildSummaryText() -> String {
        if mode == .single {
            let m = singleResult
            let otPart = m.otH > 0 ? " + \(Formatters.number(m.otH, decimals: 1))h OT" : ""
            return [
                "Ticket Calculator",
                "Ticket: \(Formatters.currency(m.ticket))",
                "Rate: \(Formatters.currency(m.rate))/hr | Hours: \(Formatters.number(m.regH, decimals: 1))h\(otPart)",
                "Base Pay: \(Formatters.currency(m.baseWages))",
                "Bonus: \(Formatters.currency(m.bonus))",
                "Total Payout: \(Formatters.currency(m.totalPayout))",
                "Effective Rate: \(Formatters.currency(m.effectiveRate))/hr (+\(Formatters.number(m.liftPct, decimals: 1))%)",
                "Break-Even: \(Formatters.number(m.breakEvenHours, decimals: 1))h"
            ].joined(separator: "\n")
        } else {
            let c = crewResult
            var lines = [
                "Crew Ticket Summary",
                "Ticket: \(Formatters.currency(c.ticket)) | Total Hours: \(Formatters.number(c.totalHours, decimals: 1))h",
                "Base: \(Formatters.currency(c.totalBaseWages)) | Bonus Pool: \(Formatters.currency(c.bonusPool))",
                "Blended Effective: \(Formatters.currency(c.blendedEffectiveRate))/hr"
            ]
            for r in c.rows {
                lines.append("\(r.name): \(Formatters.number(r.totalH, decimals: 1))h | \(Formatters.currency(r.totalPay)) (\(Formatters.currency(r.effRate))/hr)")
            }
            return lines.joined(separator: "\n")
        }
    }

    func copySummary() {
        UIPasteboard.general.string = buildSummaryText()
        presentToast("Summary copied")
    }

    private static func load(from defaults: UserDefaults) -> PersistedState {
        guard let data = defaults.data(forKey: PersistedState.storageKey),
              let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return .default
        }
        return decoded
    }
}
