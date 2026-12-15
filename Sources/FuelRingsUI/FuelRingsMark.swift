import AppKit
import SwiftUI

// All three paths use an 18 pt canvas with the origin at the top left.
public enum FuelRingsMark {
    static let side: CGFloat = 18
    private static let flameWidth: CGFloat = 1.60
    static let middle = arc(radius: 3.6, start: -69, end: 178, width: 1.32)
    static let core = arc(radius: 1.54, start: -83, end: 193, width: 1.04)

    static let flame: Path = {
        let left = 2.1 + flameWidth
        let right = side - left
        let bottom = 19.56 - flameWidth * 4 / 3
        var path = Path()
        path.move(to: CGPoint(x: 6.7, y: 3.05))
        path.addCurve(to: CGPoint(x: 2.1, y: 10.52),
                      control1: CGPoint(x: 6.78, y: 5.12), control2: CGPoint(x: 2.1, y: 5.9))
        path.addCurve(to: CGPoint(x: 15.9, y: 10.52),
                      control1: CGPoint(x: 2.1, y: 19.56), control2: CGPoint(x: 15.9, y: 19.56))
        path.addCurve(to: CGPoint(x: 9.65, y: 0.34),
                      control1: CGPoint(x: 15.9, y: 4.22), control2: CGPoint(x: 8.7, y: 4.29))
        path.addCurve(to: CGPoint(x: right, y: 10.52),
                      control1: CGPoint(x: 5.92, y: 4.39), control2: CGPoint(x: right, y: 4.99))
        path.addCurve(to: CGPoint(x: left, y: 10.52),
                      control1: CGPoint(x: right, y: bottom), control2: CGPoint(x: left, y: bottom))
        path.addCurve(to: CGPoint(x: 6.7, y: 3.05),
                      control1: CGPoint(x: left, y: 6.72), control2: CGPoint(x: 8.1, y: 6.48))
        path.closeSubpath()
        return path
    }()

    private static func arc(radius: CGFloat, start: Double, end: Double, width: CGFloat) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: 9, y: 10.5), radius: radius,
                    startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
        return path.strokedPath(StrokeStyle(lineWidth: width, lineCap: .round))
    }

    public static func menuBarImage(showWarningDot: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: side, height: side), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            NSColor.labelColor.setFill()
            for path in [flame, middle, core] {
                context.addPath(path.cgPath)
                context.fillPath()
            }
            if showWarningDot {
                NSColor.systemOrange.setFill()
                context.fillEllipse(in: CGRect(x: 13.4, y: 0.3, width: 4.25, height: 4.25))
            }
            return true
        }
        image.isTemplate = !showWarningDot
        return image
    }
}

struct FuelRingsHeading: View {
    let small: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 3) {
                mark
                Text(verbatim: "FuelRings")
                    .font(.system(size: small ? 9.5 : 10, weight: .semibold))
            }.fixedSize()
            mark
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("FuelRings")
    }

    private var mark: some View {
        let size: CGFloat = small ? 14 : 16
        let scale = size / FuelRingsMark.side
        let transform = CGAffineTransform(scaleX: scale, y: scale)
        return ZStack {
            FuelRingsMark.flame.applying(transform).fill()
            FuelRingsMark.middle.applying(transform).fill()
            FuelRingsMark.core.applying(transform).fill()
        }
        .frame(width: size, height: size)
    }
}
