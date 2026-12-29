import CoreLocation
import MapKit
import SwiftUI

/// 评价和想法共用的选点表单。已有位置时保留它，直到用户主动更改。
struct LocationPickerSection: View {
    @Binding var coordinate: Coordinate?
    @Binding var placeName: String

    @State private var location = LocationProvider()
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var hasEditedName = false
    @State private var hasAppeared = false

    var body: some View {
        Section {
            MapReader { proxy in
                Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
                    if let coordinate {
                        Annotation("所选位置", coordinate: coordinate.clCoordinate) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.title)
                                .foregroundStyle(.red)
                                .background(Circle().fill(.white).padding(3))
                        }
                    }
                }
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onTapGesture { point in
                    guard let selected = proxy.convert(point, from: .local) else { return }
                    location.cancelRequest()
                    movePin(to: Coordinate(selected))
                }
            }
            .listRowInsets(EdgeInsets())
            .task(id: coordinate) {
                if let coordinate { await fillPlaceName(for: coordinate) }
            }

            TextField("地点名称，例如：公司三楼", text: Binding(
                get: { placeName },
                set: {
                    hasEditedName = true
                    placeName = $0
                }
            ))

            HStack {
                if location.isRequesting {
                    ProgressView().controlSize(.small)
                    Text("正在获取当前位置…")
                } else {
                    Label(
                        coordinate.map { String(format: "%.5f, %.5f", $0.latitude, $0.longitude) } ?? "尚未选择位置",
                        systemImage: "location"
                    )
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Button("使用当前位置") {
                    location.requestLocation()
                    // 新位置返回前，不能把上一个地点当作当前位置保存。
                    if location.isRequesting {
                        coordinate = nil
                        if !hasEditedName { placeName = "" }
                    }
                }
                .disabled(location.isRequesting)
            }
            .font(.footnote)

            if let failure = location.failureText {
                Text(failure)
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
        } header: {
            Text("位置")
        } footer: {
            Text("可以拖动和缩放地图，轻点地图选择位置。")
        }
        .onAppear {
            guard !hasAppeared else { return }
            hasAppeared = true
            if let coordinate {
                center(on: coordinate)
            } else {
                location.requestLocation()
            }
        }
        .onChange(of: location.updateCount) {
            if let current = location.coordinate { movePin(to: current) }
        }
    }

    private func movePin(to point: Coordinate) {
        if point != coordinate, !hasEditedName { placeName = "" }
        coordinate = point
        withAnimation { center(on: point) }
    }

    private func center(on point: Coordinate) {
        cameraPosition = .region(MKCoordinateRegion(
            center: point.clCoordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)
        ))
    }

    private func fillPlaceName(for point: Coordinate) async {
        guard !hasEditedName, placeName.isEmpty else { return }
        let position = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let placemarks = try? await CLGeocoder().reverseGeocodeLocation(position, preferredLocale: Locale(identifier: "zh_CN"))
        guard !Task.isCancelled, coordinate == point, !hasEditedName, placeName.isEmpty,
              let placemark = placemarks?.first else { return }
        if let name = placemark.name, !name.isEmpty {
            placeName = name
        } else if let street = placemark.thoroughfare {
            placeName = street
        }
    }
}
