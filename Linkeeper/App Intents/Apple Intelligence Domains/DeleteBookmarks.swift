//
//  DeleteBookmarks.swift
//  Linkeeper
//
//  Created by Om Chachad on 1/23/25.
//

import Foundation
import AppIntents

@available(iOS 18.0, macOS 15.0, visionOS 2.0, *)
struct DeleteBookmarksIntent: DeleteIntent, DeprecatedAppIntent {
    static let title: LocalizedStringResource = "Delete Bookmarks"
    static let deprecation = IntentDeprecation(replacedBy: DeleteBookmark.self)

    @Parameter(title: "Bookmarks", default: [])
    var entities: [LinkeeperBookmarkEntity]
    
    func perform() async throws -> some IntentResult {
        if !entities.isEmpty {
            var intent = DeleteBookmark()
            intent.entities = entities
            intent.confirmBeforeDeleting = false
            _ = try await intent.perform()
        }
        return .result()
    }
}
