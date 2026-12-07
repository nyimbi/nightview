import Foundation
import Observation

enum ComputeBackend: String, CaseIterable, Codable {
	case metal
	case accelerate
}

enum DepthStyle: String, CaseIterable, Codable {
	case heatmap
	case grayscale
	case contour
}

enum Verbosity: String, CaseIterable, Codable {
	case brief
	case normal
	case detailed
}

@Observable
final class UserSettings {
	private let defaults: UserDefaults

	var mode: String {
		didSet { defaults.set(mode, forKey: "mode") }
	}
	var speechEnabled: Bool {
		didSet { defaults.set(speechEnabled, forKey: "speechEnabled") }
	}
	var hapticsEnabled: Bool {
		didSet { defaults.set(hapticsEnabled, forKey: "hapticsEnabled") }
	}
	var tonesEnabled: Bool {
		didSet { defaults.set(tonesEnabled, forKey: "tonesEnabled") }
	}
	var alertDistanceMeters: Float {
		didSet { defaults.set(alertDistanceMeters, forKey: "alertDistanceMeters") }
	}
	var urgentDistanceMeters: Float {
		didSet { defaults.set(urgentDistanceMeters, forKey: "urgentDistanceMeters") }
	}
	var verbosity: Verbosity {
		didSet { defaults.set(verbosity.rawValue, forKey: "verbosity") }
	}
	var depthStyle: DepthStyle {
		didSet { defaults.set(depthStyle.rawValue, forKey: "depthStyle") }
	}
	var rgbBlendEnabled: Bool {
		didSet { defaults.set(rgbBlendEnabled, forKey: "rgbBlendEnabled") }
	}
	var rawDepthFilterDisabled: Bool {
		didSet { defaults.set(rawDepthFilterDisabled, forKey: "rawDepthFilterDisabled") }
	}
	var showConfidence: Bool {
		didSet { defaults.set(showConfidence, forKey: "showConfidence") }
	}
	var computeBackend: ComputeBackend {
		didSet { defaults.set(computeBackend.rawValue, forKey: "computeBackend") }
	}
	var outdoorRouteCuesEnabled: Bool {
		didSet { defaults.set(outdoorRouteCuesEnabled, forKey: "outdoorRouteCuesEnabled") }
	}
	var outdoorHazardSensitivity: String {
		didSet { defaults.set(outdoorHazardSensitivity, forKey: "outdoorHazardSensitivity") }
	}
	var acousticsEnabled: Bool {
		didSet { defaults.set(acousticsEnabled, forKey: "acousticsEnabled") }
	}
	var barometerEnabled: Bool {
		didSet { defaults.set(barometerEnabled, forKey: "barometerEnabled") }
	}
	var watchEnabled: Bool {
		didSet { defaults.set(watchEnabled, forKey: "watchEnabled") }
	}
	var trueDepthEnabled: Bool {
		didSet { defaults.set(trueDepthEnabled, forKey: "trueDepthEnabled") }
	}
	var anchorsEnabled: Bool {
		didSet { defaults.set(anchorsEnabled, forKey: "anchorsEnabled") }
	}

	init(defaults: UserDefaults = .standard) {
		self.defaults = defaults
		self.mode = defaults.string(forKey: "mode") ?? "awareness"
		self.speechEnabled = defaults.object(forKey: "speechEnabled") as? Bool ?? true
		self.hapticsEnabled = defaults.object(forKey: "hapticsEnabled") as? Bool ?? true
		self.tonesEnabled = defaults.object(forKey: "tonesEnabled") as? Bool ?? false
		self.alertDistanceMeters = defaults.object(forKey: "alertDistanceMeters") as? Float ?? Defaults.alertDistanceMeters
		self.urgentDistanceMeters = defaults.object(forKey: "urgentDistanceMeters") as? Float ?? Defaults.urgentDistanceMeters
		self.verbosity = Verbosity(rawValue: defaults.string(forKey: "verbosity") ?? "brief") ?? .brief
		self.depthStyle = DepthStyle(rawValue: defaults.string(forKey: "depthStyle") ?? "heatmap") ?? .heatmap
		self.rgbBlendEnabled = defaults.object(forKey: "rgbBlendEnabled") as? Bool ?? false
		self.rawDepthFilterDisabled = defaults.object(forKey: "rawDepthFilterDisabled") as? Bool ?? false
		self.showConfidence = defaults.object(forKey: "showConfidence") as? Bool ?? false
		self.computeBackend = ComputeBackend(rawValue: defaults.string(forKey: "computeBackend") ?? "metal") ?? .metal
		self.outdoorRouteCuesEnabled = defaults.object(forKey: "outdoorRouteCuesEnabled") as? Bool ?? true
		self.outdoorHazardSensitivity = defaults.string(forKey: "outdoorHazardSensitivity") ?? "medium"
		self.acousticsEnabled = defaults.object(forKey: "acousticsEnabled") as? Bool ?? true
		self.barometerEnabled = defaults.object(forKey: "barometerEnabled") as? Bool ?? true
		self.watchEnabled = defaults.object(forKey: "watchEnabled") as? Bool ?? false
		self.trueDepthEnabled = defaults.object(forKey: "trueDepthEnabled") as? Bool ?? false
		self.anchorsEnabled = defaults.object(forKey: "anchorsEnabled") as? Bool ?? false
	}
}