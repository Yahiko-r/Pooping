import Foundation
import Testing
@testable import ShittingCore

private actor FakeSharingService: ToiletSharingService {
    private(set) var published: [ToiletReview] = []
    private var remote: [ToiletReview] = []
    private(set) var lastQuery: (center: Coordinate, radius: Double)?

    func setRemote(_ reviews: [ToiletReview]) {
        remote = reviews
    }

    func publish(_ review: ToiletReview) async throws -> ToiletReview {
        var copy = review
        copy.isPublished = true
        published.append(copy)
        return copy
    }

    func sharedReviews(near center: Coordinate, radiusMeters: Double) async throws -> [ToiletReview] {
        lastQuery = (center, radiusMeters)
        return remote
    }
}

private let base = Date(timeIntervalSince1970: 1_800_000_000)

@Suite("ShittingStore：计时、列表、持久化、联网预留")
@MainActor
struct ShittingStoreTests {
    private let tempDir: URL
    private let fileURL: URL

    init() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("shitting-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        fileURL = tempDir.appendingPathComponent("store.json")
    }

    private func makeReview(
        place: String = "公司三楼",
        at date: Date? = nil,
        cleanliness: Int = 4,
        odor: Int = 2
    ) -> ToiletReview {
        ToiletReview(
            createdAt: date ?? base,
            coordinate: Coordinate(latitude: 31.23, longitude: 121.47),
            placeName: place,
            cleanliness: cleanliness,
            odorLevel: odor
        )
    }

    // MARK: - 模型

    @Test func reviewClampsRatingsIntoOneThroughFive() {
        #expect(makeReview(cleanliness: 99, odor: 0).cleanliness == 5)
        #expect(makeReview(cleanliness: 99, odor: 0).odorLevel == 1)
        #expect(makeReview(cleanliness: -3, odor: 42).cleanliness == 1)
        #expect(makeReview(cleanliness: -3, odor: 42).odorLevel == 5)
    }

    @Test func reviewScoreCombinesCleanlinessAndOdor() {
        // 干净 4 分 + 异味 2 分（6-2=4）→ 综合 4.0
        #expect(abs(makeReview(cleanliness: 4, odor: 2).score - 4.0) < 0.000_001)
        #expect(makeReview(cleanliness: 4, odor: 2).scoreText == "4.0")
        // 最差 1+1 → 1.0；最好 5+5 → 5.0
        #expect(abs(makeReview(cleanliness: 1, odor: 5).score - 1.0) < 0.000_001)
        #expect(abs(makeReview(cleanliness: 5, odor: 1).score - 5.0) < 0.000_001)
        // 半星：干净 3，异味 4 → (3 + 2) / 2 = 2.5
        #expect(abs(makeReview(cleanliness: 3, odor: 4).score - 2.5) < 0.000_001)
        #expect(makeReview(cleanliness: 3, odor: 4).scoreText == "2.5")
    }

    @Test func reviewTitlesCoverEveryCombination() {
        let titles = ["星际禁蹲区", "提裤就跑", "非急勿入", "速蹲速撤", "地球普通坑",
                      "星际补给站", "值得绕路蹲", "跨星系也来", "星球独占厕所"]
        for clean in 1...5 {
            for odor in 1...5 {
                let preview = ToiletRating(cleanliness: clean, odorLevel: odor)
                #expect(preview.title == titles[clean - odor + 4])
                #expect(!preview.emoji.isEmpty && !preview.quip.isEmpty)
                #expect(makeReview(cleanliness: clean, odor: odor).rating == preview)
            }
        }
    }

    @Test func reviewTitleIsDerivedFromSavedValues() throws {
        var review = makeReview(cleanliness: 5, odor: 1)
        let data = try JSONEncoder().encode(review)
        #expect(!String(decoding: data, as: UTF8.self).contains("rating"))
        review = try JSONDecoder().decode(ToiletReview.self, from: data)
        #expect(review.rating.title == "星球独占厕所")
        review.odorLevel = 2
        #expect(review.rating.title == "跨星系也来")
    }

