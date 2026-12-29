import SwiftUI

/// 只在用户操作时写入状态，重绘数字时不写磁盘。
struct VisitTimerCard: View {
    @Environment(ShittingStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phrases = TimerPhrases()

    private let apricot = Color(red: 1, green: 0.82, blue: 0.53)
    private let cocoa = Color(red: 0.26, green: 0.13, blue: 0.08)

    var body: some View {
        let timer = store.timer
        VStack(spacing: 14) {
            if timer.phase == .running {
                TimelineView(.periodic(from: .now, by: 1)) { tick in
                    face(timer, at: tick.date)
                }
            } else {
                face(timer, at: .now)
            }
            HStack(spacing: 12) {
                switch timer.phase {
                case .idle, .finished:
                    control(timer.phase == .idle ? "开始计时" : "再来一次", icon: "play.fill") {
                        phrases = TimerPhrases()
                        store.startVisit()
                    }
                case .running, .paused:
                    if timer.phase == .running {
                        control("暂停", icon: "pause.fill") { store.pauseVisit() }
                    } else {
                        control("继续", icon: "play.fill") { store.resumeVisit() }
                    }
                    control("结束", icon: "stop.fill", primary: false) {
                        store.finishVisit()
                    }
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(colors: [Color(red: 0.23, green: 0.16, blue: 0.33),
                                    Color(red: 0.09, green: 0.13, blue: 0.23)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(0.9),
            in: RoundedRectangle(cornerRadius: 22)
        )
        .alert("这次战绩要留档吗？", isPresented: Binding(
            get: { store.pendingVisit != nil },
            set: { _ in }  // 由两个按钮决定如何处理，避免关闭弹窗时提前清空结果。
        ), presenting: store.pendingVisit) { _ in
            Button("记录这次") { store.savePendingVisit() }
            Button("不记录", role: .cancel) { store.discardPendingVisit() }
        } message: { visit in
            Text("这次蹲了 \(visit.durationText)。保存后会计入战绩和蹲功曲线。")
        }
    }

    private func face(_ timer: VisitTimer, at now: Date) -> some View {
        let seconds = Int(timer.elapsed(at: now))
        let phrase = sound(for: timer.phase, seconds: seconds)
        return VStack(spacing: 2) {
            HStack(spacing: 8) {
                Image(systemName: "waveform")
                Text(phrase)
                    .accessibilityIdentifier("timerPhrase")
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .contentTransition(.opacity)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: phrase)
                Image(systemName: "waveform")
            }
            .font(.headline)
            .foregroundStyle(apricot)
            Text(clockText(seconds))
                .font(.system(size: 54, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(.white)
                .accessibilityLabel("本次如厕时长")
                .accessibilityValue(Text(Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds]))))
                .accessibilityIdentifier("visitDuration")
        }
    }

    private func sound(for phase: VisitTimer.Phase, seconds: Int) -> String {
        switch phase {
        case .idle: return "咕噜咕噜…"
        case .running: return phrases.phrase(at: seconds)
        case .paused: return "嘘…中场休息"
        case .finished: return "哗啦啦，收工！"
        }
    }

    private func clockText(_ seconds: Int) -> String {
        let minutes = String(format: "%02d:%02d", seconds / 60 % 60, seconds % 60)
        return seconds < 3600 ? minutes : String(format: "%02d:", seconds / 3600) + minutes
    }

    private func control(_ title: String, icon: String, primary: Bool = true,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(primary ? cocoa : .white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(primary ? apricot : .white.opacity(0.17), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
