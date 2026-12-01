import SwiftUI

@main
struct UnivDashApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardWebView()
                .ignoresSafeArea()
                .onAppear {
                    // 与 Android 的 WAKE_LOCK 一致：车机大屏使用时保持亮屏
                    UIApplication.shared.isIdleTimerDisabled = true
                }
                .onDisappear {
                    UIApplication.shared.isIdleTimerDisabled = false
                }
        }
    }
}
