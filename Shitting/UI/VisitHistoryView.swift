import Charts
import SwiftUI

extension CompletedVisit {
    var durationText: String {
        Duration.seconds(Int(duration)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .narrow))
    }
}

struct VisitHistoryView: View {
    @Environment(ShittingStore.self) private var store
    @State private var pendingDeletion: CompletedVisit?

    var body: some View {
        List {
            if !store.completedVisits.isEmpty {
                Section {
                    VisitTrendChart(visits: Array(store.completedVisits.prefix(14).reversed()))
                        .padding(.vertical, 6)
                }
            }
            Section("历次战绩") {
                ForEach(store.completedVisits) { visit in
                    HStack(spacing: 12) {
                        Image(systemName: "stopwatch.fill").foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(visit.endedAt, format: .dateTime.year().month().day().hour().minute().second())
                                .font(.subheadline.weight(.medium))
                            Text("收工时间").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(visit.durationText).monospacedDigit().font(.headline)
                    }
                    .swipeActions(allowsFullSwipe: false) {
                        Button("删除", role: .destructive) { pendingDeletion = visit }
                    }
                }
            }
        }
        .overlay {
            if store.completedVisits.isEmpty {
                ContentUnavailableView("还没开张", systemImage: "stopwatch",
                                       description: Text("计时结束后点「记录这次」，留下你的第一笔战绩。"))
            }
        }
        .navigationTitle("蹲坑编年史")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .confirmationDialog("删除这次计时？", isPresented: Binding(
            get: { pendingDeletion != nil },
            set: { if !$0 { pendingDeletion = nil } }
        ), titleVisibility: .visible, presenting: pendingDeletion) { visit in
            Button("删除这次计时", role: .destructive) { store.deleteVisit(id: visit.id) }
            Button("取消", role: .cancel) {}
        } message: { _ in
            Text("如厕次数将减少 1 次。厕所评价和尤利卡时刻会保留。")
        }
    }
}

/// 按结束先后排列，每次占一个点。同一分钟内完成的记录也能分别查看。
private struct VisitTrendChart: View {
    let visits: [CompletedVisit]
    @State private var selection: Double?

    private var focus: Int {
        guard let selection else { return visits.count - 1 }
        return min(max(Int(selection.rounded()), 0), visits.count - 1)
    }

    private var ticks: [Double] {
        let last = visits.count - 1
        return last < 3 ? visits.indices.map(Double.init) : [0, Double(last / 2), Double(last)]
    }

    var body: some View {
        if !visits.isEmpty {
            let visit = visits[focus]
            let unit = visits.contains { $0.duration >= 120 } ? 60.0 : 1.0
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("蹲功曲线").font(.headline)
                    Spacer()
                    Text("最近 \(visits.count) 次 · \(unit == 60 ? "分钟" : "秒")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(visit.durationText)
                        .font(.title2.bold())
                        .foregroundStyle(Color.accentColor)
                        .monospacedDigit()
                    Spacer()
                    Text(visit.endedAt, format: .dateTime.month().day().hour().minute().second())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                chart(unit: unit)
                    .frame(height: 160)
                Text(visits.count == 1 ? "再蹲一次，两个点就能连成线。" : "轻点或拖动折线，查看每次用时。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func chart(unit: Double) -> some View {
        Chart {
            ForEach(Array(visits.enumerated()), id: \.element.id) { index, visit in
                let x = PlottableValue.value("次序", Double(index))
                let y = PlottableValue.value("用时", floor(visit.duration) / unit)
                if visits.count > 1 {
                    AreaMark(x: x, y: y)
                        .foregroundStyle(LinearGradient(colors: [Color.accentColor.opacity(0.22), .clear],
                                                        startPoint: .top, endPoint: .bottom))
                        .accessibilityHidden(true)
                    LineMark(x: x, y: y)
                        .foregroundStyle(Color.accentColor)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                        .accessibilityHidden(true)
                }
                PointMark(x: x, y: y)
                    .symbolSize(index == focus ? 90 : 26)
                    .foregroundStyle(Color.accentColor)
                    .accessibilityLabel(Text(visit.endedAt, format: .dateTime.month().day().hour().minute().second()))
                    .accessibilityValue(visit.durationText)
            }
            if selection != nil {
                RuleMark(x: .value("选中", Double(focus)))
                    .foregroundStyle(Color.accentColor.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .chartXSelection(value: $selection)
        .chartXScale(domain: -0.2...(Double(visits.count - 1) + 0.2))
        .chartYScale(domain: 0...max(1, (visits.map(\.duration).max() ?? 0) / unit * 1.12))
        .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) }
        .chartXAxis {
            AxisMarks(values: ticks) { value in
                if let x = value.as(Double.self), visits.indices.contains(Int(x)) {
                    AxisValueLabel {
                        let date = visits[Int(x)].endedAt
                        if let start = visits.first, let end = visits.last,
                           Calendar.current.isDate(start.endedAt, inSameDayAs: end.endedAt) {
                            Text(date, format: .dateTime.hour().minute().second())
                        } else {
                            Text(date, format: .dateTime.month(.defaultDigits).day().hour().minute())
                        }
                    }
                }
            }
        }
    }
}
