//
//  CreateBookmark.swift
//  Linkeeper
//
//  Created by Om Chachad on 1/23/25.
//

import Foundation
import AppIntents

@available(iOS 16.0, macOS 13.0, visionOS 1.0, *)
struct BookmarkURLIntent: AppIntent {
    static let title: LocalizedStringResource = "Save Bookmark"

    @Parameter(title: "Title")
    var name: String?
    @Parameter(
        title: "URL",
        requestValueDialog: "What link would you like to save?"
    )
    var url: URL

    init() {}
    
    func perform() async throws -> some IntentResult & ReturnsValue<LinkeeperBookmarkEntity> & ProvidesDialog {
        do {
            if let name {
                if let bookmarkEntity = try await AddBookmark(bookmarkTitle: name, url: url).perform().value {
                    return .result(
                        value: bookmarkEntity,
                        dialog: "Saved \(bookmarkEntity.name) to Linkeeper."
                    )
                }
            } else {
                if let bookmarkEntity = try await AddBookmark(url: url).perform().value {
                    return .result(
                        value: bookmarkEntity,
                        dialog: "Saved \(bookmarkEntity.name) to Linkeeper."
                    )
                }
            }
            
            throw CustomError.message("Could not create bookmark.")
        } catch {
            throw error
        }
    }
}

@available(iOS 18.0, macOS 15.0, visionOS 2.0, *)
extension BookmarkURLIntent: AssistantSchemaIntent {
    static let __assistantSchemaIntent = AssistantSchema(.browser.bookmarkURL)
}
