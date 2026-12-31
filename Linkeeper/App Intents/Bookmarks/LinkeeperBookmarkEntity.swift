//
//  LinkeeperBookmarkEntity.swift
//  Linkeeper
//
//  Created by Om Chachad on 28/05/23.
//

import Foundation
import AppIntents
import CoreData
import CoreSpotlight

@available(iOS 16.0, macOS 13.0, visionOS 1.0, iOSApplicationExtension 16.0, *)
struct LinkeeperBookmarkEntity: AppEntity, Identifiable, Hashable, Equatable {

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Bookmark")
    typealias DefaultQueryType = IntentsBookmarkQuery
    static var defaultQuery: IntentsBookmarkQuery = IntentsBookmarkQuery()

    var id: UUID
    
    @Property(title: "Title")
    var name: String
    
    @Property(title: "URL")
    var url: URL
    
    @Property(title: "Host")
    var host: String

    @Property(title: "Notes")
    var notes: String

    //@Property(title: "Cover Image")
    //var coverImage: IntentFile?

    @Property(title: "Favorited")
    var isFavorited: Bool

    @Property(title: "Date Added")
    var dateAdded: Date

    @Property(title: "Folder")
    var folderTitle: String?

    /// The bookmark title used by existing Linkeeper views and intents.
    var title: String { name }

    /// Creates an App Entity from Linkeeper's bookmark values.
    init(id: UUID, title: String, url: URL, host: String, notes: String, isFavorited: Bool, dateAdded: Date, folderTitle: String? = nil) {
        self.id = id
        self.name = title
        self.url = url
        self.host = host
        self.notes = notes
        self.isFavorited = isFavorited
        self.dateAdded = dateAdded
        self.folderTitle = folderTitle
    }
    
    var displayRepresentation: DisplayRepresentation {
        let cachedPreview = CacheManager.instance.get(id: id)
        if let imageData = cachedPreview?.imageData {
            return DisplayRepresentation(
                title: "\(name)",
                subtitle: "\(url.absoluteString)",
                image: .init(data: imageData)
            )
        } else {
            return DisplayRepresentation(
                title: "\(name)",
                subtitle: "\(url.absoluteString)",
                image: .init(systemName: "link")
            )
        }
    }
}

// Keep the schema available without raising the base AppEntity deployment target.
@available(iOS 18.0, macOS 15.0, visionOS 2.0, iOSApplicationExtension 18.0, *)
extension LinkeeperBookmarkEntity: AssistantSchemaEntity {
    static let __appSchemaEntity = "browser.bookmark"
}

@available(iOS 18.0, macOS 15.0, visionOS 2.0, iOSApplicationExtension 18.0, *)
extension LinkeeperBookmarkEntity: IndexedEntity {
    /// Metadata Spotlight uses for lexical and on-device semantic search.
    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        let searchableText = [name, url.absoluteString, host, notes, folderTitle]
            .compactMap { $0 }
            .filter { !$0.isEmpty }

        attributes.title = name
        attributes.displayName = name
        attributes.contentDescription = notes.isEmpty ? url.absoluteString : notes
        attributes.textContent = searchableText.joined(separator: "\n")
        attributes.url = url
        attributes.keywords = ["bookmark", host, folderTitle]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        attributes.contentCreationDate = dateAdded
        attributes.addedDate = dateAdded
        attributes.containerDisplayName = folderTitle
        attributes.userCreated = NSNumber(value: true)
        attributes.userCurated = NSNumber(value: isFavorited)
        attributes.rankingHint = NSNumber(value: isFavorited ? 1 : 0.5)

        if let imageData = CacheManager.instance.get(id: id)?.imageData {
            attributes.thumbnailData = imageData
        }

        return attributes
    }
}



@available(iOS 16.0, macOS 13.0, visionOS 1.0, iOSApplicationExtension 16.0, *)
extension LinkeeperBookmarkEntity {
    
    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    // Equtable conformance
    static func ==(lhs: LinkeeperBookmarkEntity, rhs: LinkeeperBookmarkEntity) -> Bool {
        return lhs.id == rhs.id
    }
    
}

@available(iOS 16.0, macOS 13.0, visionOS 1.0, iOSApplicationExtension 16.0, *)
struct IntentsBookmarkQuery: EntityPropertyQuery {

    // Find Bookmarks by ID
    // For example a user may have chosen a Bookmark from a list when tapping on a parameter that accepts Bookmarks. The ID of that Bookmark is now hardcoded into the Shortcut. When the shortcut is run, the ID will be matched against the database in Bookmark
    func entities(for identifiers: [UUID]) async throws -> [LinkeeperBookmarkEntity] {
        return identifiers.compactMap { identifier in
            BookmarksManager.shared.bookmark(withID: identifier)?.toEntity()
        }
    }
    
