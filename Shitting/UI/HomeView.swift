import SwiftUI

struct HomeView: View {
    enum Editor: String, Identifiable {
        case review, thought
        var id: String { rawValue }
    }

    let showOnMap: (VisitEvent) -> Void
    let openEditor: (Editor) -> Void
    @Environment(ShittingStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: -16) {
                        HomeLandscape()
                            .padding(.horizontal, -16)
                        VisitTimerCard()
                    }
                    LastVisitCard()

                    if let error = store.persistenceError {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack(spacing: 12) {
                        QuickActionButton(
                            title: "鉴定",
                            subtitle: "干净吗？有异味吗？",
                            icon: "mappin.and.ellipse",
                            tint: .blue
                        ) { openEditor(.review) }
                        .accessibilityIdentifier("homeReviewAction")

                        QuickActionButton(
                            title: "尤利卡时刻",
                            subtitle: "灵感来了，赶紧记下",
                            icon: "lightbulb.fill",
                            tint: .orange
                        ) { openEditor(.thought) }
                        .accessibilityIdentifier("homeThoughtAction")
                    }

                    HStack(spacing: 12) {
                        NavigationLink {
                            ReviewHistoryView(showOnMap: showOnMap)
                        } label: {
                            StatTile(title: "厕所评价", value: "\(store.reviews.count)",
                                     icon: "toilet.fill", tint: .blue)
                        }
                        .accessibilityIdentifier("reviewHistory")
                        .accessibilityHint("查看全部厕所评价")
                        NavigationLink {
                            ThoughtsView(showOnMap: showOnMap)
                        } label: {
                            StatTile(title: "尤利卡时刻", value: "\(store.thoughts.count)",
                                     icon: "lightbulb.fill", tint: .orange)
                        }
                        .accessibilityIdentifier("thoughtHistory")
                        .accessibilityHint("查看全部尤利卡时刻")
                    }
                    .buttonStyle(.plain)

                    RecentEventsCard(showOnMap: showOnMap)
                }
                .padding(.horizontal, 16)
                .padding(.bottom)
                .frame(maxWidth: 760)
            }
            .clipped()
            .background {
                // 将画面上沿的天空延伸至状态栏，保留灵动岛下方的完整横图。
                GeometryReader { geometry in
                    let inset = geometry.safeAreaInsets.top
                    Image(.homeBackground)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: inset / 2, alignment: .top)
                        .scaleEffect(y: -2)
                        .frame(height: inset)
                        .mask(LinearGradient(colors: [.clear, .clear, .black], startPoint: .top, endPoint: .bottom))
                        .offset(y: -inset)
                        .accessibilityHidden(true)
                }
            }
            .background {
                Image(.homeBackground)
                    .resizable()
                    .scaledToFill()
                    .overlay(.thinMaterial)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct HomeLandscape: View {
    var body: some View {
        Image(.homeBackground)
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
            .mask {
                LinearGradient(stops: [
                    .init(color: .black, location: 0.84),
                    .init(color: .clear, location: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
    }
}

// MARK: - 本地计时历史

struct LastVisitCard: View {
    @Environment(ShittingStore.self) private var store
    @Environment(\.calendar) private var calendar

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let visits = store.completedVisits
            let today = visits.filter { calendar.isDate($0.endedAt, inSameDayAs: context.date) }.count
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("蹲坑小报", systemImage: "clock.arrow.circlepath")
                        .font(.headline)
                    Spacer()
                    NavigationLink {
                        VisitHistoryView()
                    } label: {
                        HStack(spacing: 4) {
                            Label("蹲坑编年史", systemImage: "chart.xyaxis.line")
                            Image(systemName: "chevron.right").font(.caption2.bold())
                        }
                        .font(.subheadline)
                    }
                }
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("距上次收工").font(.caption).foregroundStyle(.secondary)
                        Text(store.timeSinceLast(now: context.date)?.text ?? "暂无记录")
                            .font(.title3.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.62)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Divider().frame(height: 36)
                    VStack(spacing: 4) {
                        Text("今日战绩").font(.caption).foregroundStyle(.secondary)
                        Text("\(today) 次").font(.title3.bold()).foregroundStyle(Color.accentColor)
                    }
                    .frame(minWidth: 82)
                    Divider().frame(height: 36)
                    VStack(spacing: 4) {
                        Text("累计战绩").font(.caption).foregroundStyle(.secondary)
                        Text("\(visits.count) 次")
                            .font(.title3.bold())
                            .accessibilityIdentifier("completedVisitCount")
                    }
                    .frame(minWidth: 82)
                }
                .monospacedDigit()
                if let last = visits.first {
                    HStack(spacing: 5) {
                        Text("上次收工")
                        Text(last.endedAt, format: .dateTime.month().day().hour().minute())
                        Text("·")
                        Text("用时 \(last.durationText)")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                } else {
                    Text(store.timer.phase == .finished && store.pendingVisit == nil
                         ? "旧版只留了时长。下次选「记录这次」就能开始计次。"
                         : "点「结束」再选「记录这次」，战绩就加 1。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

// MARK: - 快捷入口

struct QuickActionButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(tint)
                    Spacer()
                    Image(systemName: "plus")
                        .font(.footnote.bold())
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .contentShape(Rectangle())
    }
}

// MARK: - 最近记录

struct RecentEventsCard: View {
    let showOnMap: (VisitEvent) -> Void
    @Environment(ShittingStore.self) private var store

    var body: some View {
        let events = store.recentEvents(limit: 5)
        VStack(alignment: .leading, spacing: 12) {
            Text("最近动态")
                .font(.headline)

            if events.isEmpty {
                Text("还没有任何记录。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(events) { event in
                    HStack(spacing: 4) {
                        NavigationLink {
                            RecordDetailView(event: event, showOnMap: showOnMap)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: event.iconName)
                                    .font(.footnote)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 28, height: 28)
                                    .background(Circle().fill(Color.accentColor.opacity(0.12)))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.title)
                                        .font(.subheadline)
                                        .lineLimit(1)
                                    Text(event.date, format: .dateTime.month().day().hour().minute())
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                Text(event.date, format: .relative(presentation: .named))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("recentRecord")
                        .accessibilityHint("查看详情")
                        if event.coordinate != nil {
                            Button { showOnMap(event) } label: {
                                Image(systemName: "map")
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel("在地图上查看\(event.title)")
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
