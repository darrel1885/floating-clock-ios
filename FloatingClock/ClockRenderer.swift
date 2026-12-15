import UIKit
import CoreVideo
import CoreMedia

/// 把時鐘畫面繪製成 1600×160（10:1 細長條）的像素緩衝，供 PiP 顯示。
/// 樣式與網頁版小窗一致：黑底、強調色圓點、白色時分、較小且為強調色的秒數。
enum ClockRenderer {
    static let frameWidth = 1600
    static let frameHeight = 160

    private static var pixelBufferPool: CVPixelBufferPool?

    static func makePixelBuffer(date: Date, style: ClockStyle) -> CVPixelBuffer? {
        guard let pool = pool() else { return nil }
        var pixelBuffer: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBuffer) == kCVReturnSuccess,
              let buffer = pixelBuffer else {
            return nil
        }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedFirst.rawValue
            | CGBitmapInfo.byteOrder32Little.rawValue // BGRA

        guard let context = CGContext(
            data: baseAddress,
            width: frameWidth,
            height: frameHeight,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }

        draw(in: context, date: date, style: style)
        return buffer
    }

    private static func pool() -> CVPixelBufferPool? {
        if let existingPool = pixelBufferPool { return existingPool }
        let attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: frameWidth,
            kCVPixelBufferHeightKey as String: frameHeight,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:]
        ]
        var pool: CVPixelBufferPool?
        guard CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &pool) == kCVReturnSuccess else {
            return nil
        }
        pixelBufferPool = pool
        return pool
    }

    private static func draw(in context: CGContext, date: Date, style: ClockStyle) {
        let width = CGFloat(frameWidth)
        let height = CGFloat(frameHeight)

        // 黑色背景
        context.setFillColor(UIColor.black.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        // 翻轉座標系，讓 UIKit 文字以左上為原點繪製
        context.translateBy(x: 0, y: height)
        context.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }

        let parts = TimeParts(date: date, style: style)
        let accent = style.accent.uiColor

        // 字級依條高放大填滿：時分約佔條高 72%，秒數約 48%
        let mainFont = UIFont.monospacedDigitSystemFont(ofSize: height * 0.72, weight: .bold)
        let secondsFont = UIFont.monospacedDigitSystemFont(ofSize: height * 0.48, weight: .bold)
        let periodFont = UIFont.systemFont(ofSize: height * 0.34, weight: .semibold)

        let mainText = parts.hourMinute as NSString
        let secondsText: NSString? = parts.seconds.map { NSString(string: ":\($0)") }
        let periodText: NSString? = parts.period.map { NSString(string: $0) }

        let mainSize = mainText.size(withAttributes: [.font: mainFont])
        let secondsSize = secondsText?.size(withAttributes: [.font: secondsFont]) ?? .zero
        let periodSize = periodText?.size(withAttributes: [.font: periodFont]) ?? .zero

        let dotDiameter = height * 0.22
        let spacing = height * 0.18
        let totalWidth = dotDiameter + spacing + mainSize.width
            + (secondsText == nil ? 0 : secondsSize.width)
            + (periodText == nil ? 0 : spacing * 0.6 + periodSize.width)

        var x = (width - totalWidth) / 2
        let centerY = height / 2

        // 強調色圓點（隨秒呼吸閃爍）
        let dotAlpha: CGFloat = parts.secondIsEven ? 1.0 : 0.45
        accent.withAlphaComponent(dotAlpha).setFill()
        UIBezierPath(
            ovalIn: CGRect(x: x, y: centerY - dotDiameter / 2,
                           width: dotDiameter, height: dotDiameter)
        ).fill()
        x += dotDiameter + spacing

        // 時：分（白色）
        mainText.draw(
            at: CGPoint(x: x, y: centerY - mainSize.height / 2),
            withAttributes: [.font: mainFont, .foregroundColor: UIColor.white]
        )
        x += mainSize.width

        // :秒（較小、強調色，基線與時分對齊）
        if let secondsText = secondsText {
            let baselineOffset = (mainSize.height - secondsSize.height) / 2
                + (mainFont.descender - secondsFont.descender)
            secondsText.draw(
                at: CGPoint(x: x, y: centerY - secondsSize.height / 2 + baselineOffset * 0.5),
                withAttributes: [.font: secondsFont, .foregroundColor: accent]
            )
            x += secondsSize.width
        }

        // 上午／下午（12 小時制）
        if let periodText = periodText {
            x += spacing * 0.6
            periodText.draw(
                at: CGPoint(x: x, y: centerY - periodSize.height / 2),
                withAttributes: [.font: periodFont, .foregroundColor: UIColor(white: 0.75, alpha: 1)]
            )
        }
    }
}

/// 把 Date 拆成顯示用的字串片段。
struct TimeParts {
    let hourMinute: String
    let seconds: String?
    let period: String?
    let secondIsEven: Bool

    init(date: Date, style: ClockStyle) {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute, .second], from: date)
        let hour24 = components.hour ?? 0
        let minute = components.minute ?? 0
        let second = components.second ?? 0

        if style.use24Hour {
            hourMinute = String(format: "%02d:%02d", hour24, minute)
            period = nil
        } else {
            let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
            hourMinute = String(format: "%d:%02d", hour12, minute)
            period = hour24 < 12 ? "上午" : "下午"
        }
        seconds = style.showSeconds ? String(format: "%02d", second) : nil
        secondIsEven = second % 2 == 0
    }
}
