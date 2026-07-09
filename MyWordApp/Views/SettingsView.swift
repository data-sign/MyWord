//
//  SettingsView.swift
//  MyWord — iOS 앱
//
//  "설정" 탭.
//  - 일일 알림 on/off + 시각 DatePicker (변경 시 즉시 재예약)
//  - "내 명언을 오늘의 명언 순환에 포함" 토글 (App Group 공유 설정 — 위젯도 읽음)
//  - 앱 정보
//

import SwiftUI
import WidgetKit

struct SettingsView: View {

    @EnvironmentObject private var store: QuoteStore
    @EnvironmentObject private var notificationManager: NotificationManager

    /// 공유 설정의 로컬 미러 (토글 바인딩용)
    @State private var includeUserQuotes = SharedSettings.includeUserQuotesInRotation

    var body: some View {
        NavigationStack {
            Form {
                notificationSection
                rotationSection
                aboutSection
            }
            .scrollContentBackground(.hidden)
            .background(DesignSystem.paper.ignoresSafeArea())
            .navigationTitle("설정")
        }
    }

    // MARK: - 섹션

    /// 일일 알림 설정
    private var notificationSection: some View {
        Section {
            Toggle("매일 알림 받기", isOn: notificationEnabledBinding)

            if notificationManager.isEnabled {
                DatePicker(
                    "알림 시각",
                    selection: fireTimeBinding,
                    displayedComponents: .hourAndMinute
                )
            }
        } header: {
            Text("일일 알림")
        } footer: {
            Text("매일 지정한 시각에 오늘의 명언을 알림으로 보내 드립니다.")
        }
    }

    /// 오늘의 명언 순환 설정
    private var rotationSection: some View {
        Section {
            Toggle("내 명언을 오늘의 명언 순환에 포함", isOn: $includeUserQuotes)
                .onChange(of: includeUserQuotes) { _, newValue in
                    applyRotationSetting(newValue)
                }
        } header: {
            Text("오늘의 명언")
        } footer: {
            Text("끄면 기본 제공 명언만 오늘의 명언·위젯·알림에 사용됩니다.")
        }
    }

    /// 앱 정보
    private var aboutSection: some View {
        Section {
            LabeledContent("이름", value: "MyWord")
            LabeledContent("버전", value: appVersion)
            LabeledContent("디자인", value: "조용한 서재")
        } header: {
            Text("앱 정보")
        } footer: {
            Text("하루 한 문장, 마음에 남는 명언을 만나 보세요.")
        }
    }

    // MARK: - 바인딩

    /// 알림 on/off — 켜면 권한 요청 후 예약, 끄면 예약 취소
    private var notificationEnabledBinding: Binding<Bool> {
        Binding(
            get: { notificationManager.isEnabled },
            set: { notificationManager.setEnabled($0, store: store) }
        )
    }

    /// 알림 시각 — 변경 즉시 재예약
    private var fireTimeBinding: Binding<Date> {
        Binding(
            get: { notificationManager.fireTime },
            set: { notificationManager.setFireTime($0, store: store) }
        )
    }

    // MARK: - 동작

    /// 순환 설정 반영.
    /// QuoteStore.persist가 실행되지 않는 경로이므로 위젯 타임라인을 수동 갱신하고,
    /// 알림 문장 정합성을 위해 알림도 재예약한다. (기술설계서 §3.5)
    private func applyRotationSetting(_ newValue: Bool) {
        SharedSettings.includeUserQuotesInRotation = newValue
        // 오늘 탭 등 rotationQuotes를 쓰는 화면 즉시 갱신
        store.objectWillChange.send()
        WidgetCenter.shared.reloadAllTimelines()
        notificationManager.refreshSchedule(with: store)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
}

#Preview("설정 탭") {
    SettingsView()
        .environmentObject(QuoteStore.shared)
        .environmentObject(NotificationManager.shared)
}
