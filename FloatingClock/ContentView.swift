import SwiftUI
import AVFoundation

struct ContentView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var pipController: ClockPiPController

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                bigClock
                previewStrip
                pipButton
                settingsSection
                hintText
            }
            .padding(24)
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            pipController.styleProvider = { [weak settings] in
                settings?.snapshot ?? ClockStyle(use24Hour: true, showSeconds: true, accent: .cyan)
            }
        }
        .alert(
            "提示",
            isPresented: Binding(
                get: { pipController.errorMessage != nil },
                set: { if !$0 { pipController.errorMessage = nil } }
            )
        ) {
            Button("好", role: .cancel) { pipController.errorMessage = nil }
        } message: {
            Text(pipController.errorMessage ?? "")
        }
    }

    // MARK: - 大時鐘

    private var bigClock: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            let parts = TimeParts(date: context.date, style: settings.snapshot)
            VStack(spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(parts.hourMinute)
                        .font(.system(size: 76, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.white)
                    if let seconds = parts.seconds {
                        Text(":\(seconds)")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(settings.accent.color)
                    }
                    if let period = parts.period {
                        Text(period)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.gray)
                            .padding(.leading, 6)
                    }
                }
                Text(dateText(for: context.date))
                    .font(.system(size: 17))
                    .foregroundColor(.gray)
            }
        }
        .padding(.top, 24)
    }

    private func dateText(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_TW")
        formatter.dateFormat = "yyyy年M月d日 EEEE"
        return formatter.string(from: date)
    }

    // MARK: - 10:1 預覽條（同時是 PiP 內容來源）

    private var previewStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("懸浮視窗預覽（小窗 10:1）")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.gray)
            DisplayLayerView(layer: pipController.displayLayer)
                .aspectRatio(10, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
        }
    }

    // MARK: - 開啟／關閉懸浮

    private var pipButton: some View {
        Button {
            pipController.toggle()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: pipController.isActive ? "pip.exit" : "pip.enter")
                Text(pipController.isActive ? "關閉懸浮時鐘" : "開啟懸浮時鐘")
                    .font(.system(size: 19, weight: .bold))
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(settings.accent.color)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .disabled(!pipController.isSupported)
        .opacity(pipController.isSupported ? 1 : 0.4)
    }

    // MARK: - 外觀設定

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("外觀設定")
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)

            Picker("時間格式", selection: $settings.use24Hour) {
                Text("24 小時").tag(true)
                Text("12 小時").tag(false)
            }
            .pickerStyle(.segmented)

            Toggle("顯示秒數", isOn: $settings.showSeconds)
                .foregroundColor(.white)
                .tint(settings.accent.color)

            VStack(alignment: .leading, spacing: 10) {
                Text("顏色")
                    .foregroundColor(.gray)
                    .font(.system(size: 15))
                HStack(spacing: 16) {
                    ForEach(AccentColor.allCases) { accent in
                        Button {
                            settings.accent = accent
                        } label: {
                            Circle()
                                .fill(accent.color)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle().stroke(
                                        Color.white,
                                        lineWidth: settings.accent == accent ? 3 : 0
                                    )
                                )
                        }
                        .accessibilityLabel(accent.displayName)
                    }
                }
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var hintText: some View {
        Text("按下「開啟懸浮時鐘」後，時鐘會以 10:1 細長條浮在其他 App 上方，可拖曳移動、雙指捏合縮放。\n若沒有浮出，請到「設定 → 一般 → 子母畫面」開啟「自動啟動子母畫面」。")
            .font(.system(size: 14))
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)
            .padding(.bottom, 12)
    }
}

/// 把 AVSampleBufferDisplayLayer 包進 SwiftUI，作為預覽條顯示。
struct DisplayLayerView: UIViewRepresentable {
    let layer: AVSampleBufferDisplayLayer

    func makeUIView(context: Context) -> DisplayLayerHostView {
        let view = DisplayLayerHostView()
        view.backgroundColor = .black
        view.layer.addSublayer(layer)
        return view
    }

    func updateUIView(_ uiView: DisplayLayerHostView, context: Context) {
        uiView.displayLayer = layer
    }
}

final class DisplayLayerHostView: UIView {
    var displayLayer: AVSampleBufferDisplayLayer? {
        didSet {
            if let displayLayer = displayLayer, displayLayer.superlayer !== layer {
                layer.addSublayer(displayLayer)
            }
            setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // 關閉隱含動畫，避免預覽條尺寸變化時圖層跟著漂移
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        displayLayer?.frame = bounds
        CATransaction.commit()
    }
}
