import Foundation
import Testing
@testable import ShittingCore

@MainActor
@Suite("仅按结束后确认保存的计时统计如厕次数")
struct VisitSessionTests {
    private let file = FileManager.default.temporaryDirectory
        .appendingPathComponent("pooping-visits-\(UUID()).json")

    private func time(_ seconds: TimeInterval) -> Date {
        Date(timeIntervalSinceReferenceDate: 800_000_000 + seconds)
    }

    private func review(at seconds: TimeInterval) -> ToiletReview {
        ToiletReview(
            createdAt: time(seconds), coordinate: Coordinate(latitude: 31.23, longitude: 121.47),
            placeName: "三楼", cleanliness: 4, odorLevel: 2
        )
    }

    @Test func reviewsAndEurekaMomentsNeverCountOrChangeTheLastVisit() throws {
        let store = ShittingStore(fileURL: nil)
        let rating = store.addReview(review(at: 0))
        let first = try store.addThought(text: "灵感一", mood: .calm, at: time(20))
        #expect(store.completedVisits.isEmpty)
        #expect(store.timeSinceLast(now: time(30)) == nil)

        store.startVisit(at: time(60))
        let second = try store.addThought(text: "灵感二", mood: .relaxed, at: time(90))
        #expect(store.completedVisits.isEmpty)
        store.finishVisit(at: time(120))
        #expect(store.completedVisits.isEmpty)
        store.savePendingVisit()
        let later = store.addReview(review(at: 600))
        #expect(store.completedVisits.count == 1)
        #expect(store.timeSinceLast(now: time(720))?.totalMinutes == 10)

        store.deleteReview(id: rating.id)
        store.deleteReview(id: later.id)
        store.deleteThought(id: first.id)
        store.deleteThought(id: second.id)
        #expect(store.completedVisits.count == 1)
        #expect(store.completedVisits.first?.endedAt == time(120))
    }

    @Test func pendingTimerSurvivesRelaunchAndSavesTheOriginalEndOnlyOnce() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let store = ShittingStore(fileURL: file)
        store.startVisit(at: time(0))
        store.pauseVisit(at: time(20))
        let paused = ShittingStore(fileURL: file)
        #expect(paused.timer.phase == .paused)
        #expect(paused.completedVisits.isEmpty)
        #expect(paused.timeSinceLast(now: time(1_000)) == nil)
        paused.resumeVisit(at: time(1_860))

        let running = ShittingStore(fileURL: file)
        #expect(running.timer.phase == .running)
        running.finishVisit(at: time(1_900))
        let pending = try #require(running.pendingVisit)
        #expect(pending.endedAt == time(1_900))
        #expect(pending.duration == 60)
        running.finishVisit(at: time(1_901))
        running.startVisit(at: time(2_000))

        let awaitingDecision = ShittingStore(fileURL: file)
        #expect(awaitingDecision.timer.phase == .finished)
        #expect(awaitingDecision.timer.elapsed(at: time(2_020)) == 60)
        #expect(awaitingDecision.pendingVisit?.id == pending.id)
        #expect(awaitingDecision.completedVisits.isEmpty)
        #expect(awaitingDecision.timeSinceLast(now: time(2_020)) == nil)
        awaitingDecision.savePendingVisit()
        awaitingDecision.savePendingVisit()

