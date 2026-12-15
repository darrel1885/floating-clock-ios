import SwiftUI
import AVFoundation

@main
struct FloatingClockApp: App {
    @StateObject private var settings = SettingsStore()
    @StateObject private var pipController = ClockPiPController()

    init() {
        Self.configureAudioSession()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(pipController)
                .preferredColorScheme(.dark)
        }
    }

    /// PiP 需要 playback 類別的音訊工作階段，懸浮視窗才能在背景持續運作，
    /// 且不會中斷使用者正在播放的音樂／影片聲音（本 App 不輸出任何聲音）。
    private static func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // 音訊工作階段設定失敗不應讓 App 閃退；PiP 仍可能運作，僅記錄即可。
            NSLog("AVAudioSession 設定失敗：\(error.localizedDescription)")
        }
    }
}
