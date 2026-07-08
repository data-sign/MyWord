//
//  QuoteCategory.swift
//  MyWord — Shared
//
//  명언 카테고리 정의. 모든 타깃(iOS 앱·위젯·워치·워치 위젯)이 공유한다.
//

import SwiftUI

/// 명언 카테고리 (영화 · 책 · 유명인사 · 드라마 · 시)
///
/// - rawValue는 JSON 저장 포맷에 그대로 쓰이므로 절대 변경하지 않는다.
/// - 표시명·컬러·SF Symbol을 함께 제공해 모든 표면에서 동일한 시각 언어를 유지한다.
enum QuoteCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case movie   // 영화
    case book    // 책
    case figure  // 유명인사
    case drama   // 드라마
    case poem    // 시

    var id: String { rawValue }

    /// 한국어 표시명
    var displayName: String {
        switch self {
        case .movie:  return "영화"
        case .book:   return "책"
        case .figure: return "유명인사"
        case .drama:  return "드라마"
        case .poem:   return "시"
        }
    }

    /// 카테고리 상징 SF Symbol 이름 (iOS 17 / watchOS 10 에서 모두 지원되는 심볼만 사용)
    var symbolName: String {
        switch self {
        case .movie:  return "film"
        case .book:   return "book.closed"
        case .figure: return "person.bust"
        case .drama:  return "tv"
        case .poem:   return "leaf"
        }
    }

    /// 카테고리 뮤트 톤 컬러 (라이트/다크 모드 자동 대응) — 실제 값은 DesignSystem에서 관리
    var color: Color {
        DesignSystem.color(for: self)
    }
}
