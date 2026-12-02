import SwiftUI

struct NotchRootView: View {
    @ObservedObject var controller: NotchController
    @ObservedObject var store: Store

    private var peeking: Bool { controller.hovering && !controller.expanded }

    private var listHeight: CGFloat {
        let rows = CGFloat(min(max(store.items.count, 1), Metrics.maxRows))
        return rows * Metrics.rowHeight + (rows - 1) * Metrics.rowSpacing
    }

    private var expandedSize: CGSize {
        CGSize(
            width: Metrics.expandedWidth,
            height: controller.notchSize.height + 6 + Metrics.inputHeight + 8
                + listHeight + 8 + Metrics.footerHeight + 10)
    }

    private var shapeSize: CGSize {
        if controller.expanded { return expandedSize }
        return peeking ? controller.peekSize : controller.collapsedSize
    }

    var body: some View {
        let shape = NotchShape(bottomRadius: controller.expanded ? 24 : peeking ? 14 : 10)

        shape.fill(.black)
            .frame(width: shapeSize.width, height: shapeSize.height)
            .overlay(alignment: .top) {
                PanelContent(controller: controller, store: store, listHeight: listHeight)
                    .frame(width: expandedSize.width, height: expandedSize.height, alignment: .top)
                    .opacity(controller.expanded ? 1 : 0)
                    .allowsHitTesting(controller.expanded)
            }
            .overlay(alignment: .bottom) {
                PeekHint(openCount: store.openCount)
                    .opacity(peeking ? 1 : 0)
                    .allowsHitTesting(false)
            }
        .clipShape(shape)
        .overlay(shape.stroke(Color.accentColor.opacity(peeking ? 0.95 : 0), lineWidth: 1.5))
        .contentShape(shape)
        .shadow(color: .black.opacity(controller.expanded ? 0.45 : 0), radius: 18, y: 10)
        .shadow(color: Color.accentColor.opacity(peeking ? 0.6 : 0), radius: 12, y: 3)
        .onTapGesture {
            if !controller.expanded { controller.expand() }
        }
        .onContinuousHover { phase in
            switch phase {
            case .active: controller.setHovering(true)
            case .ended: controller.setHovering(false)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: store.items.count)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
}

private struct PeekHint: View {
    let openCount: Int

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "checklist")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.accentColor)
            Text("Click to open")
                .foregroundStyle(.white.opacity(0.92))
            Text(openCount == 0 ? "· empty" : "· \(openCount) open")
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.5))
        }
        .font(.system(size: 11, weight: .medium))
        .lineLimit(1)
        .fixedSize()
        .frame(height: Metrics.peekGrowth.height)
    }
}
