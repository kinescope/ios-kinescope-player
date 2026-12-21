//
//  KinescopeControlPanelConfiguration.swift
//  KinescopeSDK
//
//  Created by Никита Коробейников on 30.03.2021.
//

import UIKit

/// Appearence preferences for control panel with timeline and settings buttons
public struct KinescopeControlPanelConfiguration {

    let tintColor: UIColor
    let backgroundColor: UIColor
    let preferedHeight: CGFloat
    let hideOnPlayTimeout: TimeInterval?
    let timeIndicator: KinescopePlayerTimeindicatorConfiguration
    let liveIndicator: KinescopeLiveIndicatorConfiguration
    let timeline: KinescopePlayerTimelineConfiguration
    let optionsMenu: KinescopePlayerOptionsConfiguration
    let showsTimeline: Bool
    let showsTimeIndicator: Bool
    /// Seconds after which the buttons opened with "…" fold back when nobody uses them. `nil` keeps them open.
    let optionsCollapseTimeout: TimeInterval?

    /// - parameter tintColor: Tint Color of buttons and controls
    /// - parameter backgroundColor: Background color of panel
    /// - parameter preferedHeight: Height of control panel in points.
    /// - parameter hideOnPlayTimeout: Can hide control panel when video is playing some time.
    /// Require value in seconds. Do not use big values.
    /// Set `nil` to keep control panel always visible.
    /// - parameter timeIndicator: Appearence preferences for live indicator
    /// - parameter timeIndicator: Appearance of current tme indicator
    /// - parameter timeline: Appearance of timeline
    /// - parameter options: Appearance of expandable options menu
    /// - parameter showsTimeline: Show the seek bar
    /// - parameter showsTimeIndicator: Show current time and duration
    public init(tintColor: UIColor,
                backgroundColor: UIColor,
                preferedHeight: CGFloat,
                hideOnPlayTimeout: TimeInterval?,
                liveIndicator: KinescopeLiveIndicatorConfiguration,
                timeIndicator: KinescopePlayerTimeindicatorConfiguration,
                timeline: KinescopePlayerTimelineConfiguration,
                optionsMenu: KinescopePlayerOptionsConfiguration,
                showsTimeline: Bool = true,
                showsTimeIndicator: Bool = true,
                optionsCollapseTimeout: TimeInterval? = 5) {
        self.tintColor = tintColor
        self.backgroundColor = backgroundColor
        self.preferedHeight = preferedHeight
        self.hideOnPlayTimeout = hideOnPlayTimeout
        self.liveIndicator = liveIndicator
        self.timeIndicator = timeIndicator
        self.timeline = timeline
        self.optionsMenu = optionsMenu
        self.showsTimeline = showsTimeline
        self.showsTimeIndicator = showsTimeIndicator
        self.optionsCollapseTimeout = optionsCollapseTimeout
    }
}

// MARK: - Defaults

public extension KinescopeControlPanelConfiguration {
    
    static func builder() -> KinescopeControlPanelConfigurationBuilder {
        .init(configuration: .default)
    }

    static let `default`: KinescopeControlPanelConfiguration = .init(
        tintColor: .white,
        backgroundColor: .clear,
        preferedHeight: 52,
        hideOnPlayTimeout: 3,
        liveIndicator: .default,
        timeIndicator: .default,
        timeline: .default,
        optionsMenu: .default
    )

}

// MARK: - Builder

public class KinescopeControlPanelConfigurationBuilder {
    private var tintColor: UIColor
    private var backgroundColor: UIColor
    private var preferedHeight: CGFloat
    private var hideOnPlayTimeout: TimeInterval?
    private var liveIndicator: KinescopeLiveIndicatorConfiguration
    private var timeIndicator: KinescopePlayerTimeindicatorConfiguration
    private var timeline: KinescopePlayerTimelineConfiguration
    private var optionsMenu: KinescopePlayerOptionsConfiguration
    private var showsTimeline: Bool
    private var showsTimeIndicator: Bool
    private var optionsCollapseTimeout: TimeInterval?

    public init(configuration: KinescopeControlPanelConfiguration = .default) {
        self.tintColor = configuration.tintColor
        self.backgroundColor = configuration.backgroundColor
        self.preferedHeight = configuration.preferedHeight
        self.hideOnPlayTimeout = configuration.hideOnPlayTimeout
        self.liveIndicator = configuration.liveIndicator
        self.timeIndicator = configuration.timeIndicator
        self.timeline = configuration.timeline
        self.optionsMenu = configuration.optionsMenu
        self.showsTimeline = configuration.showsTimeline
        self.showsTimeIndicator = configuration.showsTimeIndicator
        self.optionsCollapseTimeout = configuration.optionsCollapseTimeout
    }

    public func setTintColor(_ color: UIColor) -> Self {
        self.tintColor = color
        return self
    }

    public func setBackgroundColor(_ color: UIColor) -> Self {
        self.backgroundColor = color
        return self
    }

    public func setPreferedHeight(_ height: CGFloat) -> Self {
        self.preferedHeight = height
        return self
    }

    public func setHideOnPlayTimeout(_ timeout: TimeInterval?) -> Self {
        self.hideOnPlayTimeout = timeout
        return self
    }

    public func setLiveIndicator(_ configuration: KinescopeLiveIndicatorConfiguration) -> Self {
        self.liveIndicator = configuration
        return self
    }

    public func setTimeIndicator(_ configuration: KinescopePlayerTimeindicatorConfiguration) -> Self {
        self.timeIndicator = configuration
        return self
    }

    public func setTimeline(_ configuration: KinescopePlayerTimelineConfiguration) -> Self {
        self.timeline = configuration
        return self
    }

    public func setOptionsMenu(_ configuration: KinescopePlayerOptionsConfiguration) -> Self {
        self.optionsMenu = configuration
        return self
    }

    /// Show the seek bar. `true` by default.
    public func setShowsTimeline(_ shows: Bool) -> Self {
        self.showsTimeline = shows
        return self
    }

    /// Show current time and duration. `true` by default. The live badge does not depend on it.
    public func setShowsTimeIndicator(_ shows: Bool) -> Self {
        self.showsTimeIndicator = shows
        return self
    }

    /// Seconds after which the buttons opened with "…" fold back when nobody uses them. 5 by default,
    /// `nil` keeps them open until "…" is tapped again. An open settings page holds them open.
    public func setOptionsCollapseTimeout(_ timeout: TimeInterval?) -> Self {
        self.optionsCollapseTimeout = timeout
        return self
    }

    public func build() -> KinescopeControlPanelConfiguration {
        return .init(tintColor: tintColor,
                     backgroundColor: backgroundColor,
                     preferedHeight: preferedHeight,
                     hideOnPlayTimeout: hideOnPlayTimeout,
                     liveIndicator: liveIndicator,
                     timeIndicator: timeIndicator,
                     timeline: timeline,
                     optionsMenu: optionsMenu,
                     showsTimeline: showsTimeline,
                     showsTimeIndicator: showsTimeIndicator,
                     optionsCollapseTimeout: optionsCollapseTimeout)
    }
}
