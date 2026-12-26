//
//  DeleteBookmark.swift
//  Linkeeper
//
//  Created by Om Chachad on 29/05/23.
//

import Foundation
import AppIntents

@available(iOS 16.0, macOS 13.0, visionOS 1.0, *)
struct DeleteBookmark: DeleteIntent {
    
    // Title of the action in the Shortcuts app
    static var title: LocalizedStringResource = "Delete Bookmark"
    // Description of the action in the Shortcuts app
    static var description: IntentDescription = IntentDescription("Permanently deletes the Bookmark from all your iCloud devices.", categoryName: "Edit")
    
    @Parameter(title: "Bookmark", description: "The bookmark to be deleted from your collection.", requestValueDialog: IntentDialog("Which bookmark would you like to delete?"))
    var bookmark: LinkeeperBookmarkEntity?

    @Parameter(title: "Bookmarks", default: [])
    var entities: [LinkeeperBookmarkEntity]
    
    @Parameter(title: "Confirm Before Deleting", description: "If toggled, you will need to confirm before the book is deleted", default: true)
    var confirmBeforeDeleting: Bool?
    
    static var parameterSummary: some ParameterSummary {
        When(\DeleteBookmark.$confirmBeforeDeleting, .equalTo, false, {
            Summary("Immediately delete \(\.$bookmark)") {
                \.$confirmBeforeDeleting
                \.$entities
            }
        }, otherwise: {
            Summary("Delete \(\.$bookmark)") {
                \.$confirmBeforeDeleting
                \.$entities
            }
        })
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let selection: [LinkeeperBookmarkEntity]
        if !entities.isEmpty {
            selection = entities
        } else if let bookmark {
            selection = [bookmark]
        } else {
            throw $bookmark.needsValueError("Which bookmark would you like to delete?")
        }

        let bookmarks = Set(selection)
        let singleBookmark = bookmarks.count == 1 ? bookmarks.first : nil
        if confirmBeforeDeleting ?? true {
            let prompt: IntentDialog = if let singleBookmark {
                "Are you sure you want to delete the bookmark titled \"\(singleBookmark.title)\"?"
            } else {
                "Are you sure you want to delete these \(bookmarks.count) bookmarks?"
            }
            try await requestConfirmation(result: .result(dialog: prompt))
        }

        let manager = BookmarksManager.shared
        let storedBookmarks = try bookmarks.map { entity in
            guard let storedBookmark = manager.bookmark(withID: entity.id) else {
                throw CustomError.message("The bookmark \"\(entity.name)\" no longer exists.")
            }
            return storedBookmark
        }
        for storedBookmark in storedBookmarks {
            manager.deleteBookmark(storedBookmark)
        }
        await SpotlightIndexer.shared.synchronizeCurrentStore()
        reloadAllWidgets()

        let dialog: IntentDialog = if let singleBookmark {
            "Deleted \(singleBookmark.name) from Linkeeper."
        } else {
            "Deleted \(bookmarks.count) bookmarks from Linkeeper."
        }
        return .result(dialog: dialog)
    }
}

@available(iOS 18.0, macOS 15.0, visionOS 2.0, *)
extension DeleteBookmark: AssistantSchemaIntent {
    static let __assistantSchemaIntent = AssistantSchema(.browser.deleteBookmarks)
}

// MARK: **Functionality wise, this works, but the items provider for multiple bookmarks doesn't work and show "an internal error occured."**
//@available(iOS 16.0, *)
//struct DeleteBookmarks: AppIntent {
//
//    // Title of the action in the Shortcuts app
//    static var title: LocalizedStringResource = "Delete Bookmarks"
//    // Description of the action in the Shortcuts app
//    static var description: IntentDescription = IntentDescription("""
//    This action will delete the selected bookmarks.
//
//    By default you will be prompted for confirmation before the bookmarks are deleted from your collection.
//    """, categoryName: "Edit")
//
//    @Parameter(title: "Bookmarks", description: "The bookmarks to be deleted from your collection.", requestValueDialog: IntentDialog("Which bookmarks would you like to delete?"))
//    var bookmarks: [LinkeeperBookmarkEntity]
//
//    @Parameter(title: "Confirm Before Deleting", description: "If toggled, you will need to confirm the books will be deleted", default: true)
//    var confirmBeforeDeleting: Bool
//
//    static var parameterSummary: some ParameterSummary {
//        When(\DeleteBookmarks.$confirmBeforeDeleting, .equalTo, true, {
//            Summary("Delete \(\.$bookmarks)") {
//                \.$confirmBeforeDeleting
//            }
//        }, otherwise: {
//            Summary("Immediately delete \(\.$bookmarks)") {
//                \.$confirmBeforeDeleting
//            }
//        })
//    }
//
//    func perform() async throws -> some IntentResult {
//        do {
//            if confirmBeforeDeleting {
//                try await requestConfirmation(result: .result(dialog: "Are you sure you want to delete \(bookmarks.count) \(bookmarks.count == 1 ? "Bookmark" : "Bookmarks")"))
//            }
//
//            for bookmark in bookmarks {
//                try BookmarksManager.shared.deleteBookmark(withId: bookmark.id)
//            }
//            return .result(value: "\(bookmarks.count) \(bookmarks.count == 1 ? "Bookmark" : "Bookmarks") Deleted")
//        } catch let error {
//            throw error
//        }
//    }
//}
