import SwiftUI

public struct ClaudeSparkShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) * 0.48
        let innerRadius = radius * 0.22
        var path = Path()

        // 8 tapered rounded rays radiating from a solid organic core.
        for index in 0..<8 {
            let angle = (Double(index) * .pi / 4.0) - (.pi / 2.0)
            let cosA = cos(angle)
            let sinA = sin(angle)
            let perpX = -sinA
            let perpY = cosA

            let baseHalf = radius * 0.085
            let tipHalf = radius * 0.105
            let baseDist = innerRadius * 0.72
            let tipDist = radius * 0.88

            let p1 = CGPoint(x: center.x + cosA * baseDist + perpX * baseHalf, y: center.y + sinA * baseDist + perpY * baseHalf)
            let p2 = CGPoint(x: center.x + cosA * tipDist + perpX * tipHalf, y: center.y + sinA * tipDist + perpY * tipHalf)
            let tip = CGPoint(x: center.x + cosA * radius, y: center.y + sinA * radius)
            let p3 = CGPoint(x: center.x + cosA * tipDist - perpX * tipHalf, y: center.y + sinA * tipDist - perpY * tipHalf)
            let p4 = CGPoint(x: center.x + cosA * baseDist - perpX * baseHalf, y: center.y + sinA * baseDist - perpY * baseHalf)

            path.move(to: p1)
            path.addLine(to: p2)
            path.addQuadCurve(to: p3, control: tip)
            path.addLine(to: p4)
            path.closeSubpath()
        }

        path.addEllipse(in: CGRect(
            x: center.x - innerRadius * 1.15,
            y: center.y - innerRadius * 1.15,
            width: innerRadius * 2.3,
            height: innerRadius * 2.3
        ))
        return path
    }
}

public struct GeminiSparkleShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.48
        let c = r * 0.20

        var path = Path()
        path.move(to: CGPoint(x: cx, y: cy - r))
        path.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + c, y: cy - c))
        path.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + c, y: cy + c))
        path.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - c, y: cy + c))
        path.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - c, y: cy - c))
        path.closeSubpath()
        return path
    }
}

public struct CodexGlyphView: View {
    public let size: CGFloat
    public let color: Color

    public init(size: CGFloat = 16, color: Color = .primary) {
        self.size = size
        self.color = color
    }

    public var body: some View {
        ZStack {
            // Sleek 6-petal interwoven geometric knot harmonized with Claude & Gemini icons.
            ForEach(0..<6, id: \.self) { index in
                Capsule(style: .continuous)
                    .stroke(color.opacity(0.95), lineWidth: max(1.25, size * 0.088))
                    .frame(width: size * 0.42, height: size * 0.72)
                    .offset(y: -size * 0.14)
                    .rotationEffect(.degrees(Double(index) * 60.0))
            }
            Circle()
                .fill(color.opacity(0.95))
                .frame(width: size * 0.22, height: size * 0.22)
        }
        .frame(width: size, height: size)
    }
}
