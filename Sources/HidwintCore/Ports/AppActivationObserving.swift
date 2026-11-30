/// Notifies when another application becomes frontmost.
@MainActor
public protocol AppActivationObserving: AnyObject {
    func start(onActivate: @escaping @MainActor (_ bundleID: String) -> Void)
    func stop()
}
