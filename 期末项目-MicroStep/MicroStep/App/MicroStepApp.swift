import SwiftUI

@main
struct MicroStepApp: App {
    @StateObject private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(environment)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var environment: AppEnvironment

    var body: some View {
        ZStack {
            TabView {
                TodayView()
                    .tabItem { Label("今日", systemImage: "sun.max.fill") }
                WeeklyView()
                    .tabItem { Label("周报", systemImage: "chart.bar.xaxis") }
                ProfileView()
                    .tabItem { Label("我的", systemImage: "person.crop.circle") }
            }
            .tint(Theme.mint)

            // 放在最外层，保证盖住 TabView 与导航栏；不加动画，切换完成状态时立即出现。
            if environment.showCompletionCelebration {
                CelebrationView {
                    environment.dismissCelebration()
                }
                .zIndex(10)
            }
        }
    }
}
