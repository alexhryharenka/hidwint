import Foundation

/// Recognises two quick Shift taps with nothing else pressed in between.
///
/// Feed it every `KeyEvent`; it returns `true` on the event that completes the gesture.
@MainActor
public final class DoubleShiftDetector {
    private let maxGap: TimeInterval
    private let maxHold: TimeInterval

    private var firstDownAt: TimeInterval?
    private var firstUpAt: TimeInterval?
    private var secondDownAt: TimeInterval?

    public init(maxGap: TimeInterval = Tuning.doubleShiftMaxGap, maxHold: TimeInterval = Tuning.shiftTapMaxHold) {
        self.maxGap = maxGap
        self.maxHold = maxHold
    }

    public func handle(_ event: KeyEvent, at time: TimeInterval) -> Bool {
        switch event {
        case .shift(isDown: true):
            shiftPressed(at: time)
            return false
        case .shift(isDown: false):
            return shiftReleased(at: time)
        default:
            reset()
            return false
        }
    }

    private func shiftPressed(at time: TimeInterval) {
        if let firstUpAt, time - firstUpAt <= maxGap {
            secondDownAt = time
        } else {
            reset()
            firstDownAt = time
        }
    }

    private func shiftReleased(at time: TimeInterval) -> Bool {
        if let secondDownAt {
            let isTap = time - secondDownAt <= maxHold
            reset()
            return isTap
        }
        if let firstDownAt, time - firstDownAt <= maxHold {
            firstUpAt = time
        } else {
            reset()
        }
        return false
    }

    private func reset() {
        firstDownAt = nil
        firstUpAt = nil
        secondDownAt = nil
    }
}
