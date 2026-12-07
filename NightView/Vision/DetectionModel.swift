import Foundation
import CoreGraphics

struct DetectedObject: Identifiable {
	let id = UUID()
	let label: String
	let confidence: Float
	let boundingBox: CGRect
	let distanceMeters: Float?
	let zone: String
}
