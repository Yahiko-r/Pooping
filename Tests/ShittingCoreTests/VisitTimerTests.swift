import Foundation
import Testing
@testable import ShittingCore

@Suite("本次如厕计时")
struct VisitTimerTests {
    private func time(_ seconds: TimeInterval) -> Date {
        Date(timeIntervalSinceReferenceDate: 800_000_000 + seconds)
    }

    @Test func timerPhrasesHoldForFourSecondsAndCycleWithoutRepeats() {
        let phrases = TimerPhrases()
        let count = phrases.allPhrases.count
        #expect(count == 60)
        #expect(Set(phrases.allPhrases).count == count)
        #expect(phrases.allPhrases.allSatisfy { !$0.isEmpty })
        let cycle = (0..<count).map { phrases.phrase(at: $0 * 4) }
        #expect(Set(cycle).count == count)
        #expect(cycle.contains("吭哧吭哧…"))
        #expect(cycle.contains("噗叽！"))
        #expect(cycle.contains("稀里哗啦…"))
        #expect(cycle.contains("咕噜噜——"))
        for group in 0..<4 {
            let english = stride(from: group, to: count, by: 4)
                .map { cycle[$0] }
                .filter { $0.first?.isASCII == true }
            #expect(english.count == 5)
        }
        for second in 0..<(count * 8) {
            #expect(phrases.phrase(at: second) == cycle[(second / 4) % cycle.count])
        }
    }

    @Test func countsOnlyRunningIntervals() {
        var timer = VisitTimer()
        #expect(timer.phase == .idle)
        #expect(timer.elapsed(at: time(0)) == 0)
        timer.start(at: time(0))
        #expect(timer.phase == .running)
        #expect(timer.elapsed(at: time(8)) == 8)
        timer.pause(at: time(10.5))
        #expect(timer.phase == .paused)
        #expect(timer.elapsed(at: time(60)) == 10.5)
        timer.resume(at: time(60))
        timer.pause(at: time(69))
        timer.resume(at: time(90))
        timer.finish(at: time(92.5))
        #expect(timer.phase == .finished)
        #expect(timer.elapsed(at: time(300)) == 22)
    }

    @Test func finishingWhilePausedFreezesResultUntilNextStart() {
        var timer = VisitTimer()
        timer.start(at: time(1))
        timer.pause(at: time(16))
        timer.finish(at: time(100))
        #expect(timer.phase == .finished)
        #expect(timer.elapsed(at: time(200)) == 15)
        timer.start(at: time(200))
        #expect(timer.phase == .running)
        #expect(timer.elapsed(at: time(200)) == 0)
        #expect(timer.elapsed(at: time(205)) == 5)
    }

    @Test func ignoresInvalidTransitions() {
        var timer = VisitTimer()
        timer.pause(at: time(1))
        timer.resume(at: time(2))
        timer.finish(at: time(3))
        #expect(timer == VisitTimer())

        timer.start(at: time(10))
        let running = timer
        timer.start(at: time(11))
        timer.resume(at: time(12))
        #expect(timer == running)

        timer.pause(at: time(15))
        let paused = timer
        timer.pause(at: time(20))
        timer.start(at: time(21))
        #expect(timer == paused)

        timer.finish(at: time(25))
        let finished = timer
        timer.finish(at: time(26))
        timer.resume(at: time(27))
        timer.pause(at: time(28))
        #expect(timer == finished)
    }

    @Test func restoresRunningPausedAndFinishedTimers() throws {
        func reload(_ timer: VisitTimer) throws -> VisitTimer {
            let data = try JSONEncoder().encode(timer)
            return try JSONDecoder().decode(VisitTimer.self, from: data)
        }

        var timer = VisitTimer()
        timer.start(at: time(0))
        timer.pause(at: time(5))
        timer = try reload(timer)
        #expect(timer.phase == .paused)
        #expect(timer.elapsed(at: time(300)) == 5)
        timer.resume(at: time(300))
        timer = try reload(timer)
        #expect(timer.phase == .running)
        #expect(timer.elapsed(at: time(3900)) == 3605)
        timer.finish(at: time(3900))
        timer = try reload(timer)
        #expect(timer.phase == .finished)
        #expect(timer.elapsed(at: time(7200)) == 3605)
    }

    @Test func clockRollbackDoesNotSubtractPriorIntervals() {
        var timer = VisitTimer()
        timer.start(at: time(0))
        timer.pause(at: time(10))
        timer.resume(at: time(20))
        #expect(timer.elapsed(at: time(5)) == 10)
        timer.finish(at: time(5))
        #expect(timer.elapsed(at: time(50)) == 10)
    }
}
