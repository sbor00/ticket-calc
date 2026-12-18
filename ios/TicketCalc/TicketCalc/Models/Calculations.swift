import Foundation

enum CalculatorMode: String, Codable, CaseIterable {
    case single
    case crew
}

enum SplitMethod: String, Codable, CaseIterable, Identifiable {
    case hoursWeight = "hours_weight"
    case wages = "wages"
    case equal = "equal"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .hoursWeight: return "Hours × Weight"
        case .wages: return "Proportional to Wages"
        case .equal: return "Equal Split"
        }
    }
}

struct CrewMember: Identifiable, Codable, Equatable {
    var id: Int
    var name: String
    var rate: Double
    var regHours: Double
    var otHours: Double
    var weight: Double
}

struct SingleResult: Equatable {
    var ticket: Double
    var rate: Double
    var regH: Double
    var otH: Double
    var totalHours: Double
    var baseWages: Double
    var rawDiff: Double
    var bonus: Double
    var totalPayout: Double
    var effectiveRate: Double
    var blendedBaseRate: Double
    var liftPerHr: Double
    var liftPct: Double
    var breakEvenHours: Double
    var burnPct: Double
}

struct CrewMemberResult: Identifiable, Equatable {
    var id: Int
    var name: String
    var rate: Double
    var regH: Double
    var otH: Double
    var weight: Double
    var totalH: Double
    var basePay: Double
    var share: Double
    var bonusShare: Double
    var totalPay: Double
    var effRate: Double
}

struct CrewResult: Equatable {
    var ticket: Double
    var rows: [CrewMemberResult]
    var totalHours: Double
    var totalBaseWages: Double
    var rawDiff: Double
    var bonusPool: Double
    var totalPayout: Double
    var blendedEffectiveRate: Double
    var blendedBaseRate: Double
    var liftPerHr: Double
    var liftPct: Double
    var breakEvenCrewHours: Double
    var burnPct: Double
}

struct ScenarioRow: Identifiable, Equatable {
    var id: String { label + "-\(hours)" }
    var label: String
    var hours: Double
    var isCurrent: Bool
    var totalH: Double
    var basePay: Double
    var bonus: Double
    var total: Double
    var eff: Double
}

enum TicketMath {
    /// Faithful port of `calcSingle()` from index.html.
    static func calcSingle(
        ticketPrice: Double,
        hourlyRate: Double,
        regHours: Double,
        otHours: Double
    ) -> SingleResult {
        let ticket = Formatters.parseSafe(ticketPrice)
        let rate = Formatters.parseSafe(hourlyRate)
        let regH = Formatters.parseSafe(regHours)
        let otH = Formatters.parseSafe(otHours)
        let totalHours = regH + otH

        let baseWages = regH * rate + otH * rate * 1.5
        let rawDiff = ticket - baseWages
        let bonus = max(0, rawDiff)
        let totalPayout = baseWages + bonus
        let effectiveRate = totalHours > 0 ? totalPayout / totalHours : 0
        let blendedBaseRate = totalHours > 0 ? baseWages / totalHours : rate
        let liftPerHr = totalHours > 0 ? effectiveRate - blendedBaseRate : 0
        let liftPct = blendedBaseRate > 0 ? (liftPerHr / blendedBaseRate) * 100 : 0
        let breakEvenHours = rate > 0 ? ticket / rate : 0
        let burnPct: Double
        if ticket > 0 {
            burnPct = (baseWages / ticket) * 100
        } else {
            burnPct = baseWages > 0 ? 100 : 0
        }

        return SingleResult(
            ticket: ticket,
            rate: rate,
            regH: regH,
            otH: otH,
            totalHours: totalHours,
            baseWages: baseWages,
            rawDiff: rawDiff,
            bonus: bonus,
            totalPayout: totalPayout,
            effectiveRate: effectiveRate,
            blendedBaseRate: blendedBaseRate,
            liftPerHr: liftPerHr,
            liftPct: liftPct,
            breakEvenHours: breakEvenHours,
            burnPct: burnPct
        )
    }

