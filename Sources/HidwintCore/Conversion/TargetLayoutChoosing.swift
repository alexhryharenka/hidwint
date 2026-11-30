/// Strategy that decides which layout text should be converted into.
///
/// Phase 1 uses `ScriptPreferenceTargetChooser`; the language detector of the
/// automatic mode plugs in here as another implementation.
@MainActor
public protocol TargetLayoutChoosing: AnyObject {
    func chooseTarget(for text: String, typedIn source: KeyboardLayout, among layouts: [KeyboardLayout])
        -> KeyboardLayout?
}
