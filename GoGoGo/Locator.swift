//
//  Locator.swift
//  GoGoGo iOS 版 —— 取本机定位（GPS 原始坐标）
//
//  首次运行会弹权限框，需要你在 Info.plist 里加一行：
//  Privacy - Location When In Use Usage Description
//

import Foundation
import CoreLocation

final class Locator: NSObject, ObservableObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()

    /// 最近一次拿到的坐标（WGS84）
    @Published var last: Coord?
    /// 出错提示
    @Published var errorText: String?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func request() {
        errorText = nil
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .denied || status == .restricted {
            errorText = "定位权限被关闭：设置 → 隐私与安全性 → 定位服务 → 本应用"
            return
        }
        manager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        last = Coord(lng: loc.coordinate.longitude, lat: loc.coordinate.latitude)
        manager.stopUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorText = "定位失败：\(error.localizedDescription)"
    }
}
