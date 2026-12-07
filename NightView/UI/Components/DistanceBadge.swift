import SwiftUI

struct DistanceBadge: View {
	let distanceMeters: Float?
	var body: some View {
		Text(distanceMeters.map { String(format: "%.2f m", $0) } ?? "No depth")
			.font(.title2.monospacedDigit().weight(.bold))
			.padding(.horizontal, 16)
			.padding(.vertical, 8)
			.background(.black.opacity(0.75))
			.foregroundStyle(.white)
			.clipShape(Capsule())
			.accessibilityLabel(distanceMeters.map { String(format: "%.2f meters", $0) } ?? "No depth")
	}
}
