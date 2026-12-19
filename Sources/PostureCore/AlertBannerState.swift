/// What the alert banner shows: nothing, an alert, or a short "well done" after the posture was fixed.
public enum AlertBannerDisplay: Equatable {
    case hidden
    case alert(MonitorAlert)
    case praise
}

/// Decides when a cleared posture alert earns praise instead of just disappearing.
/// Praise only follows a posture alert that cleared because the posture is good again;
/// a click, the person leaving, a pause, calibration, a settings change, or a cleared sitting alert hide the banner at once.
public struct AlertBannerState {
    public private(set) var display = AlertBannerDisplay.hidden
    /// Set when a settings change reset the judgement under a showing posture alert: that alert then clears
    /// because the rules changed, and praise stays for sitting up.
    private var clearsWithoutPraise = false

    public init() {}

    /// `postureIsGood` is true only while posture is being measured and no issue lasts.
    @discardableResult
    public mutating func update(alert: MonitorAlert?, postureIsGood: Bool) -> AlertBannerDisplay {
        display = Self.next(after: display, alert: alert, postureIsGood: postureIsGood && !clearsWithoutPraise)
        // Only the posture alert that was showing at the reset is exempt; any other display ends it.
        if case .alert(.posture) = display {} else { clearsWithoutPraise = false }
        return display
    }

    /// The posture rules or the camera view changed; the alert showing now hides without praise when it clears.
    public mutating func judgementReset() {
        if case .alert(.posture) = display { clearsWithoutPraise = true }
    }

    /// The user clicked the banner away; whatever clears next is not praised.
    public mutating func dismiss() {
        display = .hidden
        clearsWithoutPraise = false
    }

    /// The praise has been shown long enough.
    public mutating func finishPraise() {
        if display == .praise { display = .hidden }
    }

    private static func next(after display: AlertBannerDisplay, alert: MonitorAlert?, postureIsGood: Bool) -> AlertBannerDisplay {
        if let alert { return .alert(alert) }
        guard postureIsGood else { return .hidden }
        switch display {
        case .alert(.posture), .praise: return .praise
        case .alert(.sittingTooLong), .hidden: return .hidden
        }
    }
}
