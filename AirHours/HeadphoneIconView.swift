import SwiftUI

struct HeadphoneIconView: View {
    let model: HeadphoneModel
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(LinearGradient(colors: model.brand.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                }
            if let symbol = model.sfSymbol, UIImage(systemName: symbol) != nil {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.44, weight: .semibold))
                    .foregroundStyle(.white)
            } else {
                EarbudGlyph(kind: model.kind)
                    .frame(width: size * 0.62, height: size * 0.62)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: model.brand.colors[0].opacity(0.45), radius: size * 0.14, x: 0, y: size * 0.06)
    }
}

struct EarbudGlyph: View {
    let kind: EarphoneKind

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let white = GraphicsContext.Shading.color(.white)
            switch kind {
            case .overEar:
                var band = Path()
                band.addArc(
                    center: CGPoint(x: w * 0.5, y: h * 0.56),
                    radius: w * 0.36,
                    startAngle: .degrees(195),
                    endAngle: .degrees(345),
                    clockwise: false
                )
                context.stroke(band, with: white, style: StrokeStyle(lineWidth: w * 0.09, lineCap: .round))
                let cupSize = CGSize(width: w * 0.22, height: h * 0.32)
                context.fill(
                    Path(roundedRect: CGRect(x: w * 0.06, y: h * 0.40, width: cupSize.width, height: cupSize.height), cornerRadius: w * 0.1),
                    with: white
                )
                context.fill(
                    Path(roundedRect: CGRect(x: w * 0.72, y: h * 0.40, width: cupSize.width, height: cupSize.height), cornerRadius: w * 0.1),
                    with: white
                )
            case .classic, .inEar:
                drawBud(in: &context, w: w, h: h, mirrored: false, inEar: kind == .inEar)
                drawBud(in: &context, w: w, h: h, mirrored: true, inEar: kind == .inEar)
            }
        }
    }

    private func drawBud(in context: inout GraphicsContext, w: CGFloat, h: CGFloat, mirrored: Bool, inEar: Bool) {
        let white = GraphicsContext.Shading.color(.white)
        let softWhite = GraphicsContext.Shading.color(.white.opacity(0.9))
        func mx(_ value: CGFloat) -> CGFloat { mirrored ? w - value : value }

        let headRadius = w * 0.13
        let headCenter = CGPoint(x: mx(w * 0.30), y: h * 0.30)
        if inEar {
            let tip = CGRect(
                x: headCenter.x - headRadius * 0.55,
                y: headCenter.y - headRadius * 0.55,
                width: headRadius * 1.1,
                height: headRadius * 0.55
            )
            context.fill(Path(ellipseIn: tip), with: softWhite)
        }
        context.fill(
            Path(ellipseIn: CGRect(x: headCenter.x - headRadius, y: headCenter.y - headRadius, width: headRadius * 2, height: headRadius * 2)),
            with: white
        )
        let stemWidth = w * 0.11
        let stemRect = CGRect(
            x: headCenter.x - stemWidth / 2,
            y: headCenter.y + headRadius * 0.3,
            width: stemWidth,
            height: h * 0.40
        )
        context.fill(Path(roundedRect: stemRect, cornerRadius: stemWidth / 2), with: white)
    }
}
