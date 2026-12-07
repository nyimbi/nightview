import SwiftUI

enum DepthColorMap {
	static func color(for normalized: Float) -> Color {
		let t = min(max(normalized, 0), 1)
		if t < 0.25 {
			return blend(.red, .orange, amount: t / 0.25)
		} else if t < 0.5 {
			return blend(.orange, .yellow, amount: (t - 0.25) / 0.25)
		} else if t < 0.75 {
			return blend(.yellow, .green, amount: (t - 0.5) / 0.25)
		}
		return blend(.green, .blue, amount: (t - 0.75) / 0.25)
	}

	private static func blend(_ a: Color, _ b: Color, amount: Float) -> Color {
		// Simple approximation for MVP rendering.
		if amount < 0.5 { return a }
		return b
	}
}