    // Returns all Bookmarks in the Linkeeper database. This is what populates the list when you tap on a parameter that accepts a Bookmark
    func suggestedEntities() async throws -> [LinkeeperBookmarkEntity] {
        let allBookmarks = BookmarksManager.shared.getAllBookmarks()
        return allBookmarks.toEntity()
    }
    
    // Find Bookmarks matching the given query.
    func entities(matching query: String) async throws -> [LinkeeperBookmarkEntity] {
        
        // Allows the user to filter the list of Bookmarks by title or author when tapping on a param that accepts a 'Bookmark'
        let allBookmarks = BookmarksManager.shared.getAllBookmarks()
        let matchingBookmarks = allBookmarks.filter {
            return $0.doesMatch(query)
        }

        return matchingBookmarks.toEntity()
    }
         
    static var properties = EntityQueryProperties<LinkeeperBookmarkEntity, NSPredicate> {
        Property(\LinkeeperBookmarkEntity.$name) {
            EqualToComparator { NSPredicate(format: "title = %@", $0) }
            ContainsComparator { NSPredicate(format: "title CONTAINS %@", $0) }
        }
        Property(\LinkeeperBookmarkEntity.$url) {
            EqualToComparator { NSPredicate(format: "url = %@", $0.absoluteString) }
        }
        Property(\LinkeeperBookmarkEntity.$notes) {
            EqualToComparator { NSPredicate(format: "notes = %@", $0) }
            ContainsComparator { NSPredicate(format: "notes CONTAINS %@", $0) }
        }
        Property(\LinkeeperBookmarkEntity.$host) {
            EqualToComparator { NSPredicate(format: "host = %@", $0) }
            ContainsComparator { NSPredicate(format: "host CONTAINS %@", $0) }
        }
        Property(\LinkeeperBookmarkEntity.$isFavorited) {
            EqualToComparator { NSPredicate(format: "isFavorited == %@", NSNumber(value: $0)) }
        }
        Property(\LinkeeperBookmarkEntity.$dateAdded) {
            LessThanComparator { NSPredicate(format: "date < %@", $0 as NSDate) }
            GreaterThanComparator { NSPredicate(format: "date > %@", $0 as NSDate) }
        }
    }
    
    static var sortingOptions = SortingOptions {
        SortableBy(\LinkeeperBookmarkEntity.$name)
        SortableBy(\LinkeeperBookmarkEntity.$url)
        SortableBy(\LinkeeperBookmarkEntity.$notes)
        SortableBy(\LinkeeperBookmarkEntity.$host)
        SortableBy(\LinkeeperBookmarkEntity.$isFavorited)
        SortableBy(\LinkeeperBookmarkEntity.$dateAdded)
    }
    
    func entities(
        matching comparators: [NSPredicate],
        mode: ComparatorMode,
        sortedBy: [Sort<LinkeeperBookmarkEntity>],
        limit: Int?
    ) async throws -> [LinkeeperBookmarkEntity] {
        print("Fetching Bookmarks")
        let context = DataController.shared.persistentCloudKitContainer.viewContext
        let request: NSFetchRequest<Bookmark> = Bookmark.fetchRequest()
        let predicate = NSCompoundPredicate(type: mode == .and ? .and : .or, subpredicates: comparators)
        //request.fetchLimit = limit ?? 5
        request.predicate = predicate
        request.sortDescriptors = sortedBy.isEmpty ? [NSSortDescriptor(key: "date", ascending: true)] : sortedBy.map({
            let keys =
            [
                \LinkeeperBookmarkEntity.$name: "title",
                \LinkeeperBookmarkEntity.$url: "url",
                \LinkeeperBookmarkEntity.$notes: "notes",
                \LinkeeperBookmarkEntity.$host: "host",
                \LinkeeperBookmarkEntity.$isFavorited: "isFavorited",
                \LinkeeperBookmarkEntity.$dateAdded: "date"
            ]
            
            return NSSortDescriptor(key: keys[$0.by] ?? "date", ascending: $0.order == .ascending)
        })
        let matchingBookmarks = try context.fetch(request)
        return matchingBookmarks.toEntity()
    }
}

@available(iOS 16.0, macOS 13.0, visionOS 1.0, iOSApplicationExtension 16.0, *)
extension Bookmark {
    /// Creates the canonical App Entity representation of this bookmark.
    func toEntity() -> LinkeeperBookmarkEntity {
        LinkeeperBookmarkEntity(
            id: self.id!,
            title: self.wrappedTitle,
            url: self.wrappedURL,
            host: self.wrappedHost,
            notes: self.wrappedNotes,
            isFavorited: self.isFavorited,
            dateAdded: self.wrappedDate,
            folderTitle: self.folder?.wrappedTitle
        )
    }
}

@available(iOS 16.0, macOS 13.0, visionOS 1.0, iOSApplicationExtension 16.0, *)
extension [Bookmark] {
    /// Creates canonical App Entity representations of these bookmarks.
    func toEntity() -> [LinkeeperBookmarkEntity] {
        compactMap { $0.id == nil ? nil : $0.toEntity() }
    }
}
