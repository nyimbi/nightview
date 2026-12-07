import SwiftUI

struct StatusBanner: View {
	let text: String
	var body: some View {
		HStack(spacing: 10) {
			Image(systemName: "waveform.path")
				.font(.caption.weight(.semibold))
				.foregroundStyle(NV.accent)
			Text(text)
				.font(.subheadline.weight(.medium))
				.foregroundStyle(NV.text)
			Spacer()
		}
		.padding(.horizontal, 14)
		.padding(.vertical, 12)
		.background(NV.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 16).stroke(NV.stroke))
		.accessibilityLabel(text)
	}
}
