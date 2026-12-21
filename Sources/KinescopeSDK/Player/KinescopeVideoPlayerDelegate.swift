//
//  KinescopeVideoPlayerDelegate.swift
//  KinescopeSDK
//
//  Created by Artemii Shabanov on 22.04.2021.
//

import UIKit
import AVFoundation

public protocol KinescopeVideoPlayerDelegate: AnyObject {
    /// Triggered on successfull play action
    func playerDidPlay()
    /// Triggered on video load finish with error(error == nil means no error)
    func playerDidLoadVideo(error: Error?)
    /// Triggered on pause action
    func playerDidPause()
    /// Triggered on stop action
    func playerDidStop()
    /// Triggered on AVPlayer playback position change
    func player(playbackPositionMovedTo time: TimeInterval)
    /// Triggered on AVPlayer buffer position change
    func player(playbackBufferMovedTo time: TimeInterval)
    /// Triggered on AVPlayer status change
    func player(changedStatusTo status: AVPlayer.Status)
    /// Triggered on AVPlayer item status change
    func player(changedItemStatusTo status: AVPlayerItem.Status)
    /// Triggered on AVPlayer TimeControlStatus change
    func player(changedTimeControlStatusTo status: AVPlayer.TimeControlStatus)
    /// Triggered on AVPlayer PresentationSize change
    func player(changedPresentationSizeTo size: CGSize)
    /// Triggered on force seek to time
    func player(didSeekTo time: TimeInterval)
    /// Triggered on scrabbing along timeline
    func player(timelinePositionMovedTo position: Double)
    /// Triggered on fast forward action
    func player(didFastForwardTo time: TimeInterval)
    /// Triggered on fast backward action
    func player(didFastBackwardTo time: TimeInterval)
    /// Triggered on quality change
    func player(changedQualityTo quality: String)
    /// Triggered on custom option button selected in options menu
    func player(didSelectCustomOptionWith optionId: AnyHashable, anchoredAt view: UIView)
    /// Triggered when video played to the end
    func playerDidFinishPlaying()
    /// Triggered when playback is stuck in buffering for 15 seconds without progress.
    /// Player pauses itself and shows error overlay with retry button.
    func playerDidStall()
    /// Triggered when user selected item in playlist menu. Host app should load selected video.
    func player(didSelectPlaylistItem item: KinescopePlaylistItem)
    /// Triggered when the player has opened fullscreen: by the button, by rotation or by `enterFullscreen()`
    func playerDidEnterFullscreen()
    /// Triggered when the player has closed fullscreen
    func playerDidExitFullscreen()
    func player(lostInlineContainerOf view: KinescopePlayerView)
    /// Triggered when the caption search opened over the player: a host can hide its own buttons drawn over the video
    func playerDidOpenCaptionSearch()
    /// Triggered when the caption search closed, by its cross or because the player was torn down
    func playerDidCloseCaptionSearch()
}

public extension KinescopeVideoPlayerDelegate {
    func playerDidPlay() { }
    func playerDidLoadVideo(error: Error?) { }
    func playerDidPause() { }
    func playerDidStop() { }
    func player(playbackPositionMovedTo time: TimeInterval) { }
    func player(playbackBufferMovedTo time: TimeInterval) { }
    func player(changedStatusTo status: AVPlayer.Status) { }
    func player(changedItemStatusTo status: AVPlayerItem.Status) { }
    func player(changedTimeControlStatusTo status: AVPlayer.TimeControlStatus) { }
    func player(changedPresentationSizeTo size: CGSize) { }
    func player(didSeekTo time: TimeInterval) { }
    func player(timelinePositionMovedTo position: Double) { }
    func player(didFastForwardTo time: TimeInterval) { }
    func player(didFastBackwardTo time: TimeInterval) { }
    func player(changedQualityTo quality: String) { }
    func player(didSelectCustomOptionWith optionId: AnyHashable, anchoredAt view: UIView) { }
    func playerDidFinishPlaying() { }
    func playerDidStall() { }
    func player(didSelectPlaylistItem item: KinescopePlaylistItem) { }
    func playerDidEnterFullscreen() { }
    func playerDidExitFullscreen() { }
    func player(lostInlineContainerOf view: KinescopePlayerView) { }
    func playerDidOpenCaptionSearch() { }
    func playerDidCloseCaptionSearch() { }
}
