import CoreLocation
import Observation

extension Coordinate {
    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    init(_ clCoordinate: CLLocationCoordinate2D) {
        self.init(latitude: clCoordinate.latitude, longitude: clCoordinate.longitude)
    }
}

extension ToiletReview {
    var clCoordinate: CLLocationCoordinate2D { coordinate.clCoordinate }
}

/// 仅在界面主动请求时取一次位置。授权回调也可能在初始化时到达。
@Observable
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private enum Phase { case idle, authorizing, locating }
    private var phase = Phase.idle
    private let manager: CLLocationManager
    private(set) var coordinate: Coordinate?
    private(set) var failureText: String?
    /// 重新定位到同一个坐标时，地图也应重新居中。
    private(set) var updateCount = 0
    var isRequesting: Bool { phase != .idle }

    override init() {
        let manager = CLLocationManager()
        self.manager = manager
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    func requestLocation() {
        guard !isRequesting else { return }
        failureText = nil
        coordinate = nil
        switch manager.authorizationStatus {
        case .notDetermined:
            phase = .authorizing
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            phase = .locating
            manager.requestLocation()
        case .denied, .restricted:
            failureText = Self.permissionMessage
        @unknown default:
            failureText = "无法获取定位，可以在地图上点选位置。"
        }
    }

    func cancelRequest() {
        if phase == .locating { manager.stopUpdatingLocation() }
        phase = .idle
        coordinate = nil
        failureText = nil
    }

    private static let permissionMessage = "定位权限未开启，可以在地图上点选位置，或在系统设置里允许 Pooping 使用定位。"
    private static let unavailableMessage = "暂时无法定位，请重试或在地图上点选位置。"

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            // 从系统设置重新授权时，只重试之前因权限被拒绝的请求。
            if phase == .idle, failureText == Self.permissionMessage {
                requestLocation()
                return
            }
            guard phase == .authorizing else { return }
            phase = .locating
            manager.requestLocation()
        case .denied, .restricted:
            guard isRequesting || coordinate != nil else { return }
            cancelRequest()
            failureText = Self.permissionMessage
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard phase == .locating else { return }
        phase = .idle
        guard let location = locations.last, location.horizontalAccuracy >= 0,
              CLLocationCoordinate2DIsValid(location.coordinate) else {
            failureText = Self.unavailableMessage
            return
        }
        coordinate = Coordinate(location.coordinate)
        updateCount += 1
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard phase == .locating else { return }
        phase = .idle
        failureText = (error as? CLError)?.code == .denied ? Self.permissionMessage : Self.unavailableMessage
    }
}
