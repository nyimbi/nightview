import Foundation
import AVFoundation

final class TrueDepthCaptureService: NSObject, AVCaptureDepthDataOutputDelegate {
	private let session = AVCaptureSession()
	private let output = AVCaptureDepthDataOutput()
	private let queue = DispatchQueue(label: "nightview.truedepth")
	var onDistance: ((Float) -> Void)?

	func start() {
		guard !session.isRunning else { return }
		session.beginConfiguration()
		session.sessionPreset = .vga640x480
		guard let device = AVCaptureDevice.default(.builtInTrueDepthCamera, for: .video, position: .front),
			  let input = try? AVCaptureDeviceInput(device: device),
			  session.canAddInput(input) else {
			session.commitConfiguration()
			return
		}
		session.addInput(input)
		if session.canAddOutput(output) {
			session.addOutput(output)
			output.isFilteringEnabled = true
			output.setDelegate(self, callbackQueue: queue)
		}
		session.commitConfiguration()
		queue.async { self.session.startRunning() }
	}

	func stop() {
		queue.async { if self.session.isRunning { self.session.stopRunning() } }
	}

	func depthDataOutput(_ output: AVCaptureDepthDataOutput, didOutput depthData: AVDepthData, timestamp: CMTime, connection: AVCaptureConnection) {
		let map = depthData.depthDataMap
		let width = CVPixelBufferGetWidth(map)
		let height = CVPixelBufferGetHeight(map)
		CVPixelBufferLockBaseAddress(map, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(map, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(map) else { return }
		let row = base.advanced(by: (height / 2) * CVPixelBufferGetBytesPerRow(map)).assumingMemoryBound(to: Float32.self)
		let d = row[width / 2]
		if d.isFinite, d > 0 { onDistance?(d) }
	}
}
