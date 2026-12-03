import Foundation

/// The two update channels. Either, both, or neither.
public struct UpdateConfiguration: Sendable {
    /// The app bundle: an appcast, a verified archive, an in-place swap and a
    /// relaunch.
    public struct AppChannel: Sendable {
        public var appcastURL: URL
        public init(appcastURL: URL) { self.appcastURL = appcastURL }
    }

    /// The web layer: a signed manifest of files, downloaded into an overlay
    /// and switched in without touching the bundle.
    public struct WebChannel: Sendable {
        public var manifestURL: URL
        /// The Ed25519 public key, 32 raw bytes, that signed the manifest.
        /// Still checked so that an app built before the ML-DSA-65 key
        /// existed keeps accepting manifests; a later release, once every
        /// supported app verifies ML-DSA-65, drops this field and the
        /// requirement to publish an Ed25519 signature at all.
        public var publicKey: Data
        /// The ML-DSA-65 public key, 1952 raw bytes (FIPS 204), checked when
        /// the server also publishes a `.sig.mldsa65` signature. Needs
        /// CryptoKit's ML-DSA-65 support (macOS 26+); on an older system
        /// only the Ed25519 signature is checked, same as before this key
        /// existed.
        public var mldsa65PublicKey: Data?
        /// Where versions live. Defaults to Application Support.
        public var directory: URL?

        public init(manifestURL: URL, publicKey: Data, mldsa65PublicKey: Data? = nil, directory: URL? = nil) {
            self.manifestURL = manifestURL
            self.publicKey = publicKey
            self.mldsa65PublicKey = mldsa65PublicKey
            self.directory = directory
        }

        /// - Parameter publicKey: base64 of the 32 raw Ed25519 key bytes, as
        ///   printed by `swift Tools/sash-web-release.swift keygen`.
        /// - Parameter mldsa65PublicKey: base64 of the 1952 raw ML-DSA-65 key
        ///   bytes, as printed by
        ///   `swift Tools/sash-web-release.swift keygen-mldsa65`.
        public init(manifestURL: URL, publicKey: String, mldsa65PublicKey: String? = nil, directory: URL? = nil) {
            guard let data = Data(base64Encoded: publicKey), data.count == 32 else {
                preconditionFailure("Sash: web update public key must be 32 bytes, base64")
            }
            let mldsaData = mldsa65PublicKey.map { s in
                guard let d = Data(base64Encoded: s), d.count == 1952 else {
                    preconditionFailure("Sash: ML-DSA-65 public key must be 1952 bytes, base64")
                }
                return d
            }
            self.init(manifestURL: manifestURL, publicKey: data, mldsa65PublicKey: mldsaData, directory: directory)
        }
    }

    public var app: AppChannel?
    public var web: WebChannel?
    /// How often the automatic check may run. A manual check ignores it.
    public var checkInterval: TimeInterval
    /// Whether to check shortly after launch.
    public var checksAutomatically: Bool
    /// How long a probe session may take to reach ready before a new web
    /// layer is judged broken and rolled back.
    public var probeTimeout: Duration

    public init(app: AppChannel? = nil, web: WebChannel? = nil,
                checkInterval: TimeInterval = 24 * 3600, checksAutomatically: Bool = true,
                probeTimeout: Duration = .seconds(15)) {
        self.app = app
        self.web = web
        self.checkInterval = checkInterval
        self.checksAutomatically = checksAutomatically
        self.probeTimeout = probeTimeout
    }
}
