import Foundation

final class TemporalVarianceMask {
	private var history: [[Float]] = []
	private let maxFrames: Int

	init(maxFrames: Int = 5) {
		self.maxFrames = maxFrames
	}

	func updateAndMask(values: [Float]) -> [Bool] {
		history.append(values)
		if history.count > maxFrames { history.removeFirst() }
		guard history.count == maxFrames else { return Array(repeating: false, count: values.count) }
		var unstable = Array(repeating: false, count: values.count)
		for i in 0..<values.count {
			var mean: Float = 0
			for frame in history { mean += frame[i] }
			mean /= Float(history.count)
			var variance: Float = 0
			for frame in history {
				let d = frame[i] - mean
				variance += d * d
			}
			variance /= Float(history.count)
			unstable[i] = sqrt(variance) > 0.15 && mean > 0
		}
		return unstable
	}
}
