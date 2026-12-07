import SwiftUI

enum NV {
	static let bg = Color(red: 0.04, green: 0.05, blue: 0.07)
	static let bg2 = Color(red: 0.08, green: 0.10, blue: 0.14)
	static let surface = Color.white.opacity(0.06)
	static let surfaceSolid = Color(red: 0.10, green: 0.12, blue: 0.16)
	static let surface2 = Color.white.opacity(0.10)
	static let accent = Color(red: 0.45, green: 0.98, blue: 0.78)
	static let accent2 = Color(red: 0.30, green: 0.72, blue: 1.0)
	static let warn = Color(red: 1.0, green: 0.76, blue: 0.32)
	static let danger = Color(red: 1.0, green: 0.45, blue: 0.45)
	static let text = Color.white
	static let muted = Color.white.opacity(0.62)
	static let stroke = Color.white.opacity(0.10)

	static func card<S: ShapeStyle>(_ fill: S = surface) -> some View {
		RoundedRectangle(cornerRadius: 22, style: .continuous)
			.fill(fill)
			.overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(stroke))
	}
}
