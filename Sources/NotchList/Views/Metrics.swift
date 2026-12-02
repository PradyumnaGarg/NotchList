import SwiftUI

enum Metrics {
    static let earRadius: CGFloat = 8
    static let expandedWidth: CGFloat = 440
    static let expandedWindow = CGSize(width: 520, height: 500)
    static let peekGrowth = CGSize(width: 0, height: 24)
    static let rowHeight: CGFloat = 36
    static let rowSpacing: CGFloat = 2
    static let maxRows = 8
    static let inputHeight: CGFloat = 36
    static let footerHeight: CGFloat = 24
    static let maxVisibleChips = 2
}

extension Color {
    static let claude = Color(red: 0.85, green: 0.47, blue: 0.34)
}
