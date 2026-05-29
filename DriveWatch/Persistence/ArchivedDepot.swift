import Foundation

protocol ArchiveDepot {
    func stash(_ archive: CockpitArchive)
    func recordDashStorage(url: String, mode: String)
    func markPrimedFlag()
    func revive() -> CockpitArchive
}

final class ArchivedDepot: ArchiveDepot {
    
    private let fm = FileManager.default
    private let storageDir: URL
    private let homeStore: UserDefaults
    private let suiteStore: UserDefaults
    
    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.storageDir = docs.appendingPathComponent("DriveCockpit", isDirectory: true)
        if !fm.fileExists(atPath: storageDir.path) {
            try? fm.createDirectory(at: storageDir, withIntermediateDirectories: true)
        }
        
        self.homeStore = UserDefaults.standard
        self.suiteStore = UserDefaults(suiteName: CockpitGlossary.suiteCockpit) ?? .standard
    }
    
    private var primaryURL: URL {
        storageDir.appendingPathComponent(CockpitGlossary.depotPrimary)
    }
    
    private var backupURL: URL {
        storageDir.appendingPathComponent(CockpitGlossary.depotBackup)
    }
    
    func stash(_ archive: CockpitArchive) {
        let veiled = VeiledArchive(
            odometer: veilDict(archive.odometer),
            routes: veilDict(archive.routes),
            dashURL: archive.dashURL,
            dashMode: archive.dashMode,
            unstarted: archive.unstarted,
            consentBuckled: archive.consentBuckled,
            consentEjected: archive.consentEjected,
            consentStampedAt: archive.consentStampedAt
        )
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        
        do {
            let data = try encoder.encode(veiled)
            
            if fm.fileExists(atPath: primaryURL.path) {
                try? fm.removeItem(at: backupURL)
                try? fm.copyItem(at: primaryURL, to: backupURL)
            }
            
            try data.write(to: primaryURL, options: .atomic)
        } catch {
        }
    }
    
    func recordDashStorage(url: String, mode: String) {
        suiteStore.set(url, forKey: CockpitDictKey.dashURL)
        homeStore.set(url, forKey: CockpitDictKey.dashURL)
        suiteStore.set(mode, forKey: CockpitDictKey.dashMode)
    }
    
    func markPrimedFlag() {
        suiteStore.set(true, forKey: CockpitDictKey.primed)
        homeStore.set(true, forKey: CockpitDictKey.primed)
    }
    
    func revive() -> CockpitArchive {
        if let archive = tryReadFile(primaryURL) {
            return archive
        }
        if let archive = tryReadFile(backupURL) {
            return archive
        }
        return fromDefaults()
    }
    
    private func tryReadFile(_ url: URL) -> CockpitArchive? {
        guard fm.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        
        guard let veiled = try? decoder.decode(VeiledArchive.self, from: data) else {
            return nil
        }
        
        return CockpitArchive(
            odometer: unveilDict(veiled.odometer),
            routes: unveilDict(veiled.routes),
            dashURL: veiled.dashURL,
            dashMode: veiled.dashMode,
            unstarted: veiled.unstarted,
            consentBuckled: veiled.consentBuckled,
            consentEjected: veiled.consentEjected,
            consentStampedAt: veiled.consentStampedAt
        )
    }
    
    private func fromDefaults() -> CockpitArchive {
        let dashURL = homeStore.string(forKey: CockpitDictKey.dashURL)
            ?? suiteStore.string(forKey: CockpitDictKey.dashURL)
        let dashMode = suiteStore.string(forKey: CockpitDictKey.dashMode)
        let primed = suiteStore.bool(forKey: CockpitDictKey.primed)
        
        return CockpitArchive(
            odometer: [:], routes: [:],
            dashURL: dashURL, dashMode: dashMode,
            unstarted: !primed,
            consentBuckled: false, consentEjected: false, consentStampedAt: nil
        )
    }
    
    private func veilDict(_ dict: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (k, v) in dict { result[k] = veil(v) }
        return result
    }
    
    private func unveilDict(_ dict: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (k, v) in dict { result[k] = unveil(v) ?? v }
        return result
    }
    
    private func veil(_ input: String) -> String {
        let b64 = Data(input.utf8).base64EncodedString()
        return b64
            .replacingOccurrences(of: "+", with: ".")
            .replacingOccurrences(of: "/", with: "_")
    }
    
    private func unveil(_ input: String) -> String? {
        let b64 = input
            .replacingOccurrences(of: ".", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        guard let data = Data(base64Encoded: b64),
              let text = String(data: data, encoding: .utf8) else { return nil }
        return text
    }
}

struct VeiledArchive: Codable {
    let odometer: [String: String]
    let routes: [String: String]
    let dashURL: String?
    let dashMode: String?
    let unstarted: Bool
    let consentBuckled: Bool
    let consentEjected: Bool
    let consentStampedAt: Date?
}
