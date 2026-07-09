//
//  NotificationManager.swift
//  MyWord — iOS 앱
//
//  일일 명언 알림 관리자.
//  - UNUserNotificationCenter 권한 요청
//  - 매일 지정 시각에 오늘의 명언을 알림으로 전달
//
//  예약 방식 (기술설계서 §3.4):
//  알림 본문 = 그날의 위젯/앱 문장이 되도록, 향후 7일치를
//  TodayQuote.quote(for:from:)로 각각 계산해 비반복 UNCalendarNotificationTrigger로
//  선예약한다. 앱 실행/foreground 복귀·설정 변경 시마다 재예약해 창을 밀어 간다.
//
//  알림 시각 설정은 iOS 앱 전용이므로 표준 UserDefaults에 저장한다. (공유 불필요)
//

import Foundation
import Combine
import UserNotifications

final class NotificationManager: ObservableObject {

    static let shared = NotificationManager()

    // MARK: - 저장 키 / 상수

    private enum Key {
        static let enabled = "dailyNotificationEnabled"
        static let hour = "dailyNotificationHour"
        static let minute = "dailyNotificationMinute"
    }

    /// 이 앱이 등록하는 알림 요청 식별자 접두사 (일자 시드가 뒤에 붙는다)
    private static let requestIdentifierPrefix = "com.datasign.myword.daily."

    /// 선예약 일수
    private static let scheduleWindowDays = 7

    /// 기본 알림 시각 — 오전 9시 (기획안 3.5)
    private static let defaultHour = 9
    private static let defaultMinute = 0

    // MARK: - 상태

    /// 알림 사용 여부
    @Published private(set) var isEnabled: Bool

    /// 알림 시각 (시·분만 의미 있음 — DatePicker 바인딩용 Date)
    @Published private(set) var fireTime: Date

    private let center = UNUserNotificationCenter.current()

    /// 데이터 변경 → 알림 재예약 구독 (QA 수정: 앱 사용 중 명언 추가/삭제 시에도
    /// 선예약된 알림 문장이 그날의 위젯/앱 문장과 일치하도록 유지한다)
    private var storeSubscription: AnyCancellable?
    /// 구독 중인 저장소 (재예약 시 사용)
    private weak var boundStore: QuoteStore?

    // MARK: - 초기화

    private init() {
        let defaults = UserDefaults.standard
        let hour = defaults.object(forKey: Key.hour) as? Int ?? Self.defaultHour
        let minute = defaults.object(forKey: Key.minute) as? Int ?? Self.defaultMinute
        isEnabled = defaults.bool(forKey: Key.enabled)
        fireTime = Calendar.current.date(
            bySettingHour: hour, minute: minute, second: 0, of: Date()
        ) ?? Date()
    }

    // MARK: - 설정 변경 (SettingsView에서 호출)

    /// 알림 on/off. 켜면 권한을 요청하고 허용 시 예약, 끄면 대기 중 알림을 모두 취소한다.
    func setEnabled(_ enabled: Bool, store: QuoteStore) {
        isEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Key.enabled)

        guard enabled else {
            cancelPendingNotifications()
            return
        }

