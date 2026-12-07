import SwiftUI

struct WalkableOverlayView: View {
	let scene: SceneModel?

	var body: some View {
		GeometryReader { geo in
			ZStack {
				if let scene {
					VStack {
						Spacer()
						HStack(spacing: 8) {
							ForEach(scene.zones, id: \.zone) { zone in
								Rectangle()
									.fill(color(for: zone.traversability).opacity(0.35))
									.frame(width: geo.size.width / 4, height: geo.size.height / 5)
									.overlay(Text(zone.zone.rawValue.capitalized).font(.caption).foregroundStyle(.white))
							}
						}
						if let direction = scene.suggestedDirection {
							Text("Path: \(direction.label)")
								.font(.headline)
								.padding(8)
								.background(.black.opacity(0.6))
								.foregroundStyle(.white)
								.clipShape(RoundedRectangle(cornerRadius: 8))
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
		case .walkable: return .green
		case .blocked: return .red
		case .uncertain: return .orange
		case .unknown: return .gray
		}
	}
}
