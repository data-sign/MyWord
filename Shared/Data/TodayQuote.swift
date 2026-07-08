//
//  TodayQuote.swift
//  MyWord — Shared
//
//  "오늘의 명언" 결정적 선택 알고리즘.
//  앱·위젯·워치·워치 위젯이 같은 날짜에 반드시 같은 명언을 표시하도록,
//  실행마다 값이 달라지는 Swift 표준 hashValue 대신 직접 구현한 FNV-1a 안정 해시를 사용한다.
//

import Foundation

enum TodayQuote {

    /// 주어진 날짜의 "오늘의 명언"을 결정적으로 선택한다.
    ///
    /// 알고리즘:
    /// 1. 날짜를 현지 시간대 기준 YYYYMMDD 정수 시드로 변환
    /// 2. 후보 명언을 id(UUID 문자열) 오름차순으로 정렬 — 배열 순서 차이에 영향받지 않음
    /// 3. 시드 문자열의 FNV-1a 64비트 해시 % 후보 수 → 인덱스
    ///
    /// - Parameters:
    ///   - date: 기준 날짜 (보통 오늘)
    ///   - quotes: 후보 명언 배열 (순환 설정이 반영된 배열을 전달할 것 — `QuoteStore.rotationQuotes()`)
    /// - Returns: 선택된 명언. 후보가 비어 있으면 nil.
    static func quote(for date: Date, from quotes: [Quote]) -> Quote? {
        guard !quotes.isEmpty else { return nil }
        // id 기준 정렬로 모든 기기에서 동일한 후보 순서를 보장한다.
        // (기본 명언은 고정 UUID로 시딩되므로 첫 동기화 전에도 순서가 같다)
        let candidates = quotes.sorted { $0.id.uuidString < $1.id.uuidString }
        let seed = dateSeed(for: date)
        let hash = stableHash(String(seed))
        let index = Int(hash % UInt64(candidates.count))
        return candidates[index]
    }

    /// 날짜 → YYYYMMDD 정수 시드 (현지 시간대, 그레고리력 기준)
    static func dateSeed(for date: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.current
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 2026
        let month = components.month ?? 1
        let day = components.day ?? 1
        return year * 10_000 + month * 100 + day
    }

    /// FNV-1a 64비트 안정 해시.
    ///
    /// Swift의 `hashValue`/`Hasher`는 프로세스마다 시드가 달라 위젯·워치와 값이 어긋나므로
    /// 반드시 이 함수를 사용한다.
    static func stableHash(_ string: String) -> UInt64 {
        let fnvOffsetBasis: UInt64 = 0xcbf2_9ce4_8422_2325
        let fnvPrime: UInt64 = 0x0000_0100_0000_01b3
        var hash = fnvOffsetBasis
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* fnvPrime
        }
        return hash
    }

    /// 다음 날 자정(현지 시간대) — 위젯 타임라인 갱신 시각 계산용 헬퍼
    static func nextMidnight(after date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.current
        let startOfDay = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? date.addingTimeInterval(86_400)
    }
}