        requestAuthorization { [weak self] granted in
            guard let self else { return }
            if granted {
                self.refreshSchedule(with: store)
            } else {
                // 권한 거부 — 토글을 되돌린다 (설정 앱에서 허용 후 다시 켤 수 있음)
                self.isEnabled = false
                UserDefaults.standard.set(false, forKey: Key.enabled)
            }
        }
    }

    /// 알림 시각 변경 후 즉시 재예약
    func setFireTime(_ date: Date, store: QuoteStore) {
        fireTime = date
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        UserDefaults.standard.set(components.hour ?? Self.defaultHour, forKey: Key.hour)
        UserDefaults.standard.set(components.minute ?? Self.defaultMinute, forKey: Key.minute)
        refreshSchedule(with: store)
    }

    // MARK: - 권한

    /// 알림 권한 요청. 완료 콜백은 메인 스레드에서 호출된다.
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    // MARK: - 예약

    /// 현재 설정·데이터 기준으로 향후 7일 알림을 재예약한다.
    /// 앱 foreground 복귀, 데이터·설정 변경 시 호출할 것.
    func refreshSchedule(with store: QuoteStore) {
        // 데이터 변경(명언 추가/수정/삭제) 시 자동 재예약 구독을 최초 1회 연결한다
        bindIfNeeded(to: store)

        guard isEnabled else { return }

        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }
            guard settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional else { return }
            // QuoteStore는 메인 스레드 전용이므로 메인에서 예약을 구성한다
            DispatchQueue.main.async {
                self.scheduleUpcomingNotifications(with: store)
            }
        }
    }

    /// 향후 7일치 알림을 새로 등록하고, 새 창에 포함되지 않는 지난 예약만 정리한다.
    ///
    /// QA 수정: 기존 구현은 비동기 cancel(getPendingNotificationRequests 콜백에서 제거) 직후
    /// 동기적으로 새 요청을 add 했다. 새 요청의 identifier(prefix+dateSeed)가 기존 pending과
    /// 겹치므로, 콜백이 add 이후에 실행되면 방금 등록한 알림까지 삭제되는 레이스가 있었다.
    /// → 새 요청 목록을 먼저 구성한 뒤, pending 조회 콜백 안에서
    ///   "새 목록에 없는 stale identifier 제거 → 새 요청 add(동일 identifier는 자동 교체)"
    ///   순서로 처리해 레이스를 제거한다.
    private func scheduleUpcomingNotifications(with store: QuoteStore) {
        // QuoteStore 접근이 필요한 요청 구성은 메인 스레드에서 끝낸다
        let requests = makeUpcomingRequests(with: store)
        let newIdentifiers = Set(requests.map(\.identifier))

        center.getPendingNotificationRequests { [weak self] pending in
            guard let self else { return }

            // 새 창에 포함되지 않는 이 앱의 지난 예약만 제거 (누적 방지)
            let staleIdentifiers = pending
                .map(\.identifier)
                .filter { $0.hasPrefix(Self.requestIdentifierPrefix) && !newIdentifiers.contains($0) }
            if !staleIdentifiers.isEmpty {
                self.center.removePendingNotificationRequests(withIdentifiers: staleIdentifiers)
            }

            // 동일 identifier의 기존 요청은 add 시 교체되므로 사전 제거가 필요 없다
            for request in requests {
                self.center.add(request) { error in
                    #if DEBUG
                    if let error {
                        print("알림 등록 실패(\(request.identifier)): \(error)")
                    }
                    #endif
                }
            }
        }
    }

    /// 향후 7일치 알림 요청 목록 구성 (메인 스레드에서 호출 — QuoteStore 계약)
    private func makeUpcomingRequests(with store: QuoteStore) -> [UNNotificationRequest] {
        let rotation = store.rotationQuotes()
        guard !rotation.isEmpty else { return [] }

        let calendar = Calendar.current
        let now = Date()
        let timeComponents = calendar.dateComponents([.hour, .minute], from: fireTime)
        let hour = timeComponents.hour ?? Self.defaultHour
        let minute = timeComponents.minute ?? Self.defaultMinute

        var requests: [UNNotificationRequest] = []

        for offset in 0..<Self.scheduleWindowDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }

            var fireComponents = calendar.dateComponents([.year, .month, .day], from: day)
            fireComponents.hour = hour
            fireComponents.minute = minute

            // 이미 지난 시각(보통 오늘)은 건너뛴다 — 즉시 발송 방지
            guard let fireDate = calendar.date(from: fireComponents), fireDate > now else { continue }

            // 그날의 오늘의 명언 — 앱/위젯/워치와 동일한 결정적 알고리즘
            guard let quote = TodayQuote.quote(for: day, from: rotation) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "오늘의 명언"
            content.body = "\u{201C}\(quote.text)\u{201D} — \(quote.source)"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: fireComponents, repeats: false)
            let identifier = Self.requestIdentifierPrefix + String(TodayQuote.dateSeed(for: day))
            requests.append(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        }

        return requests
    }

    // MARK: - 데이터 변경 구독

    /// 저장소 변경(명언 추가/수정/삭제/즐겨찾기) 시 알림을 자동 재예약한다.
    /// 사용자가 명언을 추가한 뒤 앱을 다시 열지 않아도 알림 문장이 그날의
    /// 위젯/앱 문장과 일치하도록 유지한다. (연속 변경은 디바운스로 묶는다)
    private func bindIfNeeded(to store: QuoteStore) {
        guard boundStore !== store else { return }
        boundStore = store
        storeSubscription = store.$quotes
            .dropFirst() // 구독 시점의 현재 값은 건너뛴다 (refreshSchedule이 이미 처리)
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, let store = self.boundStore else { return }
                self.refreshSchedule(with: store)
            }
    }

    /// 이 앱이 등록한 대기 중 일일 알림 제거
    private func cancelPendingNotifications() {
        center.getPendingNotificationRequests { [weak self] requests in
            guard let self else { return }
            let identifiers = requests
                .map(\.identifier)
                .filter { $0.hasPrefix(Self.requestIdentifierPrefix) }
            guard !identifiers.isEmpty else { return }
            self.center.removePendingNotificationRequests(withIdentifiers: identifiers)
        }
    }
}
