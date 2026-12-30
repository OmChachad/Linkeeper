//
//  SearchBookmarks.swift
//  Linkeeper
//

import AppIntents

/// Handles system-wide requests to search Linkeeper and opens the results in
/// the app's existing All Bookmarks search UI.
@available(iOS 18.0, macOS 15.0, visionOS 2.0, *)
@AssistantIntent(schema: .system.search)
struct SearchBookmarksIntent: AppIntent {
    static var searchScopes: [StringSearchScope] = [.general]

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    var criteria: StringSearchCriteria

    var searchTerm: String {
        criteria.term.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @Dependency private var navigationModel: SpotlightNavigationModel

    init() {}

    init(criteria: StringSearchCriteria) {
        self.criteria = criteria
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if os(iOS)
        if #unavailable(iOS 26.0) {
            navigationModel.showBookmarkSearchResults(for: searchTerm)
        }
        #else
        navigationModel.showBookmarkSearchResults(for: searchTerm)
        #endif

        return .result()
    }
}

#if os(iOS)
@available(iOS 26.0, *)
extension SearchBookmarksIntent: TargetContentProvidingIntent {}
#endif
