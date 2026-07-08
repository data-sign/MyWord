//
//  MyWordWidgetBundle.swift
//  MyWordWidget — iOS 홈/잠금 화면 위젯 익스텐션 진입점
//
//  WidgetKit 익스텐션의 @main. 현재는 "오늘의 명언" 위젯 하나만 제공하며,
//  이후 위젯이 추가되면 body에 나열한다.
//

import SwiftUI
import WidgetKit

@main
struct MyWordWidgetBundle: WidgetBundle {
    var body: some Widget {
        MyWordWidget()
    }
}
