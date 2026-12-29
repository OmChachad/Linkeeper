//
//  DeleteBookmark.swift
//  Linkeeper
//
//  Created by Om Chachad on 29/05/23.
//

import Foundation
import AppIntents

@available(iOS 16.0, macOS 13.0, visionOS 1.0, *)
struct DeleteBookmark: AppIntent {

    // Title of the action in the Shortcuts app
    static var title: LocalizedStringResource = "Delete Bookmark"
    // Description of the action in the Shortcuts app
    static var description: IntentDescription = IntentDescription("Permanently deletes the Bookmark from all your iCloud devices.", categoryName: "Edit")

    @Parameter(title: "Bookmark", description: "The bookmark to be deleted from your collection.", requestValueDialog: IntentDialog("Which bookmark would you like to delete?"))
    var bookmark: LinkeeperBookmarkEntity

    @Parameter(title: "Confirm Before Deleting", description: "If toggled, you will need to confirm before the book is deleted", default: true)
    var confirmBeforeDeleting: Bool

    static var parameterSummary: some ParameterSummary {
        When(\DeleteBookmark.$confirmBeforeDeleting, .equalTo, true, {
            Summary("Delete \(\.$bookmark)") {
                \.$confirmBeforeDeleting
            }
        }, otherwise: {
            Summary("Immediately delete \(\.$bookmark)") {
                \.$confirmBeforeDeleting
            }
        })
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        var intent = DeleteBookmarksIntent()
        intent.entities = [bookmark]
        intent.confirmBeforeDeleting = confirmBeforeDeleting
        return try await intent.perform()
    }
}

@available(iOS 17.0, macOS 14.0, visionOS 1.0, *)
extension DeleteBookmark: DeprecatedAppIntent {
    static let deprecation = IntentDeprecation(replacedBy: DeleteBookmarksIntent.self)
}
