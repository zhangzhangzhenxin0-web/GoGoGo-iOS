//
//  Store.swift
//  GoGoGo iOS 版 —— 收藏与历史（存在本机 UserDefaults）
//

import Foundation

struct SavedPoint: Codable, Identifiable, Hashable {
    var id = UUID()
    /// 统一按 BD09 保存，跟影梭保持一致
    var lng: Double
    var lat: Double
    var time = Date()

    var bd: Coord { Coord(lng: lng, lat: lat) }

    var timeText: String {
        let fmt = DateFormatter()
        let delta = Date().timeIntervalSince(time)
        if delta < 60 { return "刚刚" }
        if delta < 3600 { return "\(Int(delta / 60)) 分钟前" }
        if delta < 86400 { return "\(Int(delta / 3600)) 小时前" }
        fmt.dateFormat = "M/d HH:mm"
        return fmt.string(from: time)
    }
}

final class PointStore: ObservableObject {

    @Published var favorites: [SavedPoint] = []
    @Published var history: [SavedPoint] = []

    private let favKey = "gogogo.favs.v1"
    private let hisKey = "gogogo.his.v1"

    init() {
        favorites = load(favKey)
        history = load(hisKey)
    }

    private func load(_ key: String) -> [SavedPoint] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([SavedPoint].self, from: data)) ?? []
    }

    private func persist(_ list: [SavedPoint], _ key: String) {
        guard let data = try? JSONEncoder().encode(list) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    /// 收藏当前点（传 BD09）
    func addFavorite(_ bd: Coord) {
        var list = favorites
        list.insert(SavedPoint(lng: bd.lng, lat: bd.lat), at: 0)
        if list.count > 100 { list.removeLast(list.count - 100) }
        favorites = list
        persist(list, favKey)
        addHistory(bd)
    }

    func addHistory(_ bd: Coord) {
        if let top = history.first,
           abs(top.lng - bd.lng) < 1e-6, abs(top.lat - bd.lat) < 1e-6 {
            return
        }
        var list = history
        list.insert(SavedPoint(lng: bd.lng, lat: bd.lat), at: 0)
        if list.count > 50 { list.removeLast(list.count - 50) }
        history = list
        persist(list, hisKey)
    }

    func removeFavorite(id: UUID) {
        favorites = favorites.filter { $0.id != id }
        persist(favorites, favKey)
    }

    func removeHistory(id: UUID) {
        history = history.filter { $0.id != id }
        persist(history, hisKey)
    }

    func clearAll() {
        favorites = []
        history = []
        persist([], favKey)
        persist([], hisKey)
    }
}
