import SwiftUI

struct RateChartCard: View {
    @EnvironmentObject private var store: CalculatorStore

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Effective Rate Curve")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.text)
                Spacer()
                Text("$/hr vs. hours")
                    .font(.system(size: 11, design: .monospaced))
                    .tracking(0.44)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider().background(AppTheme.border)

            RateChartView(result: store.singleResult)
                .frame(height: 170)
                .padding(.horizontal, 10)
                .padding(.vertical, 12)
        }
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusCard, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusCard, style: .continuous))
    }
}

struct RateChartView: View {
    let result: SingleResult

    var body: some View {
        GeometryReader { geo in
            ChartCanvas(size: geo.size, result: result)
        }
    }
}

private struct ChartCanvas: View {
    let size: CGSize
    let result: SingleResult

    var body: some View {
        let chart = TicketMath.chartPoints(for: result)
        let layout = ChartLayout(size: size, chart: chart, result: result)

        ZStack {
            ForEach(Array(layout.yTicks.enumerated()), id: \.offset) { _, tick in
                Path { p in
                    p.move(to: CGPoint(x: layout.padL, y: tick.y))
                    p.addLine(to: CGPoint(x: size.width - layout.padR, y: tick.y))
                }
                .stroke(Color(hex: 0x26262A), lineWidth: 1)

                Text("$\(Int(round(tick.value)))")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(AppTheme.textMuted)
                    .position(x: layout.padL - 20, y: tick.y)
            }

            ForEach(Array(layout.xTicks.enumerated()), id: \.offset) { _, tick in
                Text("\(Int(round(tick.hrs)))h")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(AppTheme.textMuted)
                    .position(x: tick.x, y: size.height - 8)
            }

            Path { p in
                p.move(to: CGPoint(x: layout.padL, y: layout.baseY))
                p.addLine(to: CGPoint(x: size.width - layout.padR, y: layout.baseY))
            }
            .stroke(AppTheme.amber.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))

            layout.areaPath.fill(
                LinearGradient(
                    colors: [AppTheme.green.opacity(0.24), AppTheme.green.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            layout.linePath.stroke(
                AppTheme.green,
                style: StrokeStyle(lineWidth: 2.3, lineCap: .round, lineJoin: .round)
            )

            Path { p in
                p.move(to: CGPoint(x: layout.activeX, y: layout.activeY))
                p.addLine(to: CGPoint(x: layout.activeX, y: layout.padT + layout.innerH))
            }
            .stroke(AppTheme.green.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))

            Circle()
                .fill(Color.white)
                .overlay(Circle().stroke(AppTheme.green, lineWidth: 2.5))
                .frame(width: 11, height: 11)
                .position(x: layout.activeX, y: layout.activeY)
        }
    }
}

private struct ChartLayout {
    let padL: CGFloat
    let padR: CGFloat
    let padT: CGFloat
    let padB: CGFloat
    let innerW: CGFloat
    let innerH: CGFloat
    let baseY: CGFloat
    let activeX: CGFloat
    let activeY: CGFloat
    let linePath: Path
    let areaPath: Path
    let yTicks: [(value: Double, y: CGFloat)]
    let xTicks: [(hrs: Double, x: CGFloat)]

    init(
        size: CGSize,
        chart: (points: [(hrs: Double, eff: Double)], minHrs: Double, maxHrs: Double, minY: Double, maxY: Double),
        result: SingleResult
    ) {
        let padL: CGFloat = 42
        let padR: CGFloat = 14
        let padT: CGFloat = 14
        let padB: CGFloat = 26
        let innerW = size.width - padL - padR
        let innerH = size.height - padT - padB
        let ySpan = max(1, chart.maxY - chart.minY)
        let xSpan = max(1, chart.maxHrs - chart.minHrs)

        let xMap: (Double) -> CGFloat = { hrs in
            padL + CGFloat((hrs - chart.minHrs) / xSpan) * innerW
        }
        let yMap: (Double) -> CGFloat = { val in
            padT + innerH - CGFloat((val - chart.minY) / ySpan) * innerH
        }

        var line = Path()
        for (i, pt) in chart.points.enumerated() {
            let point = CGPoint(x: xMap(pt.hrs), y: yMap(pt.eff))
            if i == 0 { line.move(to: point) }
            else { line.addLine(to: point) }
        }

        var area = Path()
        if let first = chart.points.first, let last = chart.points.last {
            area.move(to: CGPoint(x: xMap(first.hrs), y: yMap(first.eff)))
            for pt in chart.points.dropFirst() {
                area.addLine(to: CGPoint(x: xMap(pt.hrs), y: yMap(pt.eff)))
            }
            area.addLine(to: CGPoint(x: xMap(last.hrs), y: padT + innerH))
            area.addLine(to: CGPoint(x: xMap(first.hrs), y: padT + innerH))
            area.closeSubpath()
        }

        let clampedHrs = min(chart.maxHrs, max(chart.minHrs, result.totalHours > 0 ? result.totalHours : chart.minHrs))
        let midHrs = (chart.minHrs + chart.maxHrs) / 2

        self.padL = padL
        self.padR = padR
        self.padT = padT
        self.padB = padB
        self.innerW = innerW
        self.innerH = innerH
        self.linePath = line
        self.areaPath = area
        self.baseY = yMap(result.rate)
        self.activeX = xMap(clampedHrs)
        self.activeY = yMap(min(chart.maxY, max(chart.minY, result.effectiveRate > 0 ? result.effectiveRate : result.rate)))
        self.yTicks = [
            (chart.minY, yMap(chart.minY)),
            (chart.minY + ySpan * 0.5, yMap(chart.minY + ySpan * 0.5)),
            (chart.maxY, yMap(chart.maxY))
        ]
        self.xTicks = [
            (chart.minHrs, xMap(chart.minHrs)),
            (midHrs, xMap(midHrs)),
            (chart.maxHrs, xMap(chart.maxHrs))
        ]
    }
}
