import SwiftUI

// Shared presentation primitives contain no scanner or permission logic.
enum SuiteStyle {
  static let inset: CGFloat = 20
  static let radius: CGFloat = 12
  static let sidebar: CGFloat = 254
  static let statusHeight: CGFloat = 28
  static let minimumWindow = CGSize(width: 860, height: 570)
}
@available(macOS 13, *)
struct SuiteSymbol: View {
  let icon: String
  let tint: Color
  var body: some View {
    Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
      .frame(width: 27, height: 27).background(tint.gradient, in: RoundedRectangle(cornerRadius: 8))
      .accessibilityHidden(true)
  }
}
struct SuiteSurface: ViewModifier {
  func body(content: Content) -> some View {
    content.background(
      Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: SuiteStyle.radius)
    )
    .overlay(RoundedRectangle(cornerRadius: SuiteStyle.radius).stroke(.quaternary, lineWidth: 1))
  }
}
struct SuiteStatus<Content: View>: View {
  @ViewBuilder let content: Content
  var body: some View {
    HStack(spacing: 8) { content }.buttonStyle(.link).font(.system(size: 12)).lineLimit(1)
      .padding(.horizontal, 14).frame(height: SuiteStyle.statusHeight).background(.bar)
  }
}
