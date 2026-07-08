//
//  QuoteStore.swift
//  MyWord — Shared
//
//  App Group 컨테이너의 JSON 파일 기반 명언 저장소.
//  iOS 앱·위젯·워치 앱·워치 위젯이 동일한 코드를 사용한다.
//  (iOS 앱과 iOS 위젯은 같은 App Group 파일을 공유하고,
//   워치는 자체 App Group 파일 + WatchConnectivity 스냅숏 동기화로 정합성을 유지한다)
//

import Foundation
import Combine
#if canImport(WidgetKit)
import WidgetKit
#endif

/// 명언 저장소.
///
/// - 저장 위치: `group.com.datasign.myword` App Group 컨테이너의 `quotes.json`
///   (컨테이너 접근 실패 시 — 시뮬레이터 프로비저닝 미설정 등 — Documents 폴더로 폴백)
/// - 변경(persist) 시마다 WidgetCenter로 위젯 타임라인을 갱신한다.
/// - @Published 프로퍼티를 갱신하므로 메인 스레드에서 사용할 것.
final class QuoteStore: ObservableObject {

    // MARK: - 계약 상수 (모든 타깃 공용 — 변경 금지)

    /// App Group 식별자
    static let appGroupID = "group.com.datasign.myword"
    /// 저장 파일명
    static let storageFileName = "quotes.json"
    /// WatchConnectivity applicationContext / userInfo에서 스냅숏 Data를 담는 키
    static let snapshotContextKey = "quotesSnapshot"
    /// 워치 → 아이폰 즐겨찾기 토글 메시지 키 (값: 대상 Quote의 uuidString)
    static let toggleFavoriteMessageKey = "toggleFavorite"

    /// 프로세스 공용 싱글턴 (각 타깃의 진입점에서 이 인스턴스를 사용)
    static let shared = QuoteStore()

    // MARK: - 상태

    /// 전체 명언 (기본 내장 + 사용자 추가)
    @Published private(set) var quotes: [Quote] = []

    private let fileURL: URL

    // MARK: - 초기화

