//
//  Texts.swift
//  PhotosList
//

import Foundation

/// Every text the user can see or hear, in one place. The translations are in `Localizable.xcstrings`.
enum Texts {
    // MARK: - Search
    static let searchTitle = NSLocalizedString("Photos Search", comment: "Search screen title")
    static let searchPlaceholder = NSLocalizedString("Search photos", comment: "Search field placeholder")
    static let firstLaunch = NSLocalizedString("Search for something to see photos of it.", comment: "First launch")
    static let tryAgain = NSLocalizedString("Try again", comment: "Button after a failure")
    static let loadMore = NSLocalizedString("Load more", comment: "Button at the end of the list")
    static let recentSearches = NSLocalizedString("Recent searches", comment: "Title above the recent searches")
    static let clearAll = NSLocalizedString("Clear all", comment: "Button that deletes every recent search")
    static let noResultsHint = NSLocalizedString(
        "Try other words or fewer filters.",
        comment: "Under the no results title"
    )

    // MARK: - Filters
    static let filters = NSLocalizedString("Filters", comment: "Button and menu title")
    static let resetFilters = NSLocalizedString("Reset filters", comment: "Menu item")
    static let license = NSLocalizedString("Licence", comment: "Filter and photo detail title")
    static let orientation = NSLocalizedString("Orientation", comment: "Filter title")
    static let size = NSLocalizedString("Size", comment: "Filter title")
    static let any = NSLocalizedString("Any", comment: "Filter value")
    static let commercial = NSLocalizedString("Commercial use allowed", comment: "Licence filter value")
    static let publicDomain = NSLocalizedString("Public domain", comment: "Licence filter value")
    static let landscape = NSLocalizedString("Landscape", comment: "Orientation filter value")
    static let portrait = NSLocalizedString("Portrait", comment: "Orientation filter value")
    static let square = NSLocalizedString("Square", comment: "Orientation filter value")
    static let small = NSLocalizedString("Small", comment: "Size filter value")
    static let medium = NSLocalizedString("Medium", comment: "Size filter value")
    static let large = NSLocalizedString("Large", comment: "Size filter value")

    // MARK: - Favorites
    static let favorites = NSLocalizedString("Favorites", comment: "Screen title and button")
    static let noFavorites = NSLocalizedString("No favorites yet", comment: "Empty favorites title")
    static let noFavoritesHint = NSLocalizedString(
        "Tap the heart on a photo to keep it here, even without a connection.",
        comment: "Empty favorites text"
    )
    static let addFavorite = NSLocalizedString("Add to favorites", comment: "Button")
    static let removeFavorite = NSLocalizedString("Remove from favorites", comment: "Button")

    // MARK: - Photo
    static let close = NSLocalizedString("Close", comment: "Button that closes a photo")
    static let share = NSLocalizedString("Share", comment: "Button")
    static let saveToPhotos = NSLocalizedString("Save to Photos", comment: "Button")
    static let untitled = NSLocalizedString("Untitled photo", comment: "Photo without a title")
    static let unknownAuthor = NSLocalizedString("Unknown author", comment: "Photo without an author")
    static let unknownLicense = NSLocalizedString(
        "See the original page for the licence",
        comment: "Photo without a licence"
    )
    static let author = NSLocalizedString("Author", comment: "Photo detail title")
    static let originalPage = NSLocalizedString("Original page", comment: "Link to the page of a photo")
    static let opensInBrowser = NSLocalizedString("Opens in the browser", comment: "Accessibility hint of a link")
    static let pictureFailed = NSLocalizedString("This photo could not be loaded.", comment: "Picture error")
    static let zoomHint = NSLocalizedString("Double-tap to zoom", comment: "Accessibility hint of a photo")
    static let savedToPhotos = NSLocalizedString("Saved to Photos", comment: "Result of saving a photo")
    static let savingDenied = NSLocalizedString(
        "Photos List has no permission to add photos. You can allow it in Settings.",
        comment: "Result of saving a photo"
    )
    static let savingFailed = NSLocalizedString(
        "The photo could not be saved. Please try again.",
        comment: "Result of saving a photo"
    )
    static let sharingFailed = NSLocalizedString(
        "The photo could not be shared. Please try again.",
        comment: "Result of sharing a photo"
    )
    static let favoriteFailed = NSLocalizedString(
        "The favorite could not be saved. Your device may be full.",
        comment: "Result of adding a favorite"
    )
    static let openSettings = NSLocalizedString("Open Settings", comment: "Button")
    static let dismissAlert = NSLocalizedString("OK", comment: "Dismiss alert")

    // MARK: - Saved data
    static let damagedData = NSLocalizedString(
        "Some saved data could not be read, so it was set aside and a new file was started.",
        comment: "Notice at launch"
    )
    static let savedOffline = NSLocalizedString("Offline: showing saved photos", comment: "Saved photos notice")
    static let savedTimedOut = NSLocalizedString(
        "Slow connection: showing saved photos",
        comment: "Saved photos notice"
    )
    static let savedUnavailable = NSLocalizedString(
        "Service unavailable: showing saved photos",
        comment: "Saved photos notice"
    )
    static let savedRateLimited = NSLocalizedString(
        "Search limit reached: showing saved photos",
        comment: "Saved photos notice"
    )

    // MARK: - Errors
    static let offlineTitle = NSLocalizedString("You are offline", comment: "Error title")
    static let offlineFirstPage = NSLocalizedString(
        "There are no saved photos for this search. Connect to the internet and try again.",
        comment: "Error next step, first page"
    )
    static let offlineNextPage = NSLocalizedString(
        "Connect to the internet to load more photos.",
        comment: "Error next step, later page"
    )
    static let timedOutTitle = NSLocalizedString("This is taking too long", comment: "Error title")
    static let timedOutStep = NSLocalizedString("Check your connection and try again.", comment: "Error next step")
    static let unreachableTitle = NSLocalizedString("The photo service cannot be reached", comment: "Error title")
    static let insecureTitle = NSLocalizedString("The connection is not secure", comment: "Error title")
    static let insecureStep = NSLocalizedString("Use another network and try again.", comment: "Error next step")
    static let rateLimitedTitle = NSLocalizedString("Too many searches", comment: "Error title")
    static let rateLimitedStep = NSLocalizedString(
        "The photo service limits how often you can search. Please try again later.",
        comment: "Error next step"
    )
    static let serverTitle = NSLocalizedString("The photo service has a problem", comment: "Error title")
    static let refusedTitle = NSLocalizedString("The photo service refused this search", comment: "Error title")
    static let refusedStep = NSLocalizedString("Try different words.", comment: "Error next step")
    static let unknownTitle = NSLocalizedString("Something went wrong", comment: "Error title")
    static let tryLater = NSLocalizedString("Please wait a moment and try again.", comment: "Error next step")

    // MARK: - With values
    static func noResults(for text: String) -> String {
        String(format: NSLocalizedString("No photos found for “%@”", comment: "No results, with the search text"), text)
    }

    static func photo(titled title: String, by author: String) -> String {
        String(format: NSLocalizedString("%1$@, by %2$@", comment: "Photo read by VoiceOver: title, author"), title, author)
    }

    static func deleteRecentSearch(_ text: String) -> String {
        String(format: NSLocalizedString("Delete %@", comment: "Button that deletes one recent search"), text)
    }

    static func savedNotice(_ reason: SavedReason) -> String {
        switch reason {
        case .offline: return savedOffline
        case .timedOut: return savedTimedOut
        case .unreachable, .serverProblem: return savedUnavailable
        case .rateLimited: return savedRateLimited
        }
    }
}
