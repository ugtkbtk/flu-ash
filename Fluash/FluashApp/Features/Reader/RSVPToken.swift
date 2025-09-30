import Foundation
import UIKit

public enum TokenKind: Equatable {
    case word(String)
    case figure(UIImage)
    case equation(String)
}

public struct RSVPToken: Identifiable, Equatable {
    public let id = UUID()
    public let kind: TokenKind
    public let baseDuration: TimeInterval
    public var dwellOverride: TimeInterval?

    public init(kind: TokenKind, baseDuration: TimeInterval, dwellOverride: TimeInterval?) {
        self.kind = kind
        self.baseDuration = baseDuration
        self.dwellOverride = dwellOverride
    }
}