    /// Faithful port of `calcCrew()` from index.html.
    static func calcCrew(
        ticketPrice: Double,
        crew: [CrewMember],
        splitMethod: SplitMethod
    ) -> CrewResult {
        let ticket = Formatters.parseSafe(ticketPrice)
        let baseRows: [(id: Int, name: String, rate: Double, regH: Double, otH: Double, weight: Double, totalH: Double, basePay: Double)] =
            crew.map { member in
                let rate = Formatters.parseSafe(member.rate)
                let regH = Formatters.parseSafe(member.regHours)
                let otH = Formatters.parseSafe(member.otHours)
                let weight = Formatters.parseSafe(member.weight)
                let totalH = regH + otH
                let basePay = regH * rate + otH * rate * 1.5
                return (member.id, member.name, rate, regH, otH, weight, totalH, basePay)
            }

        let totalHours = baseRows.reduce(0) { $0 + $1.totalH }
        let totalBaseWages = baseRows.reduce(0) { $0 + $1.basePay }
        let rawDiff = ticket - totalBaseWages
        let bonusPool = max(0, rawDiff)
        let totalPayout = totalBaseWages + bonusPool

        let totalUnits: Double
        switch splitMethod {
        case .hoursWeight:
            totalUnits = baseRows.reduce(0) { $0 + $1.totalH * $1.weight }
        case .wages:
            totalUnits = totalBaseWages
        case .equal:
            totalUnits = Double(baseRows.count)
        }

        let detailed: [CrewMemberResult] = baseRows.map { r in
            var share: Double = 0
            if totalUnits > 0 {
                switch splitMethod {
                case .hoursWeight:
                    share = (r.totalH * r.weight) / totalUnits
                case .wages:
                    share = r.basePay / totalUnits
                case .equal:
                    share = 1 / totalUnits
                }
            }
            let bonusShare = bonusPool * share
            let totalPay = r.basePay + bonusShare
            let effRate = r.totalH > 0 ? totalPay / r.totalH : 0
            return CrewMemberResult(
                id: r.id,
                name: r.name,
                rate: r.rate,
                regH: r.regH,
                otH: r.otH,
                weight: r.weight,
                totalH: r.totalH,
                basePay: r.basePay,
                share: share,
                bonusShare: bonusShare,
                totalPay: totalPay,
                effRate: effRate
            )
        }

        let blendedEffectiveRate = totalHours > 0 ? totalPayout / totalHours : 0
        let blendedBaseRate = totalHours > 0 ? totalBaseWages / totalHours : 0
        let liftPerHr = totalHours > 0 ? blendedEffectiveRate - blendedBaseRate : 0
        let liftPct = blendedBaseRate > 0 ? (liftPerHr / blendedBaseRate) * 100 : 0
        let breakEvenCrewHours = blendedBaseRate > 0 ? ticket / blendedBaseRate : 0
        let burnPct: Double
        if ticket > 0 {
            burnPct = (totalBaseWages / ticket) * 100
        } else {
            burnPct = totalBaseWages > 0 ? 100 : 0
        }

        return CrewResult(
            ticket: ticket,
            rows: detailed,
            totalHours: totalHours,
            totalBaseWages: totalBaseWages,
            rawDiff: rawDiff,
            bonusPool: bonusPool,
            totalPayout: totalPayout,
            blendedEffectiveRate: blendedEffectiveRate,
            blendedBaseRate: blendedBaseRate,
            liftPerHr: liftPerHr,
            liftPct: liftPct,
            breakEvenCrewHours: breakEvenCrewHours,
            burnPct: burnPct
        )
    }

    /// Faithful port of scenario hour generation + payout math from `renderScenarios`.
    static func scenarios(for m: SingleResult) -> [ScenarioRow] {
        let baseH = m.regH > 0 ? m.regH : 40
        var rows: [(label: String, hours: Double, isCurrent: Bool)] = [
            ("Fast finish (-25%)", max(1, (baseH * 0.75 * 2).rounded() / 2), false),
            ("Ahead of pace (-10%)", max(1, (baseH * 0.9 * 2).rounded() / 2), false),
            ("Current hours", m.regH, true),
            ("Slower pace (+15%)", max(1, (baseH * 1.15 * 2).rounded() / 2), false)
        ]
        if m.breakEvenHours > 0 {
            rows.append(("Break-even point", (m.breakEvenHours * 10).rounded() / 10, false))
        }

        return rows.map { r in
            let totalH = r.hours + m.otH
            let basePay = r.hours * m.rate + m.otH * m.rate * 1.5
            let bonus = max(0, m.ticket - basePay)
            let total = basePay + bonus
            let eff = totalH > 0 ? total / totalH : 0
            return ScenarioRow(
                label: r.label,
                hours: r.hours,
                isCurrent: r.isCurrent,
                totalH: totalH,
                basePay: basePay,
                bonus: bonus,
                total: total,
                eff: eff
            )
        }
    }

    /// Chart X-range / sample points matching `renderSvgChart`.
    static func chartPoints(for m: SingleResult, steps: Int = 28) -> (points: [(hrs: Double, eff: Double)], minHrs: Double, maxHrs: Double, minY: Double, maxY: Double) {
        let be = m.breakEvenHours > 0 ? m.breakEvenHours : 80
        let maxHrs = max(40, (ceil(max(be * 1.35, m.totalHours * 1.25) / 5) * 5))
        let minHrs = max(4, floor(maxHrs * 0.18))

        var pts: [(hrs: Double, eff: Double)] = []
        for i in 0...steps {
            let hrs = minHrs + (Double(i) / Double(steps)) * (maxHrs - minHrs)
            let wages = hrs * m.rate
            let payout = max(wages, m.ticket)
            let eff = hrs > 0 ? payout / hrs : 0
            pts.append((hrs, eff))
        }

        let maxYVal = max(pts.map(\.eff).max() ?? 0, m.rate * 1.2, 10)
        let minYVal = max(0, min(m.rate * 0.65, maxYVal * 0.2))
        return (pts, minHrs, maxHrs, minYVal, maxYVal)
    }

    /// Dynamic slider max matching `updateSliderBounds`.
    static func sliderMax(breakEvenHours: Double, regHours: Double) -> Double {
        let dynamicMax = max(
            80,
            ceil((breakEvenHours * 1.5) / 10) * 10,
            ceil(regHours / 10) * 10
        )
        return min(dynamicMax, 1000)
    }
}
