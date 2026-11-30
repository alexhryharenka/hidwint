/// "When this app becomes active, switch to this layout."
public struct AppLayoutRule: Sendable, Codable, Hashable, Identifiable {
    public let bundleID: String
    public var appName: String
    public var layoutID: LayoutID

    public var id: String { bundleID }

    public init(bundleID: String, appName: String, layoutID: LayoutID) {
        self.bundleID = bundleID
        self.appName = appName
        self.layoutID = layoutID
    }
}
