import SwiftUI

struct DistanceBadge: View {
	let distanceMeters: Float?
	var body: some View {
		VStack(alignment: .leading, spacing: 2) {
			Text("CENTER")
				.font(.caption2.weight(.bold))
				.foregroundStyle(NV.muted)
				.tracking(1.2)
			Text(distanceMeters.map { String(format: "%.2f m", $0) } ?? "No depth")
				.font(.title3.monospacedDigit().weight(.bold))
				.foregroundStyle(NV.text)
		}
		.padding(.horizontal, 16)
		.padding(.vertical, 10)
		.background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.15)))
		.accessibilityLabel(distanceMeters.map { String(format: "Center %.2f meters", $0) } ?? "No depth")
	}
}
