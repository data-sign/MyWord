//
//  PhoneSyncManager.swift
//  MyWordWatch — WatchConnectivity 수신부
//
//  계약 (기술설계서 §3.3 — 키 상수는 QuoteStore에 정의):
//  - 수신: iPhone → Watch, updateApplicationContext 의
//    [QuoteStore.snapshotContextKey: Data] 페이로드를 디코딩해
//    QuoteStore.applySnapshot 으로 전체 교체한다.
//    applySnapshot 은 워치 App Group 컨테이너의 quotes.json 에 저장(persist)하고
//    WidgetCenter 로 컴플리케이션 타임라인까지 자동 갱신한다.
//  - 송신: Watch → iPhone, 즐겨찾기 토글 시 sendMessage 로
//    [QuoteStore.toggleFavoriteMessageKey: uuidString] 전달.
//
//  캐시 전략:
//  - 시작 시 캐시 로드는 QuoteStore 초기화가 담당한다 (파일 로드 → 비어 있으면
//    고정 UUID 기본 명언 시딩). 이 매니저는 "수신 → 캐시 교체"만 책임진다.
//  - 아이폰이 데이터 원본(source of truth)이므로 수신 스냅숏으로 통째로 덮어쓴다.
//

import Foundation
import WatchConnectivity

/// 워치 쪽 WatchConnectivity 관리자 (수신 + 즐겨찾기 토글 송신)
final class PhoneSyncManager: NSObject {

    static let shared = PhoneSyncManager()

    /// 스냅숏을 반영할 저장소 (start(with:)에서 주입)
    private var store: QuoteStore?

    private override init() {
        super.init()
    }

    /// WCSession 활성화. 앱 진입점(init)에서 1회 호출한다.
    func start(with store: QuoteStore) {
        self.store = store
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    // MARK: - 즐겨찾기 토글 (워치 → 아이폰)

    /// 워치에서 즐겨찾기를 토글한다.
    ///
    /// 1. 워치 로컬 캐시에 즉시 반영한다 (작은 화면에서 응답성이 우선).
    /// 2. 아이폰에 도달 가능하면 토글 메시지를 보낸다 — 아이폰이 자기 저장소를 토글한 뒤
    ///    스냅숏을 재전송하므로 최종 상태는 아이폰 기준으로 수렴한다.
    ///    (도달 불가·전송 실패 시에도 로컬 토글은 유지되고, 다음 스냅숏 수신 시 수렴)
    func toggleFavorite(id: UUID) {
        store?.toggleFavorite(id: id)

        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        session.sendMessage(
            [QuoteStore.toggleFavoriteMessageKey: id.uuidString],
            replyHandler: nil,
            errorHandler: { _ in
                // 전송 실패는 무시 — 로컬 상태는 유지되며 다음 스냅숏 수신 시 아이폰 상태로 수렴한다
            }
        )
    }
}

// MARK: - WCSessionDelegate

extension PhoneSyncManager: WCSessionDelegate {

    /// 활성화 완료 — 워치 앱이 꺼져 있는 동안 도착해 있던 마지막 applicationContext 를 반영한다.
    /// (applicationContext 채널은 "마지막 값만 유지"라 이 시점에 읽으면 최신 스냅숏이다)
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated else { return }
        applySnapshotIfPresent(in: session.receivedApplicationContext)
    }

    /// 아이폰이 updateApplicationContext 로 보낸 스냅숏 수신
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        applySnapshotIfPresent(in: applicationContext)
    }

    /// 방어적 처리 — 송신 측이 transferUserInfo 로 스냅숏을 보내는 경우도 동일 키 계약으로 수용한다.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        applySnapshotIfPresent(in: userInfo)
    }

    /// 페이로드에서 스냅숏 Data를 꺼내 저장소에 반영한다.
    /// QuoteStore 는 @Published 를 갱신하므로 반드시 메인 스레드에서 적용한다 (설계 계약).
    private func applySnapshotIfPresent(in payload: [String: Any]) {
        guard let data = payload[QuoteStore.snapshotContextKey] as? Data else { return }
        DispatchQueue.main.async { [weak self] in
            // applySnapshot: 디코딩 → 전체 교체 → 캐시 파일 저장 → 컴플리케이션 타임라인 갱신
            self?.store?.applySnapshot(data)
        }
    }
}
