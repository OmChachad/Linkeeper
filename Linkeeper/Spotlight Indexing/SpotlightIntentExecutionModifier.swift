//
//  SpotlightIntentExecutionModifier.swift
//  Linkeeper
//

import SwiftUI

struct SpotlightIntentExecutionModifier: ViewModifier {
    let openBookmark: @MainActor (UUID) -> Void
    let openFolder: @MainActor (UUID) -> Void
    let showBookmarkSearch: @MainActor (String) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            content
                .onAppIntentExecution(OpenBookmarkIntent.self) { intent in
                    openBookmark(intent.target.id)
                }
                .onAppIntentExecution(OpenFolderIntent.self) { intent in
                    openFolder(intent.target.id)
                }
                .onAppIntentExecution(SearchBookmarksIntent.self) { intent in
                    showBookmarkSearch(intent.searchTerm)
                }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
