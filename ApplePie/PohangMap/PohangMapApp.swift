//
//  PohangMapApp.swift
//  앱의 진입점.
//

import SwiftUI
import SwiftData

@main
struct PohangMapApp: App {

    var body: some Scene {
        WindowGroup {
            MapScreen()
        }
        // 여기서 SwiftData 저장소를 만들어 앱 전체에 꽂는다.
        // 이 한 줄이 있어야 하위 뷰의 @Query와 @Environment(\.modelContext)가 동작한다.
        //
        // ⚠️ 여기 나열한 세 타입의 프로퍼티를 하나라도 추가/삭제/변경하면
        //    기존에 저장된 스키마와 맞지 않아 실행 시 크래시한다.
        //    개발 중 해결법: 시뮬레이터에서 앱을 삭제하고 다시 실행.
        //    (ADR-002의 "감수한 단점 2")
        .modelContainer(for: [UserProfile.self, ProfileCard.self, VisitRecord.self])
    }
}
