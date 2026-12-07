import AVFoundation

enum CameraAuthorization {
	static func status() -> AVAuthorizationStatus {
		AVCaptureDevice.authorizationStatus(for: .video)
	}

	static func request() async -> Bool {
		await AVCaptureDevice.requestAccess(for: .video)
	}
}
