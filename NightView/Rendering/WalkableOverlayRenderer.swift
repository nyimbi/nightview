import SwiftUI

struct WalkableOverlayView: View {
	let scene: SceneModel?

	var body: some View {
		GeometryReader { geo in
			ZStack {
				if let scene {
					VStack {
						Spacer()
						HStack(spacing: 10) {
							ForEach(scene.zones, id: \.zone) { zone in
								RoundedRectangle(cornerRadius: 10, style: .continuous)
									.fill(color(for: zone.traversability).opacity(0.28))
									.frame(width: geo.size.width / 4, height: geo.size.height / 5)
									.overlay(
										RoundedRectangle(cornerRadius: 10).stroke(color(for: zone.traversability).opacity(0.7), lineWidth: 1)
									)
									.overlay(Text(zone.zone.rawValue.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.white))
							}
						}
						if let direction = scene.suggestedDirection {
							Label("Path \(direction.label)", systemImage: "arrow.up")
								.font(.subheadline.weight(.semibold))
								.padding(.horizontal, 14).padding(.vertical, 10)
								.background(.black.opacity(0.6), in: Capsule())
								.foregroundStyle(.white)
						}
						Spacer().frame(height: 40)
					}
				}
			}
		}
		.allowsHitTesting(false)
	}

	private func color(for traversability: Traversability) -> Color {
		switch traversability {
		case .walkable: return NV.accent
		case .blocked: return NV.danger
		case .uncertain: return NV.warn
		case .unknown: return .gray
		}
	}
}
