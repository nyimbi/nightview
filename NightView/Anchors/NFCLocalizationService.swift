import Foundation
#if canImport(CoreNFC)
import CoreNFC
#endif

final class NFCLocalizationService: NSObject {
	var onAnchorID: ((String) -> Void)?

	func scan() {
		#if canImport(CoreNFC)
		guard NFCNDEFReaderSession.readingAvailable else { return }
		let session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
		session.begin()
		#endif
	}
}

#if canImport(CoreNFC)
extension NFCLocalizationService: NFCNDEFReaderSessionDelegate {
	func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {}
	func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
		for message in messages {
			for record in message.records {
				if let payload = String(data: record.payload, encoding: .utf8) {
					onAnchorID?(payload)
				}
			}
		}
	}
}
#endif
