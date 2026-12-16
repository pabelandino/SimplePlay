//
//  AppTourOverlay.swift
//  LvoqPlayback
//

import SwiftUI

struct AppTourOverlay: View {
    let anchors: [AppTourAnchorID: CGRect]
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: AppTourStep = .welcome
    @State private var cardSize: CGSize = CGSize(width: 320, height: 240)
    @State private var tailProgress: CGFloat = 0
    @State private var chipPulse = false

    var body: some View {
        GeometryReader { proxy in
            let canvas = proxy.size
            let target = visibleTarget(in: canvas)
            let origin = cardOrigin(target: target, canvas: canvas)
            let cardRect = CGRect(origin: origin, size: cardSize)

            ZStack(alignment: .topLeading) {
                spotlight(target: target, canvas: canvas)
                if let target {
                    dashedTail(from: cardRect, to: target, canvas: canvas)
                    targetRing(around: target, canvas: canvas)
                }
                card
                    .offset(x: origin.x, y: origin.y)
            }
            .frame(width: canvas.width, height: canvas.height)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear {
            playTail()
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                chipPulse = true
            }
        }
        .onChange(of: step) { _, _ in
            playTail()
        }
    }

    private func visibleTarget(in canvas: CGSize) -> CGRect? {
        guard let frame = anchors[step.anchor] else { return nil }
        guard frame.width > 8, frame.height > 8 else { return nil }
        let canvasRect = CGRect(origin: .zero, size: canvas).insetBy(dx: -40, dy: -40)
        guard canvasRect.intersects(frame) else { return nil }
        return frame
    }

    private func spotlight(target: CGRect?, canvas: CGSize) -> some View {
        Canvas { context, size in
            var path = Path(CGRect(origin: .zero, size: size))
            if let target {
                path.addRoundedRect(
                    in: target.insetBy(dx: -8, dy: -8),
                    cornerSize: CGSize(width: 18, height: 18),
                    style: .continuous
                )
            }
            context.fill(path, with: .color(.black.opacity(0.58)), style: FillStyle(eoFill: true))
        }
        .frame(width: canvas.width, height: canvas.height)
        .allowsHitTesting(true)
    }

    private func dashedTail(from card: CGRect, to target: CGRect, canvas: CGSize) -> some View {
        let start = tailStart(card: card, target: target)
        let end = tailEnd(from: start, target: target)
        let bend = controlPoint(from: start, to: end)

        return ZStack {
            DashedCoachTail(from: start, to: end, control: bend)
                .trim(from: 0, to: reduceMotion ? 1 : tailProgress)
                .stroke(
                    Color.white.opacity(0.92),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round, dash: [7, 6])
                )
            Circle()
                .fill(Color.white)
                .frame(width: 8, height: 8)
                .position(start)
                .opacity(tailProgress > 0.05 || reduceMotion ? 1 : 0)
        }
        .frame(width: canvas.width, height: canvas.height, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func targetRing(around target: CGRect, canvas: CGSize) -> some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(Color.white.opacity(chipPulse && !reduceMotion ? 0.95 : 0.45), lineWidth: 2)
            .frame(width: target.width + 16, height: target.height + 16)
            .position(x: target.midX, y: target.midY)
            .frame(width: canvas.width, height: canvas.height, alignment: .topLeading)
            .allowsHitTesting(false)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: step.symbolName)
                    .font(.body.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.white.opacity(0.16)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.AppTour.progress(current: step.rawValue + 1, total: AppTourStep.allCases.count))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.72))
                    Text(step.title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }

            Text(step.message)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)

            Button(action: advance) {
                Text(step.highlight)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.18)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                    .scaleEffect(!reduceMotion && chipPulse ? 1.04 : 1)
            }
            .buttonStyle(.plain)
            .accessibilityHint(L10n.AppTour.next)

            HStack {
                Button(L10n.AppTour.skip, action: onFinish)
                    .buttonStyle(.plain)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.78))
                Spacer()
                Button(step.isLast ? L10n.AppTour.done : L10n.AppTour.next, action: advance)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 320, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.black.opacity(0.28))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                }
        }
        .shadow(color: .black.opacity(0.28), radius: 24, y: 14)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: AppTourCardSizeKey.self, value: proxy.size)
            }
        }
        .onPreferenceChange(AppTourCardSizeKey.self) { newSize in
            guard abs(newSize.width - cardSize.width) > 1 || abs(newSize.height - cardSize.height) > 1 else { return }
            cardSize = newSize
        }
        .accessibilityElement(children: .contain)
    }

    private func playTail() {
        tailProgress = reduceMotion ? 1 : 0
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 0.55)) {
            tailProgress = 1
        }
    }

    private func advance() {
        guard let next = AppTourStep(rawValue: step.rawValue + 1) else {
            onFinish()
            return
        }
        withAnimation(.spring(duration: 0.42)) {
            step = next
        }
    }

    private func cardOrigin(target: CGRect?, canvas: CGSize) -> CGPoint {
        let margin: CGFloat = 20
        let card = cardSize
        guard let target else {
            return CGPoint(
                x: max(margin, (canvas.width - card.width) / 2),
                y: max(margin, (canvas.height - card.height) / 2)
            )
        }
        let gap: CGFloat = 36
        var origin: CGPoint
        if target.midX < canvas.width * 0.42 {
            origin = CGPoint(x: target.maxX + gap, y: target.midY - card.height / 2)
        } else if target.midX > canvas.width * 0.58 {
            origin = CGPoint(x: target.minX - gap - card.width, y: target.midY - card.height / 2)
        } else if target.midY > canvas.height * 0.5 {
            origin = CGPoint(x: target.midX - card.width / 2, y: target.minY - gap - card.height)
        } else {
            origin = CGPoint(x: target.midX - card.width / 2, y: target.maxY + gap)
        }
        return CGPoint(
            x: min(max(margin, origin.x), max(margin, canvas.width - card.width - margin)),
            y: min(max(margin, origin.y), max(margin, canvas.height - card.height - margin))
        )
    }

    private func tailStart(card: CGRect, target: CGRect) -> CGPoint {
        let center = CGPoint(x: target.midX, y: target.midY)
        if abs(center.x - card.midX) > abs(center.y - card.midY) {
            return center.x < card.midX
                ? CGPoint(x: card.minX, y: card.midY)
                : CGPoint(x: card.maxX, y: card.midY)
        }
        return center.y < card.midY
            ? CGPoint(x: card.midX, y: card.minY)
            : CGPoint(x: card.midX, y: card.maxY)
    }

    private func tailEnd(from start: CGPoint, target: CGRect) -> CGPoint {
        let center = CGPoint(x: target.midX, y: target.midY)
        let dx = center.x - start.x
        let dy = center.y - start.y
        let length = max(hypot(dx, dy), 1)
        let reach = max(target.width, target.height) / 2 + 14
        return CGPoint(
            x: center.x - dx / length * reach,
            y: center.y - dy / length * reach
        )
    }

    private func controlPoint(from start: CGPoint, to end: CGPoint) -> CGPoint {
        let mid = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = max(hypot(dx, dy), 1)
        let bend = min(48, length * 0.2)
        return CGPoint(x: mid.x - dy / length * bend, y: mid.y + dx / length * bend)
    }
}

private struct DashedCoachTail: Shape {
    var from: CGPoint
    var to: CGPoint
    var control: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: from)
        path.addQuadCurve(to: to, control: control)
        return path
    }
}

private struct AppTourCardSizeKey: PreferenceKey {
    static var defaultValue: CGSize = CGSize(width: 320, height: 240)

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next.width > 0, next.height > 0 {
            value = next
        }
    }
}
