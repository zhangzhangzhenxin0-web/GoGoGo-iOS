//
//  Coord.swift
//  GoGoGo iOS 版 —— 坐标系与转换
//
//  说明：高德/腾讯用 GCJ02，GPS 芯片原始输出 WGS84，百度系（含影梭）用 BD09。
//  三者互相差几百米，贴错坐标会出现「改成功了但偏一条街」。
//

import Foundation

/// 经纬度点
struct Coord: Codable, Hashable {
    var lng: Double
    var lat: Double

    var text: String { String(format: "%.6f, %.6f", lng, lat) }
}

/// 坐标系类型
enum CoordSys: String, CaseIterable, Identifiable {
    case gcj = "GCJ02"
    case wgs = "WGS84"
    case bd  = "BD09"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gcj: return "高德 / 腾讯"
        case .wgs: return "GPS 原始"
        case .bd:  return "百度 / 影梭"
        }
    }

    var short: String {
        switch self {
        case .gcj: return "GCJ02"
        case .wgs: return "WGS84"
        case .bd:  return "BD09"
        }
    }
}

/// 中国范围外的坐标不做偏移
enum CoordTransform {

    private static let a  = 6378245.0
    private static let ee = 0.00669342162296594323
    private static let xPi = Double.pi * 3000.0 / 180.0

    static func outOfChina(_ c: Coord) -> Bool {
        return c.lng < 72.004 || c.lng > 137.8347 || c.lat < 0.8293 || c.lat > 55.8271
    }

    private static func transformLat(_ x: Double, _ y: Double) -> Double {
        var ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y + 0.2 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * Double.pi) + 20.0 * sin(2.0 * x * Double.pi)) * 2.0 / 3.0
        ret += (20.0 * sin(y * Double.pi) + 40.0 * sin(y / 3.0 * Double.pi)) * 2.0 / 3.0
        ret += (160.0 * sin(y / 12.0 * Double.pi) + 320.0 * sin(y * Double.pi / 30.0)) * 2.0 / 3.0
        return ret
    }

    private static func transformLng(_ x: Double, _ y: Double) -> Double {
        var ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y + 0.1 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * Double.pi) + 20.0 * sin(2.0 * x * Double.pi)) * 2.0 / 3.0
        ret += (20.0 * sin(x * Double.pi) + 40.0 * sin(x / 3.0 * Double.pi)) * 2.0 / 3.0
        ret += (150.0 * sin(x / 12.0 * Double.pi) + 300.0 * sin(x / 30.0 * Double.pi)) * 2.0 / 3.0
        return ret
    }

    /// WGS84 → GCJ02
    static func wgs2gcj(_ c: Coord) -> Coord {
        if outOfChina(c) { return c }
        var dLat = transformLat(c.lng - 105.0, c.lat - 35.0)
        var dLng = transformLng(c.lng - 105.0, c.lat - 35.0)
        let radLat = c.lat / 180.0 * Double.pi
        var magic = sin(radLat)
        magic = 1 - ee * magic * magic
        let sqrtMagic = sqrt(magic)
        dLat = (dLat * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * Double.pi)
        dLng = (dLng * 180.0) / (a / sqrtMagic * cos(radLat) * Double.pi)
        return Coord(lng: c.lng + dLng, lat: c.lat + dLat)
    }

    /// GCJ02 → WGS84（迭代逼近）
    static func gcj2wgs(_ c: Coord) -> Coord {
        if outOfChina(c) { return c }
        var w = c
        for _ in 0..<6 {
            let g = wgs2gcj(w)
            w.lng += c.lng - g.lng
            w.lat += c.lat - g.lat
        }
        return w
    }

    /// GCJ02 → BD09
    static func gcj2bd(_ c: Coord) -> Coord {
        let z = sqrt(c.lng * c.lng + c.lat * c.lat) + 0.00002 * sin(c.lat * xPi)
        let t = atan2(c.lat, c.lng) + 0.000003 * cos(c.lng * xPi)
        return Coord(lng: z * cos(t) + 0.0065, lat: z * sin(t) + 0.006)
    }

    /// BD09 → GCJ02
    static func bd2gcj(_ c: Coord) -> Coord {
        let x = c.lng - 0.0065
        let y = c.lat - 0.006
        let z = sqrt(x * x + y * y) - 0.00002 * sin(y * xPi)
        let t = atan2(y, x) - 0.000003 * cos(x * xPi)
        return Coord(lng: z * cos(t), lat: z * sin(t))
    }

    /// 任意两种坐标系互转
    static func convert(_ c: Coord, from: CoordSys, to: CoordSys) -> Coord {
        if from == to { return c }
        // 先统一成 GCJ02
        let g: Coord
        switch from {
        case .gcj: g = c
        case .wgs: g = wgs2gcj(c)
        case .bd:  g = bd2gcj(c)
        }
        switch to {
        case .gcj: return g
        case .wgs: return gcj2wgs(g)
        case .bd:  return gcj2bd(g)
        }
    }
}
