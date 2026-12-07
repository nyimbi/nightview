import SwiftUI

struct StatusBanner: View {
	let text: String
	var body: some View {
		HStack(spacing: 10) {
			Circle()
				.fill(NV.accent)
				.frame(width: 8, height: 8)
				.shadow(color: NV.accent.opacity(0.8), radius: 6)
			Text(text)
				.font(.subheadline.weight(.semibold))
				.foregroundStyle(NV.text)
			Spacer()
		}
		.padding(.horizontal, 14)
		.padding(.vertical, 12)
		.background(NV.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 14).stroke(NV.stroke))
		.accessibilityLabel(text)
	}
}
