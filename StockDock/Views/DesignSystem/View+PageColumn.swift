import SwiftUI

extension View {
    /// The shared content column: gutter padding, bottom padding, centered
    /// max-width matching `PageHeader`, so cards line up with the title. Apply to the root VStack inside a page's ScrollView.
    func pageColumn() -> some View {
        self
            .padding(.horizontal, DS.gutter)
            .padding(.bottom, DS.gutter)
            .frame(maxWidth: DS.contentMaxWidth + DS.gutter * 2, alignment: .leading)
            .frame(maxWidth: .infinity)
    }
}
