import Foundation

extension Manager: KinescopeConfigurable {

    func setConfig(_ config: KinescopeConfig) {
        self.config = config
        // The downloaders own background sessions with fixed identifiers and the screens subscribed to them.
        // A later setConfig (a new token) keeps them: a second session with the same identifier is not valid,
        // and replacing a downloader dropped its subscribers and in-flight downloads.
        if drmFactory == nil {
            drmFactory = DefaultDataProtectionHandlerFactory(service: DataProtectionNetworkService(transport: Transport()))
        }
        if assetDownloader == nil {
            assetDownloader = AssetDownloader(fileService: FileNetworkService(downloadIdentifier: "assets"),
                                              assetLinksService: AssetLinksLocalService(config: config))
        }
        if attachmentDownloader == nil {
            attachmentDownloader = AttachmentDownloader(fileService: FileNetworkService(downloadIdentifier: "attachments"))
        }
        if videoDownloader == nil {
            videoDownloader = VideoDownloader(videoPathsStorage: VideoPathsUDStorage(),
                                              assetService: AssetNetworkService(drmFactory: drmFactory))
        }
        self.inspector = Inspector(videosService: VideosNetworkService(transport: Transport(),
                                                                       config: config))
        self.analyticFactory = AnalyticHandler(service: AnalyticsProxyService(wrappedServices: [
            AnalyticsNetworkService(transport: Transport(), config: config),
            AnalyticsLoggingService()
        ]))

    }
    
    func setAnalytics(delegate: any KinescopeAnalyticsDelegate) {
        Kinescope.analyticDelegate = delegate
    }

    func set(logger: KinescopeLogging, levels: [KinescopeLoggingLevel]) {
        self.logger = KinescopeLogger(logger: logger, levels: levels)
    }

}
