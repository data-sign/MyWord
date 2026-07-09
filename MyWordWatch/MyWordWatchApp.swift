//
//  MyWordWatchApp.swift
//  MyWordWatch — watchOS 앱 진입점
//
//  구성 (기술설계서 §1·§3.3):
//  - QuoteStore.shared: watchOS 측 App Group(group.com.datasign.myword) 컨테이너의
//    quotes.json 을 로컬 캐시로 사용한다. 시작 시 QuoteStore 초기화 과정에서 캐시가 로드되고,
//    캐시가 비어 있으면 고정 UUID 기본 명언(DefaultQuotes)이 시딩되므로
//    첫 WatchConnectivity 동기화 이전에도 아이폰과 동일한 "오늘의 명언"이 보장된다.
//  - PhoneSyncManager: WCSession 수신부. 아이폰이 보낸 applicationContext 스냅숏을
//    QuoteStore.applySnapshot 으로 반영한다 (저장 + 컴플리케이션 갱신 자동).
//  - 화면: 세로 페이지 TabView — 오늘의 명언 / 즐겨찾기 목록.
//

import SwiftUI

@main
struct MyWordWatchApp: App {

    /// 공유 저장소 싱글턴 (워치 로컬 캐시 — 아이폰 스냅숏으로 통째로 교체된다)
    @StateObject private var store = QuoteStore.shared

    @Environment(\.scenePhase) private var scenePhase

    init() {
        // WCSession 활성화 + 스냅숏 수신 대기
        PhoneSyncManager.shared.start(with: QuoteStore.shared)
    }

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environmentObject(store)
                .onChange(of: scenePhase) { _, newPhase in
                    guard newPhase == .active else { return }
                    // 컴플리케이션 익스텐션 등 다른 프로세스가 파일을 만졌을 가능성은 낮지만,
                    // foreground 복귀 시 캐시를 다시 읽어 최신 상태를 보장한다.
                    store.reload()
                }
        }
    }
}

/// 워치 루트 — 세로 페이지 탭 (watchOS 10 스타일)
struct WatchRootView: View {

    var body: some View {
        TabView {
            TodayView()
            FavoritesListView()
        }
        .tabViewStyle(.verticalPage)
    }
}

#Preview("워치 루트") {
    WatchRootView()
        .environmentObject(QuoteStore.shared)
}