    @Test func reviewDescriptions() {
        #expect(makeReview(cleanliness: 5, odor: 1).cleanlinessDescription == "非常干净")
        #expect(makeReview(cleanliness: 1, odor: 5).cleanlinessDescription == "很脏")
        #expect(makeReview(cleanliness: 5, odor: 1).odorDescription == "无异味")
        #expect(makeReview(cleanliness: 1, odor: 5).odorDescription == "异味很重")
    }

    @Test func placeNameTrimsAndFallsBackToDefault() {
        #expect(makeReview(place: "  公司三楼 ").placeName == "公司三楼")
        #expect(makeReview(place: "   ").placeName == "未命名厕所")
        #expect(makeReview(place: "").placeName == "未命名厕所")
    }

    @Test func reviewCommentIsTrimmed() {
        let review = ToiletReview(
            coordinate: Coordinate(latitude: 0, longitude: 0),
            placeName: "x",
            cleanliness: 3,
            odorLevel: 3,
            comment: "  还不错  \n"
        )
        #expect(review.comment == "还不错")
    }

    @Test func reviewDefaults() {
        let review = makeReview()
        #expect(review.isPublished == false)
        #expect(review.amenities.isEmpty)
        #expect(review.comment == "")
    }

    @Test func thoughtTrimsText() {
        let thought = ThoughtEntry(text: "  嗯……今天的思考  \n", mood: .blissful)
        #expect(thought.text == "嗯……今天的思考")
        #expect(thought.mood == .blissful)
    }

    @Test func thoughtDropsEmptyOrUnattachedPlaceName() {
        let coordinate = Coordinate(latitude: 31.23, longitude: 121.47)
        let unnamed = ThoughtEntry(text: "随记", mood: .calm, coordinate: coordinate, placeName: " \n ")
        #expect(unnamed.coordinate == coordinate)
        #expect(unnamed.placeName == nil)

        let withoutLocation = ThoughtEntry(text: "随记", mood: .calm, placeName: "之前的地点")
        #expect(withoutLocation.coordinate == nil)
        #expect(withoutLocation.placeName == nil)
    }

