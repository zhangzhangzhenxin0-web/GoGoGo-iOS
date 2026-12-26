//
//  ContentView.swift
//  GoGoGo iOS 版 —— 主界面
//
//  功能：地图选点（准星居中）、三种坐标一键复制、四向微调、收藏与历史、
//        本机定位、卫星图切换、输入坐标跳转。
//
//  注意：iOS 不允许第三方 App 修改系统定位。本 App 是「选点 + 取坐标」工具，
//        取到的坐标交给电脑端（爱思助手 / iAnyGo）或安卓端（影梭）去执行。
//

import SwiftUI
import MapKit
import UIKit

struct ContentView: View {

    // MARK: - 状态

    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 35.4164, longitude: 119.5266), // 日照
        span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
    )
    @StateObject private var store = PointStore()
    @StateObject private var locator = Locator()

    @State private var mapType: MKMapType = .standard
    @State private var toastText: String?

    @State private var showInput = false
    @State private var inputText = ""
    @State private var inputSys: CoordSys = .bd

    @State private var showList = false
    @State private var showHelp = false

    // MARK: - 派生坐标

    private var centerGcj: Coord { Coord(lng: region.center.longitude, lat: region.center.latitude) }
    private var centerWgs: Coord { CoordTransform.gcj2wgs(centerGcj) }
    private var centerBd: Coord { CoordTransform.gcj2bd(centerGcj) }

    // MARK: - 主题色

    private let accent = Color(red: 0.18, green: 0.88, blue: 0.69)
    private let panelBG = Color(red: 0.055, green: 0.078, blue: 0.10).opacity(0.94)

    // MARK: - 视图

    var body: some View {
        ZStack(alignment: .bottom) {

            Map(coordinateRegion: $region, interactionModes: [.pan, .zoom])
                .mapStyle(mapType == .hybrid ? MapStyle.imagery(elevation: .flat) : MapStyle.standard)
                .ignoresSafeArea()

            crosshair

            VStack {
                topBar
                Spacer()
            }

            HStack {
                Spacer()
                sideButtons
            }
            .padding(.trailing, 12)

            bottomPanel

            if let text = toastText {
                toastView(text)
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: locator.last) { value in
            guard let c = value else { return }
            let g = CoordTransform.wgs2gcj(c)
            withAnimation {
                region.center = CLLocationCoordinate2D(latitude: g.lat, longitude: g.lng)
            }
            if region.span.latitudeDelta > 0.01 {
                region.span = MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)
            }
        }
        .onChange(of: locator.errorText) { value in
            if let v = value { show(v) }
        }
        .sheet(isPresented: $showInput) { inputSheet }
        .sheet(isPresented: $showList) { listSheet }
        .sheet(isPresented: $showHelp) { helpSheet }
    }

    // MARK: - 准星

    private var crosshair: some View {
        ZStack {
            Rectangle().fill(Color.white.opacity(0.75)).frame(width: 34, height: 1)
            Rectangle().fill(Color.white.opacity(0.75)).frame(width: 1, height: 34)
            Circle()
                .stroke(accent, lineWidth: 2)
                .background(Circle().fill(Color.black.opacity(0.55)))
                .frame(width: 11, height: 11)
                .shadow(color: accent.opacity(0.8), radius: 5)
        }
    }

    // MARK: - 顶栏

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("选点助手")
                    .font(.system(size: 17, weight: .semibold))
                Text("iOS 版 · 取坐标后交给电脑端执行")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button {
                showHelp = true
            } label: {
                Text("怎么用")
                    .font(.system(size: 12))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.55))
                    .clipShape(Capsule())
            }
            .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: - 侧边按钮

    private var sideButtons: some View {
        VStack(spacing: 10) {
            sideButton("plus") { zoom(by: 0.5) }
            sideButton("minus") { zoom(by: 2.0) }
            sideButton("location") { locator.request() }
            Button {
                mapType = (mapType == .standard) ? .hybrid : .standard
                show(mapType == .hybrid ? "已切到卫星图" : "已切到标准图")
            } label: {
                Text(mapType == .hybrid ? "路" : "卫")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(mapType == .hybrid ? accent : .white)
                    .frame(width: 44, height: 44)
                    .background(Color.black.opacity(0.55))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func sideButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - 底部面板

    private var bottomPanel: some View {
        VStack(spacing: 9) {
            coordinateRow(sys: .gcj, value: centerGcj)
            coordinateRow(sys: .wgs, value: centerWgs)
            coordinateRow(sys: .bd, value: centerBd)

            HStack(spacing: 8) {
                Button {
                    store.addFavorite(centerBd)
                    show("已收藏：\(centerBd.text)")
                } label: {
                    Text("★ 收藏此点")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(accent)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    inputText = centerBd.text
                    inputSys = .bd
                    showInput = true
                } label: {
                    Text("输入坐标")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            HStack(spacing: 8) {
                arrowButton("chevron.left") { move(dx: -30, dy: 0) }
                arrowButton("chevron.up") { move(dx: 0, dy: 30) }
                arrowButton("chevron.down") { move(dx: 0, dy: -30) }
                arrowButton("chevron.right") { move(dx: 30, dy: 0) }

                Button {
                    showList = true
                } label: {
                    Text("收藏 \(store.favorites.count) · 最近 \(store.history.count)")
                        .font(.system(size: 12))
                        .foregroundColor(accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(accent.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(12)
        .background(panelBG)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private func coordinateRow(sys: CoordSys, value: Coord) -> some View {
        Button {
            UIPasteboard.general.string = value.text
            show("已复制 \(sys.short)：\(value.text)")
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sys.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                    Text(sys.short)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .frame(width: 82, alignment: .leading)

                Text(value.text)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text("复制")
                    .font(.system(size: 11))
                    .foregroundColor(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(accent.opacity(0.45), lineWidth: 1)
                    )
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 11))
        }
    }

    private func arrowButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 40, height: 36)
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    // MARK: - 输入坐标

    private var inputSheet: some View {
        NavigationView {
            Form {
                Section(header: Text("坐标（经度,纬度）")) {
                    TextField("119.5266,35.4164", text: $inputText)
                        .keyboardType(.numbersAndPunctuation)
                        .font(.system(size: 15, design: .monospaced))
                }
                Section(header: Text("坐标系")) {
                    Picker("坐标系", selection: $inputSys) {
                        ForEach(CoordSys.allCases) { s in
                            Text("\(s.title)（\(s.short)）").tag(s)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section {
                    Button("跳到这个位置") { jump() }
                        .foregroundColor(accent)
                }
            }
            .navigationTitle("输入坐标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showInput = false }
                }
            }
        }
    }

    // MARK: - 收藏 / 历史

    private var listSheet: some View {
        NavigationView {
            List {
                if !store.favorites.isEmpty {
                    Section(header: Text("收藏")) {
                        ForEach(store.favorites) { p in
                            savedRow(p)
                        }
                        .onDelete { idx in
                            let ids = idx.map { store.favorites[$0].id }
                            ids.forEach { store.removeFavorite(id: $0) }
                        }
                    }
                }
                if !store.history.isEmpty {
                    Section(header: Text("最近")) {
                        ForEach(store.history) { p in
                            savedRow(p)
                        }
                        .onDelete { idx in
                            let ids = idx.map { store.history[$0].id }
                            ids.forEach { store.removeHistory(id: $0) }
                        }
                    }
                }
                if store.favorites.isEmpty && store.history.isEmpty {
                    Text("还没有记录。把准星对准目标点，点「★ 收藏此点」。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("我的点位")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showList = false }
                }
            }
        }
    }

    private func savedRow(_ p: SavedPoint) -> some View {
        Button {
            let g = CoordTransform.bd2gcj(p.bd)
            withAnimation {
                region.center = CLLocationCoordinate2D(latitude: g.lat, longitude: g.lng)
            }
            showList = false
            show("已跳到 \(p.bd.text)")
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("BD09 \(p.bd.text)")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.primary)
                    Text(p.timeText)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button {
                    UIPasteboard.general.string = p.bd.text
                    show("已复制")
                } label: {
                    Image(systemName: "doc.on.doc")
                        .foregroundColor(accent)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - 使用说明

    private var helpSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("这个 App 能做什么、不能做什么")
                        .font(.system(size: 16, weight: .semibold))

                    Text("iOS 系统不向第三方 App 开放「修改系统定位」的能力，所以本 App 负责把位置选准、把坐标取出来，真正执行要交给电脑。这不是功能缺失，而是苹果的限制。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)

                    stepBlock(title: "① 选点", body: "拖动地图，让中间的准星对准你要的位置。也可以用「输入坐标」直接跳转。")
                    stepBlock(title: "② 取坐标", body: "点「百度 / 影梭 BD09」那一行复制。安卓的影梭和电脑端的爱思助手都用这套坐标。")
                    stepBlock(title: "③ 执行", body: "iPhone 用数据线连电脑，在爱思助手「工具箱 → 虚拟定位」或 iAnyGo 里粘贴坐标，点修改。安卓端则直接在影梭里粘贴启动。")
                    stepBlock(title: "④ 恢复", body: "改完的位置重启手机即恢复；电脑端也有「还原真实定位」按钮。")

                    Text("坐标系对不上时会偏几百米：高德/腾讯 = GCJ02，GPS 芯片 = WGS84，百度系 = BD09。位置偏了就换一个坐标系再试。")
                        .font(.system(size: 12))
                        .foregroundColor(Color.orange.opacity(0.9))
                        .padding(12)
                        .background(Color.orange.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding(18)
            }
            .navigationTitle("怎么用")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("知道了") { showHelp = false }
                }
            }
        }
    }

    private func stepBlock(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(accent)
            Text(body)
                .font(.system(size: 12.5))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - toast

    private func toastView(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundColor(.white)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.85))
            .clipShape(Capsule())
            .padding(.bottom, 300)
            .transition(.opacity)
    }

    private func show(_ text: String) {
        withAnimation { toastText = text }
        let captured = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            if toastText == captured {
                withAnimation { toastText = nil }
            }
        }
    }

    // MARK: - 操作

    private func zoom(by factor: Double) {
        withAnimation {
            region.span = MKCoordinateSpan(
                latitudeDelta: min(max(region.span.latitudeDelta * factor, 0.0005), 60),
                longitudeDelta: min(max(region.span.longitudeDelta * factor, 0.0005), 60)
            )
        }
    }

    /// 按米微调中心点
    private func move(dx: Double, dy: Double) {
        let latDelta = dy / 111_320.0
        let lngDelta = dx / (111_320.0 * max(cos(region.center.latitude * .pi / 180), 0.1))
        withAnimation {
            region.center = CLLocationCoordinate2D(
                latitude: region.center.latitude + latDelta,
                longitude: region.center.longitude + lngDelta
            )
        }
    }

    private func jump() {
        let raw = inputText.replacingOccurrences(of: "，", with: ",")
        let parts = raw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count >= 2,
              let lng = Double(parts[0]),
              let lat = Double(parts[1]) else {
            show("请按「经度,纬度」格式输入")
            return
        }
        let g = CoordTransform.convert(Coord(lng: lng, lat: lat), from: inputSys, to: .gcj)
        withAnimation {
            region.center = CLLocationCoordinate2D(latitude: g.lat, longitude: g.lng)
            region.span = MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)
        }
        store.addHistory(CoordTransform.gcj2bd(g))
        showInput = false
        show("已跳转")
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