    /// - Parameter fileURL: 테스트용 저장 경로 주입. nil이면 App Group 컨테이너를 사용한다.
    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultFileURL()
        loadFromDisk()
        seedIfNeeded()
    }

    /// App Group 컨테이너의 저장 파일 URL. 접근 실패 시 Documents 폴백.
    static func defaultFileURL() -> URL {
        if let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return container.appendingPathComponent(storageFileName)
        }
        // 폴백: App Group 미설정 환경(테스트·시뮬레이터 초기 상태)에서도 동작하도록
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent(storageFileName)
    }

    // MARK: - CRUD

    /// 명언 추가 (사용자 명언 작성 시트에서 사용)
    func add(_ quote: Quote) {
        quotes.append(quote)
        persist()
    }

    /// 동일 id의 명언을 통째로 교체 (수정 시트에서 사용)
    func update(_ quote: Quote) {
        guard let index = quotes.firstIndex(where: { $0.id == quote.id }) else { return }
        quotes[index] = quote
        persist()
    }

    /// 명언 삭제
    func delete(_ quote: Quote) {
        delete(id: quote.id)
    }

    /// id로 명언 삭제
    func delete(id: UUID) {
        quotes.removeAll { $0.id == id }
        persist()
    }

    /// 즐겨찾기 토글
    func toggleFavorite(id: UUID) {
        guard let index = quotes.firstIndex(where: { $0.id == id }) else { return }
        quotes[index].isFavorite.toggle()
        persist()
    }

    /// 디스크에서 다시 읽기 (다른 프로세스가 파일을 갱신했을 수 있는 시점 —
    /// 예: 앱 foreground 복귀, 위젯 타임라인 생성 직전 — 에 호출)
    func reload() {
        loadFromDisk()
        seedIfNeeded()
    }

    // MARK: - 조회 헬퍼

    /// 즐겨찾기 명언 (최근 생성 순)
    var favorites: [Quote] {
        quotes.filter(\.isFavorite).sorted { $0.createdAt > $1.createdAt }
    }

    /// 사용자가 직접 추가한 명언 (최근 생성 순)
    var userQuotes: [Quote] {
        quotes.filter(\.isUserCreated).sorted { $0.createdAt > $1.createdAt }
    }

    /// 카테고리별 명언
    func quotes(in category: QuoteCategory) -> [Quote] {
        quotes.filter { $0.category == category }
    }

    /// "오늘의 명언" 순환 후보. 설정(내 명언 포함 여부)을 반영한다.
    /// 모든 표면(앱·위젯·워치)이 반드시 이 배열로 TodayQuote를 호출해야 문장이 일치한다.
    func rotationQuotes() -> [Quote] {
        SharedSettings.includeUserQuotesInRotation
            ? quotes
            : quotes.filter { !$0.isUserCreated }
    }

    /// 오늘의 명언 (편의 메서드)
    func todayQuote(for date: Date = Date()) -> Quote? {
        TodayQuote.quote(for: date, from: rotationQuotes())
    }

    // MARK: - 스냅숏 (워치 동기화용)

    /// 전체 명언 스냅숏을 JSON Data로 인코딩 (iOS 앱 → 워치 applicationContext 전송용)
    func snapshotData() throws -> Data {
        try Self.makeEncoder().encode(quotes)
    }

    /// 스냅숏 Data 디코딩
    static func decodeSnapshot(_ data: Data) throws -> [Quote] {
        try makeDecoder().decode([Quote].self, from: data)
    }

    /// 수신한 스냅숏으로 전체 교체 후 저장 (워치 쪽 수신부에서 사용).
    /// 아이폰이 데이터 원본(source of truth)이므로 통째로 덮어쓴다.
    /// - Returns: 적용 성공 여부
    @discardableResult
    func applySnapshot(_ data: Data) -> Bool {
        guard let decoded = try? Self.decodeSnapshot(data) else { return false }
        quotes = decoded
        persist()
        return true
    }

    // MARK: - 저장/로드

    private func loadFromDisk() {
        guard
            let data = try? Data(contentsOf: fileURL),
            let decoded = try? Self.makeDecoder().decode([Quote].self, from: data)
        else { return }
        quotes = decoded
    }

    /// 저장소가 비어 있으면 기본 명언을 시딩한다.
    /// 기본 명언은 고정 UUID라서 아이폰·워치가 각자 시딩해도 동일한 데이터가 된다.
    private func seedIfNeeded() {
        guard quotes.isEmpty else { return }
        quotes = DefaultQuotes.all
        persist()
    }

    private func persist() {
        do {
            let data = try Self.makeEncoder().encode(quotes)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // 저장 실패는 치명적이지 않음(메모리 상태는 유지). 디버그 로그만 남긴다.
            #if DEBUG
            print("QuoteStore persist 실패: \(error)")
            #endif
        }
        reloadWidgetTimelines()
    }

    /// 위젯(iOS)·컴플리케이션(watchOS) 타임라인 갱신
    private func reloadWidgetTimelines() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: - JSON 코더 (날짜 포맷 통일 — 저장 파일과 워치 스냅숏이 동일 포맷 사용)

    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

// MARK: - 공유 설정

/// App Group UserDefaults 기반 공유 설정.
/// 위젯도 읽어야 하는 설정만 여기에 둔다. (알림 시각 등 앱 전용 설정은 iOS 앱에서 관리)
enum SharedSettings {

    /// App Group suite. 접근 실패 시 standard 폴백.
    static var defaults: UserDefaults {
        UserDefaults(suiteName: QuoteStore.appGroupID) ?? .standard
    }

    private enum Key {
        static let includeUserQuotes = "includeUserQuotesInRotation"
    }

    /// "오늘의 명언" 순환에 사용자 명언을 포함할지 여부 (기본값 true)
    static var includeUserQuotesInRotation: Bool {
        get {
            // 저장된 값이 없으면 true (기본 on)
            if defaults.object(forKey: Key.includeUserQuotes) == nil { return true }
            return defaults.bool(forKey: Key.includeUserQuotes)
        }
        set {
            defaults.set(newValue, forKey: Key.includeUserQuotes)
        }
    }
}
