import SwiftUI

struct StatusBanner: View {
	let text: String
	var body: some View {
		Text(text)
			.font(.subheadline.weight(.medium))
			.foregroundStyle(.white)
			.padding(10)
			.frame(maxWidth: .infinity)
			.background(.black.opacity(0.7))
			.accessibilityLabel(text)
	}
}