        let finished = ShittingStore(fileURL: file)
        #expect(finished.pendingVisit == nil)
        #expect(finished.completedVisits.count == 1)
        let visit = try #require(finished.completedVisits.first)
        #expect(visit.id == pending.id)
        #expect(visit.endedAt == time(1_900))
        #expect(visit.duration == 60)
        #expect(finished.timeSinceLast(now: time(2_020))?.totalMinutes == 2)
    }

    @Test func discardingPendingResultLeavesHistoryAndIndependentEntriesUntouched() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let store = ShittingStore(fileURL: file)
        store.startVisit(at: time(0))
        store.finishVisit(at: time(60))
        store.savePendingVisit()
        let previous = try #require(store.completedVisits.first)
        store.startVisit(at: time(120))
        let rating = store.addReview(review(at: 130))
        let thought = try store.addThought(text: "保留灵感", mood: .relaxed, at: time(140))
        store.finishVisit(at: time(180))
        #expect(store.pendingVisit?.endedAt == time(180))
        #expect(store.timeSinceLast(now: time(240))?.totalMinutes == 3)
        store.discardPendingVisit()
        store.savePendingVisit()

        let reloaded = ShittingStore(fileURL: file)
        #expect(reloaded.pendingVisit == nil)
        #expect(reloaded.timer.phase == .idle)
        #expect(reloaded.completedVisits.map(\.id) == [previous.id])
        #expect(reloaded.reviews == [rating])
        #expect(reloaded.thoughts == [thought])
    }

    @Test func separateTimersEndingInTheSameSecondHaveDistinctIDs() {
        let store = ShittingStore(fileURL: nil)
        store.finishVisit(at: time(0))
        #expect(store.pendingVisit == nil)
        #expect(store.completedVisits.isEmpty)
        store.startVisit(at: time(0))
        store.finishVisit(at: time(10))
        store.savePendingVisit()
        store.startVisit(at: time(10))
        store.finishVisit(at: time(10))
        store.savePendingVisit()
        #expect(store.completedVisits.count == 2)
        #expect(Set(store.completedVisits.map(\.id)).count == 2)
        #expect(store.completedVisits.map(\.duration).sorted() == [0, 10])
        #expect(store.reviews.isEmpty)
        #expect(store.thoughts.isEmpty)
    }

    @Test func deletingAVisitRevealsPreviousEndAndPreservesIndependentRecords() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let store = ShittingStore(fileURL: file)
        store.startVisit(at: time(0))
        store.finishVisit(at: time(60))
        store.savePendingVisit()
        store.startVisit(at: time(120))
        let rating = store.addReview(review(at: 130))
        let thought = try store.addThought(text: "记下来", mood: .calm, at: time(140))
        store.pauseVisit(at: time(150))
        #expect(store.timeSinceLast(now: time(180))?.totalMinutes == 2)
        store.finishVisit(at: time(240))
        store.savePendingVisit()
        #expect(store.completedVisits.map(\.endedAt) == [time(240), time(60)])
        let latest = try #require(store.completedVisits.first)
        #expect(latest.duration == 30)
        store.deleteVisit(id: latest.id)

        let reloaded = ShittingStore(fileURL: file)
        #expect(reloaded.completedVisits.map(\.endedAt) == [time(60)])
        #expect(reloaded.timeSinceLast(now: time(300))?.totalMinutes == 4)
        let previous = try #require(reloaded.completedVisits.first)
        reloaded.deleteVisit(id: previous.id)
        #expect(reloaded.timeSinceLast(now: time(300)) == nil)
        #expect(reloaded.reviews == [rating])
        #expect(reloaded.thoughts == [thought])
    }

    @Test func oldSnapshotsDoNotInferAnyVisitsFromReviewsOrNotes() throws {
        struct LegacySnapshot: Encodable {
            let schemaVersion = 1
            let reviews: [ToiletReview]
            let thoughts: [ThoughtEntry]
        }

        defer { try? FileManager.default.removeItem(at: file) }
        let thought = ThoughtEntry(createdAt: time(120), text: "旧版灵感", mood: .calm)
        let legacy = LegacySnapshot(reviews: [review(at: 0)], thoughts: [thought])
        try JSONEncoder().encode(legacy).write(to: file)
        let store = ShittingStore(fileURL: file)
        #expect(store.persistenceError == nil)
        #expect(store.completedVisits.isEmpty)
        #expect(store.timeSinceLast(now: time(180)) == nil)

        store.startVisit(at: time(200))
        store.finishVisit(at: time(260))
        store.savePendingVisit()
        let reloaded = ShittingStore(fileURL: file)
        #expect(reloaded.completedVisits.map(\.endedAt) == [time(260)])
        #expect(reloaded.reviews == legacy.reviews)
        #expect(reloaded.thoughts == legacy.thoughts)
    }

    @Test func legacyTimerIsOnlyAFallbackAndCannotCreatePastVisits() {
        defer { try? FileManager.default.removeItem(at: file) }
        var legacy = VisitTimer()
        legacy.start(at: time(0))
        let imported = ShittingStore(fileURL: file, legacyTimer: legacy)
        #expect(imported.timer.phase == .running)
        #expect(imported.timer.elapsed(at: time(20)) == 20)
        #expect(imported.pendingVisit == nil)
        #expect(imported.completedVisits.isEmpty)
        imported.pauseVisit(at: time(30))

        legacy.finish(at: time(60))
        let ended = ShittingStore(fileURL: nil, legacyTimer: legacy)
        #expect(ended.timer.phase == .finished)
        #expect(ended.timer.elapsed(at: time(120)) == 60)
        #expect(ended.pendingVisit == nil)
        #expect(ended.completedVisits.isEmpty)

        let restored = ShittingStore(fileURL: file, legacyTimer: legacy)
        #expect(restored.timer.phase == .paused)
        #expect(restored.timer.elapsed(at: time(120)) == 30)
        #expect(restored.pendingVisit == nil)
        #expect(restored.completedVisits.isEmpty)
    }
}
