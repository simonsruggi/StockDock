import SwiftUI

extension View {
    /// Applies the language chosen in Settings. Sheets need it on their content:
    /// SwiftUI doesn't carry `\.locale` into them, so they'd use the system's.
    func appLanguage(_ storage: StorageService) -> some View {
        environment(\.locale, Locale(identifier: storage.appLanguage))
    }
}
