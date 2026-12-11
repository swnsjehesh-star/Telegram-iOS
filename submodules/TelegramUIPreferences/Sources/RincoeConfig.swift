import Foundation
import SwiftSignalKit

public final class RincoeConfig {
    public static let shared = RincoeConfig()
    private let defaults = UserDefaults.standard

    public let stateUpdated = ValuePromise<Int>(0, ignoreRepeated: false)
    private var version = 0

    public func notifyUpdated() {
        version += 1
        stateUpdated.set(version)
    }

    public var customPhone: String? {
        get { defaults.string(forKey: "rincoe.customPhone") }
        set { defaults.set(newValue, forKey: "rincoe.customPhone"); notifyUpdated() }
    }

    public var isCollectiblePhone: Bool {
        get { defaults.bool(forKey: "rincoe.isCollectiblePhone") }
        set { defaults.set(newValue, forKey: "rincoe.isCollectiblePhone"); notifyUpdated() }
    }

    public var visualXP: Int {
        get { defaults.integer(forKey: "rincoe.visualXP") }
        set { defaults.set(newValue, forKey: "rincoe.visualXP"); notifyUpdated() }
    }

    public var visualLevel: Int {
        return min(100, max(1, (visualXP / 1000) + 1))
    }

    public var visualStarsBalance: Int64 {
        get { Int64(defaults.integer(forKey: "rincoe.visualStars")) }
        set { defaults.set(Int(newValue), forKey: "rincoe.visualStars"); notifyUpdated() }
    }

    public var useVisualBalanceForFriendGifts: Bool {
        get { defaults.bool(forKey: "rincoe.friendGiftsVisualBalance") }
        set { defaults.set(newValue, forKey: "rincoe.friendGiftsVisualBalance"); notifyUpdated() }
    }
}