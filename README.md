<p align="center">
  <img src="PhotosList/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="120" alt="Photos List app icon">
</p>

# Photos List

[![CI](https://github.com/muhammadHassanNawar/photosList/actions/workflows/ci.yml/badge.svg)](https://github.com/muhammadHassanNawar/photosList/actions/workflows/ci.yml)
![iOS 15+](https://img.shields.io/badge/iOS-15%2B-blue)
![Swift 6](https://img.shields.io/badge/Swift-6-orange)
[![MIT licence](https://img.shields.io/badge/licence-MIT-green)](LICENSE)

An iPhone and iPad app that finds free photos and shows who made them and how they may be used.

## Features

- Search with paging, and filters for licence, orientation and size
- Author and licence on every photo, with links to the author, the original page and the licence text
- Photo screen with zoom, swipe, share and save to Photos
- Favorites and recent searches, kept on the device
- Saved results when you are offline or the service fails, with the reason, and a refresh when the connection returns
- English and Arabic, light and dark mode, VoiceOver and large text
- A grid that follows the size of the window, in every orientation

## Run it

You need Xcode 16 or later.

```sh
git clone https://github.com/muhammadHassanNawar/photosList.git
cd photosList
open PhotosList.xcodeproj
```

Wait for Xcode to fetch SDWebImage, choose a simulator and press **Run** (⌘R). No key or account is needed.

To run on your own device, copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` and enter your team ID there. Git ignores that file.

## Architecture

```mermaid
flowchart LR
    View["View<br>UIKit"] -->|user actions| ViewModel
    ViewModel -->|state, with Combine| View
    ViewModel --> Wireframe["Wireframe<br>navigation"]
    ViewModel -->|async/await| Interactor
    Interactor --> Service["Photo services"]
    Interactor --> Cache["Saved searches"]
    Service --> Network["NetworkingInterface<br>URLSession"]
```

| Folder | Content |
| --- | --- |
| `App` | Launch and shared dependencies |
| `Modules` | The screens: search, photo, favorites |
| `Components` | Views shared by the screens, such as the grid |
| `Models` | Photo, search, filters, error messages |
| `Services` | Openverse, Wikimedia Commons, Flickr |
| `Network` | HTTP client and errors |
| `Persistence` | Versioned files for saved searches, recent searches and favorites |
| `Support` | Texts, events, connectivity, photo library |

**Why MVVM with an interactor.** The view model decides what the screen shows, and the interactor decides where photos come from. Each can be tested alone. The cost is more files and protocols than a small app strictly needs. Plain MVVM would be shorter, but the rules for saved photos and paging would then share one class.

**Why SDWebImage stays.** It decodes pictures at the size shown, and handles caching and cancelled loads in reused cells. Writing that again would add risk and no benefit. Networking needed only a few lines of `URLSession`, so Alamofire was removed.

**Saved files** carry a version number. Files of version 1.1 are upgraded, and a damaged file is set aside and the user is told.

## Photo sources and licences

Photos come from [Openverse](https://openverse.org). When its daily limit is reached, the app moves to [Wikimedia Commons](https://commons.wikimedia.org). Thank you to both projects and to every author. This app is not affiliated with them.

The app shows the author and licence given by the source. When one is missing, it says so and links to the original page. Shared photos carry their credit as text.

Developers can search Flickr instead by setting their own key in `Config/Secrets.xcconfig`. Only debug builds read it.

## Tests

- **Unit tests** cover the view models, services, HTTP client, saved files and translations. They use no network.
- **UI tests** use recorded answers and local pictures. They cover search, paging, retry, offline launch, favorites, right-to-left layout and the system's accessibility audit.
- **Performance tests** measure launch, scrolling and memory. They are slow, so the scheme skips them.

GitHub Actions runs SwiftLint in strict mode and the unit tests on every pull request and on `main`. The UI tests are started by hand in the Actions tab.

## Known limits

- Openverse allows [10 anonymous searches a day](https://github.com/WordPress/openverse/pull/5947) for each IP address, and every page counts. Wikimedia Commons is often busy. A public release needs a small server that holds a registered Openverse key.
- Wikimedia Commons cannot filter by orientation, so the app does it, and some pages come back with few photos.
- The Flickr option ignores the size filter.

## Next steps

- Add screenshots, a recording and measured speed numbers
- Have a native speaker review the Arabic texts

## Licence

The code is under the [MIT licence](LICENSE). The photos are not part of it: each has its own licence. See also the [privacy policy](docs/PRIVACY.md).
