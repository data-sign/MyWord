//
//  MyWordApp.swift
//  MyWord — iOS 앱
//
//  앱 진입점.
//  - QuoteStore(공유 저장소)를 environmentObject로 주입
//  - 5개 탭(오늘 / 카테고리 / 나의 명언 / 즐겨찾기 / 설정) 구성
//  - 하루 첫 실행 시 오늘의 명언 팝업 카드 표시
//  - foreground 복귀 시 저장소 리로드 + 알림 재예약
//

import SwiftUI

@main
struct MyWordApp: App {

    /// 공유 저장소 싱글턴 (앱·위젯·워치가 같은 계약을 사용)
    @StateObject private var store = QuoteStore.shared
    /// 일일 알림 관리자
    @StateObject private var notificationManager = NotificationManager.shared

    @Environment(\.scenePhase) private var scenePhase

    init() {
        // WCSession 활성화 + 데이터 변경 감지 → 워치로 스냅숏 전송
        WatchSyncManager.shared.start(with: QuoteStore.shared)
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .environmentObject(notificationManager)
                .tint(DesignSystem.ink)
                .onChange(of: scenePhase) { _, newPhase in
                    guard newPhase == .active else { return }
                    // 위젯 등 다른 프로세스가 파일을 갱신했을 수 있으므로 다시 읽는다
                    store.reload()
                    // 오늘 기준으로 향후 7일 알림을 재예약 (문장 정합성 유지)
                    notificationManager.refreshSchedule(with: store)
                }
        }
    }
}

/// 5개 탭 루트 + 하루 1회 인앱 팝업 오버레이
struct RootTabView: View {

    @EnvironmentObject private var store: QuoteStore

    /// 팝업으로 보여줄 오늘의 명언 (nil이면 팝업 없음)
    @State private var popupQuote: Quote?

    var body: some View {
        ZStack {
            TabView {
                TodayView()
                    .tabItem { Label("오늘", systemImage: "sun.max") }

                CategoriesView()
                    .tabItem { Label("카테고리", systemImage: "square.grid.2x2") }

                MyQuotesView()
                    .tabItem { Label("나의 명언", systemImage: "square.and.pencil") }

                FavoritesView()
                    .tabItem { Label("즐겨찾기", systemImage: "heart") }

                SettingsView()
                    .tabItem { Label("설정", systemImage: "gearshape") }
            }

            // 하루 첫 진입 시 감성 팝업 카드
            if let quote = popupQuote {
                QuotePopupView(quote: quote) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        popupQuote = nil
                    }
                }
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .onAppear(perform: presentDailyPopupIfNeeded)
    }

    /// 오늘 아직 팝업을 보여주지 않았다면 오늘의 명언 팝업을 띄운다.
    private func presentDailyPopupIfNeeded() {
        guard DailyPopupTracker.shouldShowPopup(for: Date()),
              let quote = store.todayQuote() else { return }
        DailyPopupTracker.markShown(for: Date())
        // 페이드 인 — 과한 애니메이션 없이 조용히 나타난다
        withAnimation(.easeInOut(duration: 0.25)) {
            popupQuote = quote
        }
    }
}

#Preview("루트 탭") {
    RootTabView()
        .environmentObject(QuoteStore.shared)
        .environmentObject(NotificationManager.shared)
}
