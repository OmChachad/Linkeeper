//
//  DeleteBookmarks.swift
//  Linkeeper
//
//  Created by Om Chachad on 29/05/23.
//

import Foundation
import AppIntents

@available(iOS 16.0, macOS 13.0, visionOS 1.0, *)
struct DeleteBookmarksIntent: AppIntent {

    // Title of the action in the Shortcuts app
    static var title: LocalizedStringResource = "Delete Bookmarks"
    // Description of the action in the Shortcuts app
    static var description: IntentDescription = IntentDescription("Permanently deletes the selected bookmarks from all your iCloud devices.", categoryName: "Edit")

    @Parameter(title: "Bookmarks", requestValueDialog: "Which bookmarks would you like to delete?")
    var entities: [LinkeeperBookmarkEntity]

    @Parameter(title: "Confirm Before Deleting", description: "Ask for confirmation before deleting the selected bookmarks.", default: true)
    var confirmBeforeDeleting: Bool

    static var parameterSummary: some ParameterSummary {
        When(\DeleteBookmarksIntent.$confirmBeforeDeleting, .equalTo, false, {
            Summary("Immediately delete \(\.$entities)") {
                \.$confirmBeforeDeleting
            }
        }, otherwise: {
            Summary("Delete \(\.$entities)") {
                \.$confirmBeforeDeleting
            }
        })
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let bookmarks = Set(entities)
        guard !bookmarks.isEmpty else {
            return .result(dialog: "No bookmarks to delete.")
        }

        let singleBookmark = bookmarks.count == 1 ? bookmarks.first : nil
        if confirmBeforeDeleting {
            let prompt: IntentDialog = if let singleBookmark {
                "Are you sure you want to delete the bookmark titled \"\(singleBookmark.title)\"?"
            } else {
                "Are you sure you want to delete these \(bookmarks.count) bookmarks?"
            }
            try await requestConfirmation(
                result: .result(dialog: prompt),
                confirmationActionName: .custom(
                    acceptLabel: "Delete",
                    acceptAlternatives: ["Yes"],
                    denyLabel: "Cancel",
                    denyAlternatives: ["No"],
                    destructive: true
                )
            )
        }

        let namesByID = Dictionary(uniqueKeysWithValues: bookmarks.map { ($0.id, $0.name) })
        let indexer = SpotlightIndexer.shared
        indexer.observeCurrentStore()
        let deletion = try await BookmarksManager.shared.deleteBookmarksAndSave(namesByID)
        indexer.scheduleBookmarkRemoval(deletion.deletedBookmarkIDs, affectedFolderIDs: deletion.affectedFolderIDs)
        reloadAllWidgets()

        let dialog: IntentDialog = if let singleBookmark {
            "Deleted \(singleBookmark.name) from Linkeeper."
        } else {
            "Deleted \(bookmarks.count) bookmarks from Linkeeper."
        }
        return .result(dialog: dialog)
    }
}
