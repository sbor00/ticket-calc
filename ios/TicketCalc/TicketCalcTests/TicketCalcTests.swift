import XCTest
@testable import TicketCalc

final class TicketCalcTests: XCTestCase {

    // MARK: - Default single scenario (matches index.html defaults)

    func testDefaultSingleCalculation() {
        // Defaults: ticket 3500, rate 35, reg 60, ot 0
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 60, otHours: 0)

        XCTAssertEqual(m.baseWages, 2100, accuracy: 0.0001)
        XCTAssertEqual(m.rawDiff, 1400, accuracy: 0.0001)
        XCTAssertEqual(m.bonus, 1400, accuracy: 0.0001)
        XCTAssertEqual(m.totalPayout, 3500, accuracy: 0.0001)
        XCTAssertEqual(m.effectiveRate, 3500.0 / 60.0, accuracy: 0.0001) // 58.333...
        XCTAssertEqual(m.blendedBaseRate, 35, accuracy: 0.0001)
        XCTAssertEqual(m.liftPerHr, 3500.0 / 60.0 - 35.0, accuracy: 0.0001) // ~23.333
        XCTAssertEqual(m.liftPct, ((3500.0 / 60.0 - 35.0) / 35.0) * 100, accuracy: 0.0001) // ~66.666
        XCTAssertEqual(m.breakEvenHours, 3500.0 / 35.0, accuracy: 0.0001) // 100
        XCTAssertEqual(m.burnPct, (2100.0 / 3500.0) * 100, accuracy: 0.0001) // 60
        XCTAssertEqual(m.totalHours, 60, accuracy: 0.0001)
    }

    func testSingleWithOvertime() {
        // base = 40*35 + 10*35*1.5 = 1400 + 525 = 1925
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 40, otHours: 10)

        XCTAssertEqual(m.baseWages, 1925, accuracy: 0.0001)
        XCTAssertEqual(m.bonus, 1575, accuracy: 0.0001)
        XCTAssertEqual(m.totalHours, 50, accuracy: 0.0001)
        XCTAssertEqual(m.totalPayout, 3500, accuracy: 0.0001)
        XCTAssertEqual(m.effectiveRate, 70, accuracy: 0.0001)
        XCTAssertEqual(m.blendedBaseRate, 1925.0 / 50.0, accuracy: 0.0001)
        XCTAssertEqual(m.liftPerHr, 70 - (1925.0 / 50.0), accuracy: 0.0001)
    }

    func testBonusNeverNegative_HoldbackOverBurn() {
        // Labor exceeds ticket → bonus clamped to 0, base still paid
        let m = TicketMath.calcSingle(ticketPrice: 1000, hourlyRate: 50, regHours: 40, otHours: 0)

        XCTAssertEqual(m.baseWages, 2000, accuracy: 0.0001)
        XCTAssertEqual(m.rawDiff, -1000, accuracy: 0.0001)
        XCTAssertEqual(m.bonus, 0, accuracy: 0.0001)
        XCTAssertEqual(m.totalPayout, 2000, accuracy: 0.0001)
        XCTAssertEqual(m.effectiveRate, 50, accuracy: 0.0001)
        XCTAssertEqual(m.burnPct, 200, accuracy: 0.0001)
    }

    func testExactBreakEven() {
        let m = TicketMath.calcSingle(ticketPrice: 2100, hourlyRate: 35, regHours: 60, otHours: 0)

        XCTAssertEqual(m.rawDiff, 0, accuracy: 0.0001)
        XCTAssertEqual(m.bonus, 0, accuracy: 0.0001)
        XCTAssertEqual(m.totalPayout, 2100, accuracy: 0.0001)
        XCTAssertEqual(m.burnPct, 100, accuracy: 0.0001)
        XCTAssertEqual(m.breakEvenHours, 60, accuracy: 0.0001)
    }

    func testZeroHours() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 0, otHours: 0)

        XCTAssertEqual(m.totalHours, 0, accuracy: 0.0001)
        XCTAssertEqual(m.baseWages, 0, accuracy: 0.0001)
        XCTAssertEqual(m.bonus, 3500, accuracy: 0.0001)
        XCTAssertEqual(m.totalPayout, 3500, accuracy: 0.0001)
        XCTAssertEqual(m.effectiveRate, 0, accuracy: 0.0001)
        XCTAssertEqual(m.blendedBaseRate, 35, accuracy: 0.0001) // falls back to rate
        XCTAssertEqual(m.liftPerHr, 0, accuracy: 0.0001)
        XCTAssertEqual(m.liftPct, 0, accuracy: 0.0001)
    }

    func testZeroRate() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 0, regHours: 60, otHours: 0)

        XCTAssertEqual(m.baseWages, 0, accuracy: 0.0001)
        XCTAssertEqual(m.bonus, 3500, accuracy: 0.0001)
        XCTAssertEqual(m.breakEvenHours, 0, accuracy: 0.0001)
        XCTAssertEqual(m.effectiveRate, 3500.0 / 60.0, accuracy: 0.0001)
        XCTAssertEqual(m.blendedBaseRate, 0, accuracy: 0.0001)
        XCTAssertEqual(m.liftPct, 0, accuracy: 0.0001)
    }

    func testZeroTicketWithWages() {
        let m = TicketMath.calcSingle(ticketPrice: 0, hourlyRate: 35, regHours: 10, otHours: 0)

        XCTAssertEqual(m.bonus, 0, accuracy: 0.0001)
        XCTAssertEqual(m.burnPct, 100, accuracy: 0.0001) // ticket==0 && baseWages>0 → 100
        XCTAssertEqual(m.totalPayout, 350, accuracy: 0.0001)
    }

    func testZeroTicketZeroWages() {
        let m = TicketMath.calcSingle(ticketPrice: 0, hourlyRate: 0, regHours: 0, otHours: 0)
        XCTAssertEqual(m.burnPct, 0, accuracy: 0.0001)
    }

    func testNegativeInputsClampedViaParseSafeSemantics() {
        // Engine callers pass through Formatters.parseSafe which clamps negatives to 0
        let ticket = Formatters.parseSafe(-100.0)
        let rate = Formatters.parseSafe(-35.0)
        let hrs = Formatters.parseSafe(-10.0)
        let m = TicketMath.calcSingle(ticketPrice: ticket, hourlyRate: rate, regHours: hrs, otHours: 0)

        XCTAssertEqual(m.ticket, 0)
        XCTAssertEqual(m.rate, 0)
        XCTAssertEqual(m.regH, 0)
    }

    // MARK: - Crew calculations

    func testDefaultCrewHoursWeightSplit() {
        let crew = PersistedState.default.crew
        let c = TicketMath.calcCrew(ticketPrice: 3500, crew: crew, splitMethod: .hoursWeight)

        // Lead: 40*45=1800, Helper: 40*25=1000, total base=2800
        XCTAssertEqual(c.totalBaseWages, 2800, accuracy: 0.0001)
        XCTAssertEqual(c.totalHours, 80, accuracy: 0.0001)
        XCTAssertEqual(c.bonusPool, 700, accuracy: 0.0001)
        XCTAssertEqual(c.totalPayout, 3500, accuracy: 0.0001)

        // hours_weight with equal weight: each gets 40/80 = 0.5 of bonus
        XCTAssertEqual(c.rows[0].share, 0.5, accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].share, 0.5, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].bonusShare, 350, accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].bonusShare, 350, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].totalPay, 2150, accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].totalPay, 1350, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].effRate, 2150.0 / 40.0, accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].effRate, 1350.0 / 40.0, accuracy: 0.0001)

        XCTAssertEqual(c.blendedEffectiveRate, 3500.0 / 80.0, accuracy: 0.0001)
        XCTAssertEqual(c.blendedBaseRate, 2800.0 / 80.0, accuracy: 0.0001)
        XCTAssertEqual(c.breakEvenCrewHours, 3500.0 / (2800.0 / 80.0), accuracy: 0.0001)
        XCTAssertEqual(c.burnPct, (2800.0 / 3500.0) * 100, accuracy: 0.0001)
    }

    func testCrewWagesProportionalSplit() {
        let crew = [
            CrewMember(id: 1, name: "A", rate: 50, regHours: 40, otHours: 0, weight: 1),
            CrewMember(id: 2, name: "B", rate: 25, regHours: 40, otHours: 0, weight: 1)
        ]
        // base: 2000 + 1000 = 3000, bonus = 500 on ticket 3500
        let c = TicketMath.calcCrew(ticketPrice: 3500, crew: crew, splitMethod: .wages)

        XCTAssertEqual(c.bonusPool, 500, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].share, 2000.0 / 3000.0, accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].share, 1000.0 / 3000.0, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].bonusShare, 500 * (2000.0 / 3000.0), accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].bonusShare, 500 * (1000.0 / 3000.0), accuracy: 0.0001)
    }

    func testCrewEqualSplit() {
        let crew = [
            CrewMember(id: 1, name: "A", rate: 50, regHours: 10, otHours: 0, weight: 2),
            CrewMember(id: 2, name: "B", rate: 25, regHours: 40, otHours: 0, weight: 1),
            CrewMember(id: 3, name: "C", rate: 30, regHours: 20, otHours: 0, weight: 1)
        ]
        let c = TicketMath.calcCrew(ticketPrice: 5000, crew: crew, splitMethod: .equal)

        // equal → each share 1/3 regardless of hours/weight
        for row in c.rows {
            XCTAssertEqual(row.share, 1.0 / 3.0, accuracy: 0.0001)
        }
        let expectedBonusEach = c.bonusPool / 3.0
        for row in c.rows {
            XCTAssertEqual(row.bonusShare, expectedBonusEach, accuracy: 0.0001)
        }
    }

    func testCrewHoursWeightWithDifferentWeights() {
        let crew = [
            CrewMember(id: 1, name: "Lead", rate: 40, regHours: 40, otHours: 0, weight: 2.0),
            CrewMember(id: 2, name: "Helper", rate: 20, regHours: 40, otHours: 0, weight: 1.0)
        ]
        // units = 40*2 + 40*1 = 120; lead share = 80/120, helper = 40/120
        let c = TicketMath.calcCrew(ticketPrice: 4000, crew: crew, splitMethod: .hoursWeight)
        // base = 1600 + 800 = 2400, bonus = 1600
        XCTAssertEqual(c.bonusPool, 1600, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].share, 80.0 / 120.0, accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].share, 40.0 / 120.0, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].bonusShare, 1600 * (80.0 / 120.0), accuracy: 0.0001)
        XCTAssertEqual(c.rows[1].bonusShare, 1600 * (40.0 / 120.0), accuracy: 0.0001)
    }

    func testCrewOverBurnZeroBonus() {
        let crew = [
            CrewMember(id: 1, name: "A", rate: 50, regHours: 80, otHours: 0, weight: 1)
        ]
        let c = TicketMath.calcCrew(ticketPrice: 1000, crew: crew, splitMethod: .equal)
        XCTAssertEqual(c.bonusPool, 0, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].bonusShare, 0, accuracy: 0.0001)
        XCTAssertEqual(c.totalPayout, 4000, accuracy: 0.0001)
        XCTAssertEqual(c.burnPct, 400, accuracy: 0.0001)
    }

    func testCrewWithOT() {
        let crew = [
            CrewMember(id: 1, name: "A", rate: 40, regHours: 40, otHours: 10, weight: 1)
        ]
        // base = 40*40 + 10*40*1.5 = 1600 + 600 = 2200
        let c = TicketMath.calcCrew(ticketPrice: 3000, crew: crew, splitMethod: .equal)
        XCTAssertEqual(c.totalBaseWages, 2200, accuracy: 0.0001)
        XCTAssertEqual(c.totalHours, 50, accuracy: 0.0001)
        XCTAssertEqual(c.bonusPool, 800, accuracy: 0.0001)
        XCTAssertEqual(c.rows[0].effRate, 3000.0 / 50.0, accuracy: 0.0001)
    }

    func testEmptyCrewUnits() {
        let c = TicketMath.calcCrew(ticketPrice: 1000, crew: [], splitMethod: .equal)
        XCTAssertEqual(c.totalHours, 0)
        XCTAssertEqual(c.bonusPool, 1000, accuracy: 0.0001)
        XCTAssertEqual(c.rows.count, 0)
        XCTAssertEqual(c.blendedEffectiveRate, 0)
    }

    // MARK: - Scenarios

    func testScenarioHoursGeneration() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 60, otHours: 0)
        let scenarios = TicketMath.scenarios(for: m)

        XCTAssertEqual(scenarios.count, 5) // includes break-even
        XCTAssertEqual(scenarios[0].label, "Fast finish (-25%)")
        XCTAssertEqual(scenarios[0].hours, 45, accuracy: 0.0001) // round(60*0.75*2)/2 = 45
        XCTAssertEqual(scenarios[1].hours, 54, accuracy: 0.0001) // round(60*0.9*2)/2 = 54
        XCTAssertTrue(scenarios[2].isCurrent)
        XCTAssertEqual(scenarios[2].hours, 60, accuracy: 0.0001)
        XCTAssertEqual(scenarios[3].hours, 69, accuracy: 0.0001) // round(60*1.15*2)/2 = 69
        XCTAssertEqual(scenarios[4].label, "Break-even point")
        XCTAssertEqual(scenarios[4].hours, 100, accuracy: 0.0001)

        // Verify payout math on fast finish
        let fast = scenarios[0]
        XCTAssertEqual(fast.basePay, 45 * 35, accuracy: 0.0001)
        XCTAssertEqual(fast.bonus, 3500 - 1575, accuracy: 0.0001)
        XCTAssertEqual(fast.eff, 3500.0 / 45.0, accuracy: 0.0001)
    }

    func testScenarioWithOTCarriesThrough() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 40, otHours: 8)
        let scenarios = TicketMath.scenarios(for: m)
        let current = scenarios.first { $0.isCurrent }!
        XCTAssertEqual(current.totalH, 48, accuracy: 0.0001)
        // base = 40*35 + 8*35*1.5
        XCTAssertEqual(current.basePay, 40 * 35 + 8 * 35 * 1.5, accuracy: 0.0001)
    }

    func testScenarioZeroRegHoursUsesFallbackBase40() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 0, otHours: 0)
        let scenarios = TicketMath.scenarios(for: m)
        // baseH = 40 when regH == 0
        XCTAssertEqual(scenarios[0].hours, 30, accuracy: 0.0001) // 40*0.75
        XCTAssertEqual(scenarios[2].hours, 0, accuracy: 0.0001) // current stays 0
    }

    // MARK: - Slider bounds & chart

    func testSliderMaxMatchesWeb() {
        // BE=100 → ceil(150/10)*10 = 150, max(80,150,60)=150
        let max1 = TicketMath.sliderMax(breakEvenHours: 100, regHours: 60)
        XCTAssertEqual(max1, 150, accuracy: 0.0001)

        // High reg hours forces higher max
        let max2 = TicketMath.sliderMax(breakEvenHours: 10, regHours: 200)
        XCTAssertEqual(max2, 200, accuracy: 0.0001)

        // Cap at 1000
        let max3 = TicketMath.sliderMax(breakEvenHours: 10000, regHours: 60)
        XCTAssertEqual(max3, 1000, accuracy: 0.0001)
    }

    func testChartPointsShape() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 60, otHours: 0)
        let chart = TicketMath.chartPoints(for: m)

        XCTAssertEqual(chart.points.count, 29) // steps 0...28
        XCTAssertGreaterThan(chart.maxHrs, chart.minHrs)
        // At hours below break-even, payout = ticket, so eff = ticket/hrs decreasing
        // At hours above BE, payout = wages = hrs*rate, so eff = rate
        let last = chart.points.last!
        XCTAssertEqual(last.eff, 35, accuracy: 0.5) // approaches base rate past BE
    }

    // MARK: - Formatters

    func testCurrencyFormatting() {
        XCTAssertEqual(Formatters.currency(1400), "$1,400.00")
        XCTAssertEqual(Formatters.currency(1400, decimals: 0), "$1,400")
        XCTAssertEqual(Formatters.currency(58.333333), "$58.33")
        XCTAssertEqual(Formatters.currency(.nan), "$0.00")
        XCTAssertEqual(Formatters.currency(.infinity), "$0.00")
    }

    func testNumberFormatting() {
        XCTAssertEqual(Formatters.number(60), "60.0")
        XCTAssertEqual(Formatters.number(66.666, decimals: 1), "66.7")
        XCTAssertEqual(Formatters.number(.nan), "0.0")
    }

    func testParseSafe() {
        XCTAssertEqual(Formatters.parseSafe(12.5), 12.5)
        XCTAssertEqual(Formatters.parseSafe(-1.0), 0)
        XCTAssertEqual(Formatters.parseSafe(Double.nan), 0)
        XCTAssertEqual(Formatters.parseSafe("35"), 35)
        XCTAssertEqual(Formatters.parseSafe("abc"), 0)
        XCTAssertEqual(Formatters.parseSafe("-5"), 0)
    }

    // MARK: - Persistence

    @MainActor
    func testUserDefaultsPersistenceRoundTrip() {
        let suiteName = "ticketcalc.tests.\(UUID().uuidString)"
        let suite = UserDefaults(suiteName: suiteName)!
        defer { suite.removePersistentDomain(forName: suiteName) }

        let store = CalculatorStore(defaults: suite)
        store.ticketPrice = 6000
        store.hourlyRate = 45
        store.regHours = 80
        store.otHours = 5
        store.setMode(.crew)
        store.splitMethod = .equal
        store.persist()

        let reloaded = CalculatorStore(defaults: suite)
        XCTAssertEqual(reloaded.ticketPrice, 6000)
        XCTAssertEqual(reloaded.hourlyRate, 45)
        XCTAssertEqual(reloaded.regHours, 80)
        XCTAssertEqual(reloaded.otHours, 5)
        XCTAssertEqual(reloaded.mode, .crew)
        XCTAssertEqual(reloaded.splitMethod, .equal)
        XCTAssertEqual(reloaded.crew.count, 2)
    }

    @MainActor
    func testResetKeepsMode() {
        let suite = UserDefaults(suiteName: "ticketcalc.tests.\(UUID().uuidString)")!
        let store = CalculatorStore(defaults: suite)
        store.setMode(.crew)
        store.ticketPrice = 9999
        store.resetKeepingMode()

        XCTAssertEqual(store.mode, .crew)
        XCTAssertEqual(store.ticketPrice, 3500)
        XCTAssertEqual(store.hourlyRate, 35)
        XCTAssertEqual(store.regHours, 60)
        XCTAssertEqual(store.crew.count, 2)
    }

    @MainActor
    func testSummaryTextSingle() {
        let store = CalculatorStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let text = store.buildSummaryText()
        XCTAssertTrue(text.contains("Ticket Calculator"))
        XCTAssertTrue(text.contains("Ticket: $3,500.00"))
        XCTAssertTrue(text.contains("Base Pay: $2,100.00"))
        XCTAssertTrue(text.contains("Bonus: $1,400.00"))
        XCTAssertTrue(text.contains("Effective Rate: $58.33/hr"))
        XCTAssertTrue(text.contains("Break-Even: 100.0h"))
    }

    @MainActor
    func testAddAndRemoveCrew() {
        let store = CalculatorStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        store.setMode(.crew)
        let before = store.crew.count
        store.addInstaller()
        XCTAssertEqual(store.crew.count, before + 1)
        XCTAssertEqual(store.crew.last?.rate, 30)
        XCTAssertEqual(store.crew.last?.name, "Installer #\(before + 1)")

        let id = store.crew.last!.id
        store.removeInstaller(id: id)
        XCTAssertEqual(store.crew.count, before)

        // Cannot remove last member
        while store.crew.count > 1 {
            store.removeInstaller(id: store.crew[0].id)
        }
        store.removeInstaller(id: store.crew[0].id)
        XCTAssertEqual(store.crew.count, 1)
    }

    // MARK: - Lift / status edge thresholds used by UI

    func testLiftPositiveThreshold() {
        let m = TicketMath.calcSingle(ticketPrice: 3500, hourlyRate: 35, regHours: 60, otHours: 0)
        XCTAssertGreaterThan(m.liftPerHr, 0.005)
        XCTAssertGreaterThan(m.bonus, 0.005)
    }

    func testNearZeroDiffTreatedAsBreakEvenBand() {
        // Tiny float noise around break-even
        let m = TicketMath.calcSingle(ticketPrice: 2100, hourlyRate: 35, regHours: 60, otHours: 0)
        XCTAssertLessThanOrEqual(abs(m.rawDiff), 0.005)
    }
}
