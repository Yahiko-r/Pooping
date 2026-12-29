import Foundation

/// 联网分享厕所评价的服务接口。
///
/// 目前 App 使用 `UnavailableSharingService`（所有调用都会提示“即将推出”）。
/// 未来接入后端时，只要实现这个协议并传给 `ShittingStore(sharingService:)`，
/// 地图上的“他人分享”和评价里的“发布到广场”就会自动生效，界面不用改。
public protocol ToiletSharingService: Sendable {
    /// 把一条本地评价发布到线上，返回带 `isPublished = true` 的评价。
    func publish(_ review: ToiletReview) async throws -> ToiletReview

    /// 拉取某个坐标附近、别人分享的厕所评价。
    func sharedReviews(near center: Coordinate, radiusMeters: Double) async throws -> [ToiletReview]
}

public enum SharingError: Error, LocalizedError, Equatable, Sendable {
    case notAvailable

    public var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "联网分享功能即将推出，敬请期待。"
        }
    }
}

/// 现在的占位实现：联网功能还没上线。
public struct UnavailableSharingService: ToiletSharingService {
    public init() {}

    public func publish(_ review: ToiletReview) async throws -> ToiletReview {
        throw SharingError.notAvailable
    }

    public func sharedReviews(near center: Coordinate, radiusMeters: Double) async throws -> [ToiletReview] {
        throw SharingError.notAvailable
    }
}
