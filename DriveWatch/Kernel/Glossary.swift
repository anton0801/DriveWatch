import Foundation

enum CockpitGlossary {
    static let appCode = "6772566871"
    static let trackerKey = "DK3gwepYXuZBiueBRZKA4M"
    static let suiteCockpit = "group.drivewatch.cockpit"
    static let cookieDash = "drivewatch_dash"
    static let backendHarbor = "https://driivewatch.com/config.php"    
    static let depotPrimary = "dw_depot_primary.bin"
    static let depotBackup = "dw_depot_backup.bin"
}

enum CockpitDictKey {
    static let dashURL = "dw_dash_url"
    static let dashMode = "dw_dash_mode"
    static let primed = "dw_primed"
    
    static let pushURL = "temp_url"
    static let fcm = "fcm_token"
    static let push = "push_token"
}

extension Notification.Name {
    static let attributionArrived = Notification.Name("ConversionDataReceived")
    static let deeplinksArrived = Notification.Name("deeplink_values")
    static let pushURLTriggered = Notification.Name("LoadTempURL")
}