    @Test func moodCatalog() {
        #expect(Mood.allCases.map(\.title) == [
            "畅快", "轻松", "平静", "烦躁", "痛苦", "使劲中", "狂冒汗", "憋不住", "腿麻了", "爽翻了"
        ])
        #expect(Mood.allCases.map(\.score) == [5, 4, 3, 2, 1, 2, 1, 1, 2, 5])
        #expect(Mood.straining.emoji == "😖")
        #expect(Set(Mood.allCases.map(\.emoji)).count == Mood.allCases.count)
    }

    @Test func amenityCatalog() {
        #expect(ToiletAmenity.allCases.count == 9)
        #expect(ToiletAmenity.allCases.map(\.title) == [
            "有纸巾", "有洗手液", "有烘手机", "有挂钩", "门锁完好",
            "坐便", "蹲便", "无障碍", "母婴台"
        ])
        #expect(Set(ToiletAmenity.allCases.map(\.title)).count == 9)
        #expect(Set(ToiletAmenity.allCases.map(\.icon)).count == 9)
    }

    // MARK: - 最近动态和独立计时

    @Test func emptyStoreHasNoLastEvent() {
        let store = ShittingStore(fileURL: fileURL)
        #expect(store.lastEvent == nil)
        #expect(store.timeSinceLast(now: base) == nil)
        #expect(store.recentEvents().isEmpty)
    }

    @Test func reviewBecomesLastEvent() {
        let store = ShittingStore(fileURL: fileURL)
        let review = store.addReview(makeReview(at: base))
        #expect(store.lastEvent == VisitEvent(date: base, kind: .toiletReview(review)))
        // 1 天 2 小时后
        let later = base.addingTimeInterval(24 * 3600 + 2 * 3600)
        #expect(store.timeSinceLast(now: later) == nil)
    }

    @Test func laterThoughtOverridesEarlierReview() {
        let store = ShittingStore(fileURL: fileURL)
        store.addReview(makeReview(at: base))
        let thought = try! store.addThought(text: "舒畅", mood: .relaxed, at: base.addingTimeInterval(3600))
        #expect(store.lastEvent == VisitEvent(date: base.addingTimeInterval(3600), kind: .thought(thought)))
        #expect(store.timeSinceLast(now: base.addingTimeInterval(3600 + 45 * 60)) == nil)
    }

    @Test func earlierThoughtDoesNotOverrideLaterReview() {
        let store = ShittingStore(fileURL: fileURL)
        try! store.addThought(text: "先记个想法", mood: .calm, at: base)
        let review = store.addReview(makeReview(at: base.addingTimeInterval(600)))
        #expect(store.lastEvent == VisitEvent(date: base.addingTimeInterval(600), kind: .toiletReview(review)))
    }

    @Test func tieOnTimePrefersReview() {
        let store = ShittingStore(fileURL: fileURL)
        try! store.addThought(text: "同时", mood: .calm, at: base)
        let review = store.addReview(makeReview(at: base))
        #expect(store.lastEvent == VisitEvent(date: base, kind: .toiletReview(review)))
    }

    @Test func lastEventIsBasedOnCreationTimeNotInsertionOrder() {
        let store = ShittingStore(fileURL: fileURL)
        let newer = store.addReview(makeReview(place: "新", at: base.addingTimeInterval(7200)))
        store.addReview(makeReview(place: "旧", at: base))
        #expect(store.lastEvent == VisitEvent(date: base.addingTimeInterval(7200), kind: .toiletReview(newer)))
    }

    @Test func recentEventsMergedNewestFirstAndLimited() {
        let store = ShittingStore(fileURL: fileURL)
        let r1 = store.addReview(makeReview(place: "A", at: base))
        let r2 = store.addReview(makeReview(place: "B", at: base.addingTimeInterval(300)))
        let t1 = try! store.addThought(text: "t1", mood: .calm, at: base.addingTimeInterval(100))
        let t2 = try! store.addThought(text: "t2", mood: .blissful, at: base.addingTimeInterval(600))

        let events = store.recentEvents(limit: 10)
        #expect(events.map(\.date) == [
            base.addingTimeInterval(600),
            base.addingTimeInterval(300),
            base.addingTimeInterval(100),
            base
        ])
        #expect(events.map(\.kind) == [
            .thought(t2),
            .toiletReview(r2),
            .thought(t1),
            .toiletReview(r1)
        ])
        #expect(store.recentEvents(limit: 2).map(\.date) == [
            base.addingTimeInterval(600),
            base.addingTimeInterval(300)
        ])
        #expect(store.recentEvents(limit: 0).isEmpty)
    }

    // MARK: - 列表顺序 / 删除 / 校验

    @Test func listsAreSortedNewestFirst() {
        let store = ShittingStore(fileURL: fileURL)
        store.addReview(makeReview(place: "旧", at: base))
        store.addReview(makeReview(place: "新", at: base.addingTimeInterval(100)))
        store.addReview(makeReview(place: "中", at: base.addingTimeInterval(50)))
        #expect(store.reviews.map(\.placeName) == ["新", "中", "旧"])

        try! store.addThought(text: "旧", mood: .calm, at: base)
        try! store.addThought(text: "新", mood: .calm, at: base.addingTimeInterval(100))
        #expect(store.thoughts.map(\.text) == ["新", "旧"])
    }

    @Test func addThoughtRejectsBlankText() {
        let store = ShittingStore(fileURL: fileURL)
        #expect(throws: StoreError.emptyThoughtText) {
            try store.addThought(text: "   \n ", mood: .irritable)
        }
        #expect(store.thoughts.isEmpty)
        #expect(store.lastEvent == nil)
    }

    @Test func deletingReviewRecalculatesLastEvent() {
        let store = ShittingStore(fileURL: fileURL)
        let old = store.addReview(makeReview(place: "旧", at: base))
        let latest = store.addReview(makeReview(place: "新", at: base.addingTimeInterval(3600)))
        store.deleteReview(id: latest.id)
        #expect(store.reviews.map(\.id) == [old.id])
        #expect(store.lastEvent == VisitEvent(date: base, kind: .toiletReview(old)))
        // 删除不存在的 id 不报错也不改变数据
        store.deleteReview(id: UUID())
        #expect(store.reviews.count == 1)
    }

    @Test func deletingThoughtRecalculatesLastEvent() {
        let store = ShittingStore(fileURL: fileURL)
        let review = store.addReview(makeReview(at: base))
        let thought = try! store.addThought(text: "后来的", mood: .calm, at: base.addingTimeInterval(3600))
        store.deleteThought(id: thought.id)
        #expect(store.thoughts.isEmpty)
        #expect(store.lastEvent == VisitEvent(date: base, kind: .toiletReview(review)))
    }

    // MARK: - 本地持久化

    @Test func missingFileStartsWithEmptyStore() {
        let store = ShittingStore(fileURL: fileURL)
        #expect(store.reviews.isEmpty)
        #expect(store.thoughts.isEmpty)
        #expect(store.persistenceError == nil)
    }

    @Test func persistenceRoundTrip() {
        let store = ShittingStore(fileURL: fileURL)
        let review = ToiletReview(
            createdAt: Date(timeIntervalSince1970: 1_800_000_123.456),
            coordinate: Coordinate(latitude: 39.9042, longitude: 116.4074),
            placeName: "国贸地铁站",
            cleanliness: 5,
            odorLevel: 1,
            comment: "很香",
            amenities: [.toiletPaper, .handDryer],
            isPublished: false
        )
        store.addReview(review)
        let thought = try! store.addThought(text: "今天很顺", mood: .blissful, at: Date(timeIntervalSince1970: 1_800_000_200))
        #expect(store.persistenceError == nil)
        #expect(FileManager.default.fileExists(atPath: fileURL.path))

        let reloaded = ShittingStore(fileURL: fileURL)
        #expect(reloaded.reviews == [review])
        #expect(reloaded.thoughts == [thought])
        #expect(reloaded.lastEvent == VisitEvent(date: thought.createdAt, kind: .thought(thought)))
    }

    @Test func legacyThoughtsSurviveAddingLocationsAndReloading() throws {
        let legacy = """
        {"schemaVersion":1,"reviews":[],"thoughts":[{
            "id":"6B81D011-1137-4794-B08C-2C3D887AC4E8",
            "createdAt":800000000,"text":"旧版记录","mood":"calm"
        }]}
        """
        try Data(legacy.utf8).write(to: fileURL)
        let store = ShittingStore(fileURL: fileURL)
        #expect(store.persistenceError == nil)
        let old = try #require(store.thoughts.first)
        #expect(old.text == "旧版记录")
        #expect(old.coordinate == nil)
        #expect(old.placeName == nil)

        let coordinate = Coordinate(latitude: 31.2304, longitude: 121.4737)
        let located = try store.addThought(
            text: "散步", mood: .relaxed, coordinate: coordinate, placeName: " 人民广场\n", at: base
        )
        #expect(located.coordinate == coordinate)
        #expect(located.placeName == "人民广场")
        let plain = try store.addThought(text: "无位置", mood: .calm, at: base.addingTimeInterval(60))
        #expect(plain.coordinate == nil)
        #expect(plain.placeName == nil)

        let reloaded = ShittingStore(fileURL: fileURL)
        #expect(reloaded.persistenceError == nil)
        #expect(reloaded.thoughts == [plain, located, old])
    }

    @Test func updatingAndRemovingThoughtLocationPreservesEntryAndOrder() throws {
        let store = ShittingStore(fileURL: fileURL)
        let old = try store.addThought(text: "散步", mood: .relaxed, at: base)
        let recent = try store.addThought(text: "晚餐", mood: .blissful, at: base.addingTimeInterval(60))
        let point = Coordinate(latitude: 31.2304, longitude: 121.4737)
        store.updateThoughtLocation(id: old.id, coordinate: point, placeName: " 人民广场\n")

        let located = ThoughtEntry(
            id: old.id, createdAt: base, text: old.text, mood: old.mood,
            coordinate: point, placeName: "人民广场"
        )
        let reloaded = ShittingStore(fileURL: fileURL)
        #expect(reloaded.thoughts == [recent, located])

        reloaded.updateThoughtLocation(id: old.id, coordinate: point, placeName: " \n ")
        #expect(reloaded.thoughts.last?.coordinate == point)
        #expect(reloaded.thoughts.last?.placeName == nil)
        reloaded.updateThoughtLocation(id: old.id, coordinate: nil, placeName: "旧地名")
        #expect(ShittingStore(fileURL: fileURL).thoughts == [recent, old])
    }

    @Test func updatingMissingThoughtDoesNotWriteFile() {
        let store = ShittingStore(fileURL: fileURL)
        let point = Coordinate(latitude: 31.2304, longitude: 121.4737)
        store.updateThoughtLocation(id: UUID(), coordinate: point, placeName: "人民广场")
        #expect(store.thoughts.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: fileURL.path))
    }

    @Test func corruptedFileStartsEmptyAndReportsError() throws {
        try Data("这不是 JSON {{{".utf8).write(to: fileURL)
        let store = ShittingStore(fileURL: fileURL)
        #expect(store.reviews.isEmpty)
        #expect(store.thoughts.isEmpty)
        #expect(store.persistenceError != nil)

        // 损坏后仍能正常写入新数据
        let review = store.addReview(makeReview())
        #expect(store.persistenceError == nil)
        let reloaded = ShittingStore(fileURL: fileURL)
        #expect(reloaded.reviews == [review])
    }

    @Test func deletionIsPersisted() {
        let store = ShittingStore(fileURL: fileURL)
        let review = store.addReview(makeReview())
        let thought = try! store.addThought(text: "x", mood: .calm)
        store.deleteReview(id: review.id)
        store.deleteThought(id: thought.id)
        let reloaded = ShittingStore(fileURL: fileURL)
        #expect(reloaded.reviews.isEmpty)
        #expect(reloaded.thoughts.isEmpty)
    }

    @Test func memoryOnlyStoreWorksWithoutFile() {
        let store = ShittingStore(fileURL: nil)
        store.addReview(makeReview())
        try! store.addThought(text: "x", mood: .calm)
        #expect(store.reviews.count == 1)
        #expect(store.thoughts.count == 1)
        #expect(store.persistenceError == nil)
    }

    // MARK: - 联网分享（预留接口）

    @Test func defaultServiceIsUnavailableForNow() async {
        let store = ShittingStore(fileURL: fileURL)
        let review = store.addReview(makeReview())

        var publishThrew = false
        do {
            try await store.publishReview(id: review.id)
        } catch let error as SharingError {
            publishThrew = true
            #expect(error == .notAvailable)
            #expect(error.errorDescription == "联网分享功能即将推出，敬请期待。")
        } catch {
            Issue.record("意外的错误：\(error)")
        }
        #expect(publishThrew)
        #expect(store.reviews[0].isPublished == false)

        var fetchThrew = false
        do {
            _ = try await store.fetchSharedReviews(near: Coordinate(latitude: 31.23, longitude: 121.47))
        } catch let error as SharingError {
            fetchThrew = true
            #expect(error == .notAvailable)
        } catch {
            Issue.record("意外的错误：\(error)")
        }
        #expect(fetchThrew)
    }

    @Test func publishWithServiceMarksReviewPublishedAndPersists() async throws {
        let service = FakeSharingService()
        let store = ShittingStore(fileURL: fileURL, sharingService: service)
        let review = store.addReview(makeReview())
        try await store.publishReview(id: review.id)

        #expect(store.reviews[0].isPublished == true)
        #expect(await service.published.map(\.id) == [review.id])

        let reloaded = ShittingStore(fileURL: fileURL)
        #expect(reloaded.reviews[0].isPublished == true)
    }

    @Test func publishUnknownReviewThrowsNotFound() async {
        let service = FakeSharingService()
        let store = ShittingStore(fileURL: fileURL, sharingService: service)
        await #expect(throws: StoreError.reviewNotFound) {
            try await store.publishReview(id: UUID())
        }
        #expect(await service.published.isEmpty)
    }

    @Test func fetchSharedReviewsDelegatesToService() async throws {
        let service = FakeSharingService()
        let remote = ToiletReview(
            createdAt: base,
            coordinate: Coordinate(latitude: 31.231, longitude: 121.471),
            placeName: "别人分享的厕所",
            cleanliness: 5,
            odorLevel: 1,
            isPublished: true
        )
        await service.setRemote([remote])
        let store = ShittingStore(fileURL: fileURL, sharingService: service)

        let center = Coordinate(latitude: 31.23, longitude: 121.47)
        let result = try await store.fetchSharedReviews(near: center, radiusMeters: 2000)
        #expect(result == [remote])
        let query = await service.lastQuery
        #expect(query?.center == center)
        #expect(query?.radius == 2000)
        // 分享接口不应该污染本地“我的评价”
        #expect(store.reviews.isEmpty)
    }
}
