//
//  QuotePopupView.swift
//  MyWord — iOS 앱
//
//  하루 첫 실행 시 표시하는 감성 인앱 팝업 카드.
//  어두운 배경 위에 오늘의 명언 카드가 조용히 페이드 인 된다.
//  마지막 표시 날짜는 App Group UserDefaults에 기록해 하루 1회만 노출한다.
//

import SwiftUI

/// 오늘의 명언 인앱 팝업 카드
struct QuotePopupView: View {

    let quote: Quote
    /// 닫기 동작 (호출 측에서 페이드 아웃과 함께 팝업을 제거한다)
    let onDismiss: () -> Void

    /// 내부 페이드 인 상태
    @State private var isVisible = false

    var body: some View {
        ZStack {
            // 딤 배경 — 탭하면 닫힌다
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)

            // 팝업 카드 본체
            VStack(spacing: DesignSystem.Spacing.large) {
                VStack(spacing: DesignSystem.Spacing.xSmall) {
                    Text(Date().formatted(
                        .dateTime.locale(Locale(identifier: "ko_KR"))
                            .year().month(.wide).day().weekday(.wide)))
                        .font(.caption)
                        .foregroundStyle(DesignSystem.inkSecondary)
                    Text("오늘의 명언")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(DesignSystem.ink)
                }

                QuoteCardView(quote: quote)

                Button(action: onDismiss) {
                    Text("닫기")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(DesignSystem.inkSecondary)
                        .padding(.vertical, DesignSystem.Spacing.small)
                        .padding(.horizontal, DesignSystem.Spacing.xLarge)
                        .background(
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.chip, style: .continuous)
                                .strokeBorder(DesignSystem.divider, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(DesignSystem.Spacing.large)
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous)
                    .fill(DesignSystem.paper)
            )
            .padding(.horizontal, DesignSystem.Spacing.large)
            .opacity(isVisible ? 1 : 0)
        }
        .onAppear {
            // 조용한 페이드 인 — 과한 애니메이션 배제
            withAnimation(.easeInOut(duration: 0.25)) {
                isVisible = true
            }
        }
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: - 하루 1회 노출 기록

/// 인앱 팝업의 마지막 표시 날짜 기록.
/// App Group UserDefaults(`SharedSettings.defaults`)에 YYYYMMDD 정수 시드로 저장한다.
enum DailyPopupTracker {

    /// 저장 키
    private static let lastShownSeedKey = "dailyPopupLastShownSeed"

    /// 오늘 팝업을 보여줘야 하는지 여부 (아직 오늘 표시하지 않았으면 true)
    static func shouldShowPopup(for date: Date) -> Bool {
        SharedSettings.defaults.integer(forKey: lastShownSeedKey) != TodayQuote.dateSeed(for: date)
    }

    /// 오늘 팝업을 표시했음을 기록
    static func markShown(for date: Date) {
        SharedSettings.defaults.set(TodayQuote.dateSeed(for: date), forKey: lastShownSeedKey)
    }
}

#Preview("일일 팝업") {
    QuotePopupView(quote: DefaultQuotes.book[0]) {}
}
