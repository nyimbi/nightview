import Foundation
import Metal
import CoreVideo
import Accelerate

struct DepthZoneStats {
	let minDepth: Float
	let maxDepth: Float
	let validRatio: Float
}

final class MetalDepthProcessor {
	private let device: MTLDevice?
	private let commandQueue: MTLCommandQueue?
	private let pipeline: MTLComputePipelineState?

	init() {
		device = MTLCreateSystemDefaultDevice()
		commandQueue = device?.makeCommandQueue()
		if let device, let library = try? device.makeDefaultLibrary(bundle: .main), let function = library.makeFunction(name: "normalizeDepth") {
			pipeline = try? device.makeComputePipelineState(function: function)
		} else {
			pipeline = nil
		}
	}

	func isAvailable() -> Bool {
		device != nil && commandQueue != nil && pipeline != nil
	}

	func process(depthMap: CVPixelBuffer, minDepth: Float = Defaults.minValidDistanceMeters, maxDepth: Float = Defaults.maxValidDistanceMeters, backend: ComputeBackend = .metal) -> DepthZoneStats {
		switch backend {
		case .metal where isAvailable():
			return processWithMetal(depthMap: depthMap, minDepth: minDepth, maxDepth: maxDepth) ?? processWithAccelerate(depthMap: depthMap, minDepth: minDepth, maxDepth: maxDepth)
		case .metal, .accelerate:
			return processWithAccelerate(depthMap: depthMap, minDepth: minDepth, maxDepth: maxDepth)
		}
	}

	func parityCheck(depthMap: CVPixelBuffer, minDepth: Float = Defaults.minValidDistanceMeters, maxDepth: Float = Defaults.maxValidDistanceMeters) -> Bool {
		let accel = processWithAccelerate(depthMap: depthMap, minDepth: minDepth, maxDepth: maxDepth)
		guard let metal = processWithMetal(depthMap: depthMap, minDepth: minDepth, maxDepth: maxDepth) else { return true }
		return abs(accel.validRatio - metal.validRatio) <= 0.05
	}

	private func processWithAccelerate(depthMap: CVPixelBuffer, minDepth: Float, maxDepth: Float) -> DepthZoneStats {
		let width = CVPixelBufferGetWidth(depthMap)
		let height = CVPixelBufferGetHeight(depthMap)
		CVPixelBufferLockBaseAddress(depthMap, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(depthMap) else {
			return DepthZoneStats(minDepth: minDepth, maxDepth: maxDepth, validRatio: 0)
		}
		let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
		var minV: Float = .greatestFiniteMagnitude
		var maxV: Float = 0
		var valid = 0
		var total = 0
		for y in 0..<height {
			let row = base.advanced(by: y * bytesPerRow).assumingMemoryBound(to: Float32.self)
			for x in 0..<width {
				let d = row[x]
				total += 1
				if d.isFinite, d >= minDepth, d <= maxDepth {
					valid += 1
					if d < minV { minV = d }
					if d > maxV { maxV = d }
				}
			}
		}
		return DepthZoneStats(minDepth: minV.isFinite ? minV : minDepth, maxDepth: maxV, validRatio: total > 0 ? Float(valid) / Float(total) : 0)
	}

	private func processWithMetal(depthMap: CVPixelBuffer, minDepth: Float, maxDepth: Float) -> DepthZoneStats? {
		guard let device, let commandQueue, let pipeline else { return nil }
		let width = CVPixelBufferGetWidth(depthMap)
		let height = CVPixelBufferGetHeight(depthMap)
		let count = width * height
		CVPixelBufferLockBaseAddress(depthMap, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(depthMap) else { return nil }
		let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
		var flat = [Float](repeating: 0, count: count)
		for y in 0..<height {
			let row = base.advanced(by: y * bytesPerRow).assumingMemoryBound(to: Float32.self)
			flat.replaceSubrange((y * width)..<((y + 1) * width), with: UnsafeBufferPointer(start: row, count: width))
		}
		guard let inBuffer = device.makeBuffer(bytes: flat, length: count * MemoryLayout<Float>.stride, options: .storageModeShared),
			  let outBuffer = device.makeBuffer(length: count, options: .storageModeShared),
			  let cmd = commandQueue.makeCommandBuffer(),
			  let encoder = cmd.makeComputeCommandEncoder() else { return nil }
		var minVar = minDepth
		var maxVar = maxDepth
		encoder.setComputePipelineState(pipeline)
		encoder.setBuffer(inBuffer, offset: 0, index: 0)
		encoder.setBuffer(outBuffer, offset: 0, index: 1)
		encoder.setBytes(&minVar, length: MemoryLayout<Float>.size, index: 2)
		encoder.setBytes(&maxVar, length: MemoryLayout<Float>.size, index: 3)
		let grid = MTLSize(width: count, height: 1, depth: 1)
		let threads = MTLSize(width: min(pipeline.maxTotalThreadsPerThreadgroup, count), height: 1, depth: 1)
		encoder.dispatchThreads(grid, threadsPerThreadgroup: threads)
		encoder.endEncoding()
		cmd.commit()
		cmd.waitUntilCompleted()
		let mask = outBuffer.contents().bindMemory(to: UInt8.self, capacity: count)
		var valid = 0
		var minV: Float = .greatestFiniteMagnitude
		var maxV: Float = 0
		for i in 0..<count {
			if mask[i] > 0 {
				let d = flat[i]
				valid += 1
				if d < minV { minV = d }
				if d > maxV { maxV = d }
			}
		}
		return DepthZoneStats(minDepth: minV.isFinite ? minV : minDepth, maxDepth: maxV, validRatio: Float(valid) / Float(max(count, 1)))
	}
}
