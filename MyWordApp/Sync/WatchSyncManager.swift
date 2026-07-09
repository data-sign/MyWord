//
//  WatchSyncManager.swift
//  MyWord — iOS 앱 (송신부)
//
//  WatchConnectivity 동기화 관리자.
//  - 앱 시작 시 WCSession 활성화
//  - QuoteStore 데이터 변경을 구독해 전체 명언 스냅숏을 updateApplicationContext로 전송
//    (마지막 값만 유지되는 채널이라 전체 스냅숏 전송에 적합 — 기술설계서 §3.3)
//  - 워치에서 온 즐겨찾기 토글 메시지를 수신해 QuoteStore에 반영
//    (반영 시 persist → $quotes 갱신 → 스냅숏 재전송으로 워치에 수렴)
//

import Foundation
import Combine
import WatchConnectivity

final class WatchSyncManager: NSObject {

    static let shared = WatchSyncManager()

    /// 동기화 대상 저장소 (start(with:)에서 주입)
    private var store: QuoteStore?

    /// 데이터 변경 구독
    private var quotesSubscription: AnyCancellable?

    private override init() {
        super.init()
    }

    // MARK: - 시작

    /// WCSession을 활성화하고 저장소 변경 구독을 시작한다. 앱 진입점에서 1회 호출.
    func start(with store: QuoteStore) {
        // 페어링된 워치가 없는 기기(iPad 등)에서는 동작하지 않는다
        guard WCSession.isSupported() else { return }

        self.store = store

        let session = WCSession.default
        session.delegate = self
        session.activate()

        // 데이터 변경 시마다 스냅숏 전송.
        // 연속 변경(스와이프 삭제 등)을 묶기 위해 짧게 디바운스한다.
        quotesSubscription = store.$quotes
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.sendSnapshot()
            }
    }

    // MARK: - 송신

    /// 전체 명언 스냅숏을 applicationContext로 전송한다.
    /// 워치가 꺼져 있어도 다음 연결 시 마지막 스냅숏이 전달된다.
    private func sendSnapshot() {
        guard let store else { return }

        let session = WCSession.default
        guard session.activationState == .activated else { return }

        do {
            let data = try store.snapshotData()
            try session.updateApplicationContext([QuoteStore.snapshotContextKey: data])
        } catch {
            // 전송 실패는 치명적이지 않다 — 다음 데이터 변경/활성화 시 재시도된다
            #if DEBUG
            print("WatchSyncManager 스냅숏 전송 실패: \(error)")
            #endif
        }
    }
}

// MARK: - WCSessionDelegate

extension WatchSyncManager: WCSessionDelegate {

    /// 활성화 완료 — 최초 1회 스냅숏을 밀어 넣는다 (워치 첫 설치 대비)
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated else { return }
        DispatchQueue.main.async { [weak self] in
            self?.sendSnapshot()
        }
    }

    /// (iOS 필수 구현) 워치 전환 등으로 세션이 비활성화되기 직전
    func sessionDidBecomeInactive(_ session: WCSession) {}

    /// (iOS 필수 구현) 세션 비활성화 완료 — 새 워치를 위해 재활성화
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    /// 워치 → 아이폰 메시지 수신 (즐겨찾기 토글 요청)
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard
            let idString = message[QuoteStore.toggleFavoriteMessageKey] as? String,
            let id = UUID(uuidString: idString)
        else { return }

        // QuoteStore는 메인 스레드 전용 — 토글하면 persist → 스냅숏 재전송으로 워치에 반영된다
        DispatchQueue.main.async { [weak self] in
            self?.store?.toggleFavorite(id: id)
        }
    }
}
