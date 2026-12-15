import AVFoundation
import AVKit
import Combine
import UIKit

/// 管理子母畫面（PiP）懸浮視窗：
/// 以 AVSampleBufferDisplayLayer 為內容來源，每 0.1 秒送入一幀 1600×160 時鐘畫面。
/// 視窗形狀由畫面比例（10:1）決定，最終大小與位置由 iOS 系統控制（可拖曳、雙指捏合縮放）。
final class ClockPiPController: NSObject, ObservableObject {
    @Published private(set) var isActive = false
    @Published private(set) var isSupported = AVPictureInPictureController.isPictureInPictureSupported()
    @Published var errorMessage: String?

    /// 顯示時鐘畫面的圖層，同時作為主畫面上的 10:1 預覽條。
    let displayLayer = AVSampleBufferDisplayLayer()

    /// 由 ContentView 注入，取得目前設定快照。
    var styleProvider: () -> ClockStyle = {
        ClockStyle(use24Hour: true, showSeconds: true, accent: .cyan)
    }

    private var pipController: AVPictureInPictureController?
    private var frameTimer: Timer?
    private let frameInterval: TimeInterval = 0.1

    override init() {
        super.init()
        displayLayer.videoGravity = .resizeAspect
        displayLayer.backgroundColor = UIColor.black.cgColor
        startFrameTimer()
    }

    deinit {
        frameTimer?.invalidate()
    }

    // MARK: - 對外操作

    func toggle() {
        if isActive {
            stop()
        } else {
            start()
        }
    }

    func start() {
        guard isSupported else {
            errorMessage = "這台裝置不支援子母畫面懸浮視窗。"
            return
        }
        let controller = makeControllerIfNeeded()
        guard let controller = controller else {
            errorMessage = "無法建立懸浮視窗，請確認「設定 → 一般 → 子母畫面」已開啟。"
            return
        }
        if controller.isPictureInPictureActive {
            isActive = true
            return
        }
        controller.startPictureInPicture()
    }

    func stop() {
        pipController?.stopPictureInPicture()
    }

    // MARK: - 建立 PiP 控制器

    private func makeControllerIfNeeded() -> AVPictureInPictureController? {
        if let existing = pipController { return existing }

        let contentSource = AVPictureInPictureController.ContentSource(
            sampleBufferDisplayLayer: displayLayer,
            playbackDelegate: self
        )
        let controller = AVPictureInPictureController(contentSource: contentSource)
        controller.delegate = self
        // 回到主畫面或切換 App 時自動進入懸浮（需使用者在系統設定開啟自動啟動子母畫面）
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        pipController = controller
        return controller
    }

    // MARK: - 送幀

    private func startFrameTimer() {
        let timer = Timer(timeInterval: frameInterval, repeats: true) { [weak self] _ in
            self?.enqueueFrame()
        }
        // .common 模式確保捲動／背景時仍持續送幀
        RunLoop.main.add(timer, forMode: .common)
        frameTimer = timer
        enqueueFrame()
    }

    private func enqueueFrame() {
        if displayLayer.status == .failed {
            displayLayer.flush()
        }
        guard let pixelBuffer = ClockRenderer.makePixelBuffer(date: Date(), style: styleProvider()) else {
            return
        }

        var formatDescription: CMVideoFormatDescription?
        guard CMVideoFormatDescriptionCreateForImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescriptionOut: &formatDescription
        ) == noErr, let formatDescription = formatDescription else {
            return
        }

        var timingInfo = CMSampleTimingInfo(
            duration: CMTime(seconds: frameInterval, preferredTimescale: 600),
            presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()),
            decodeTimeStamp: .invalid
        )
        var sampleBuffer: CMSampleBuffer?
        guard CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescription: formatDescription,
            sampleTiming: &timingInfo,
            sampleBufferOut: &sampleBuffer
        ) == noErr, let sampleBuffer = sampleBuffer else {
            return
        }

        // 立即顯示，不要等時間戳
        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: true),
           CFArrayGetCount(attachments) > 0 {
            let dictionary = unsafeBitCast(
                CFArrayGetValueAtIndex(attachments, 0),
                to: CFMutableDictionary.self
            )
            CFDictionarySetValue(
                dictionary,
                Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
                Unmanaged.passUnretained(kCFBooleanTrue).toOpaque()
            )
        }

        displayLayer.enqueue(sampleBuffer)
    }
}

// MARK: - AVPictureInPictureControllerDelegate

extension ClockPiPController: AVPictureInPictureControllerDelegate {
    func pictureInPictureControllerWillStartPictureInPicture(
        _ pictureInPictureController: AVPictureInPictureController
    ) {
        DispatchQueue.main.async { self.isActive = true }
    }

    func pictureInPictureControllerDidStopPictureInPicture(
        _ pictureInPictureController: AVPictureInPictureController
    ) {
        DispatchQueue.main.async { self.isActive = false }
    }

    func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        failedToStartPictureInPictureWithError error: Error
    ) {
        DispatchQueue.main.async {
            self.isActive = false
            self.errorMessage = "懸浮視窗開啟失敗：\(error.localizedDescription)\n請確認「設定 → 一般 → 子母畫面 → 自動啟動子母畫面」已開啟，再試一次。"
        }
    }
}

// MARK: - AVPictureInPictureSampleBufferPlaybackDelegate

extension ClockPiPController: AVPictureInPictureSampleBufferPlaybackDelegate {
    /// 直播式內容：時間範圍為無限，系統不會顯示進度條與快轉按鈕。
    func pictureInPictureControllerTimeRangeForPlayback(
        _ pictureInPictureController: AVPictureInPictureController
    ) -> CMTimeRange {
        CMTimeRange(start: .negativeInfinity, duration: .positiveInfinity)
    }

    func pictureInPictureControllerIsPlaybackPaused(
        _ pictureInPictureController: AVPictureInPictureController
    ) -> Bool {
        false
    }

    func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        didTransitionToRenderSize newRenderSize: CMVideoDimensions
    ) {
        // 視窗大小由系統決定，無需處理；畫面會自動縮放填滿。
    }

    func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        setPlaying playing: Bool
    ) {
        // 時鐘永遠播放，不接受暫停。
    }

    func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        skipByInterval skipInterval: CMTime,
        completion completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}
