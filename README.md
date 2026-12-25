<p align="center">
  <img src="PhotosList/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="120" alt="Photos List app icon">
</p>

# Photos List

An iOS app that searches for photos by keyword, shows them in an endless list and opens any of them in a larger view.
It is built with UIKit and Combine, using MVVM with an interactor and a wireframe (router).

| Search | Details | Paging and banner |
| --- | --- | --- |
| <img src="docs/screenshots/search.png" width="240" alt="Search results for mountain"> | <img src="docs/screenshots/details.png" width="240" alt="Photo details with its licence credit"> | <img src="docs/screenshots/banner.png" width="240" alt="Sample ad banner between photos"> |

<sub>Photos: "Mountains" by [Kamil Porembiński](https://www.flickr.com/photos/22178197@N00/16129656628) ([CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/)) and "mountain" by barnyz ([1](https://www.flickr.com/photos/75487768@N04/10508024194), [2](https://www.flickr.com/photos/75487768@N04/42036740361), [3](https://www.flickr.com/photos/75487768@N04/45891703751), [4](https://www.flickr.com/photos/75487768@N04/28130409637), [CC BY-NC-ND 2.0](https://creativecommons.org/licenses/by-nc-nd/2.0/)).</sub>

## Features

- Search photos by keyword, with paging as you scroll
- Repeat a recent search offline: the last 20 searches are saved on the device
- Larger view of a photo with its Creative Commons credit
- A sample ad banner on every fifth photo
- Messages for no results, no connection, too many requests and server errors
- VoiceOver labels for photos and controls

## Requirements

- Xcode 16 or later
- iOS 15 or later

## Getting started

```sh
git clone https://github.com/muhammadHassanNawar/photosList.git
cd photosList
open PhotosList.xcodeproj
```

Wait for Xcode to fetch the two Swift packages, choose an iPhone simulator and press **Run** (⌘R).
To run on a device, select your own team under *Signing & Capabilities*.

No API key is needed. See [Photo sources](#photo-sources) to use your own Flickr key.

## Architecture

Each screen is a module whose layers talk to each other through protocols:

```mermaid
flowchart LR
    View["View<br>UIViewController + XIB"] -->|user actions| ViewModel
    ViewModel -->|state, with Combine| View
    ViewModel --> Wireframe["Wireframe<br>navigation"]
    ViewModel -->|async/await| Interactor
    Interactor --> Service["PhotosService<br>Openverse or Flickr"]
    Interactor --> Cache["PhotosCache<br>offline results"]
    Service --> Network["NetworkingInterface<br>Alamofire"]
```

| Layer | Responsibility |
| --- | --- |
| **View** | Draws the current `PhotosListState` and forwards user actions. Holds no logic. |
| **View model** | Turns actions into state: searching, paging, cancelling, and ignoring out-of-date answers. |
| **Interactor** | Decides where photos come from: the service, or the cache when offline. |
| **Wireframe** | Moves between screens. |
| **Module** | Creates a screen and injects its dependencies. |

```
Config/            Info.plist and build configuration
PhotosList/
├── App/           App and scene delegates
├── Extensions/    UIKit helpers
├── Modules/
│   ├── PhotosList/     Search screen
│   └── PhotoDetails/   Photo details
├── Network/       HTTP abstraction, Alamofire adapter, errors
├── Persistence/   Offline cache
├── Resources/     Assets and launch screen
└── Services/      Openverse and Flickr clients
PhotosListTests/   Unit tests, mocks and JSON fixtures
```

## Photo sources

| Source | Used when | Notes |
| --- | --- | --- |
| [Openverse](https://api.openverse.org) | By default | No key. Searches Flickr photos under Creative Commons licences, up to 240 per search. |
| [Flickr](https://www.flickr.com/services/api/flickr.photos.search.html) | A key is configured | New keys require a Flickr Pro account. |

To use Flickr:

1. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig`. Git ignores this file.
2. Replace the sample value with your key, then build again.

## Tests

Press ⌘U in Xcode with a simulator on iOS 17 or later. The tests cover the view models, interactor, cache, response decoding and error mapping, and do not use the network.

## Dependencies

Managed with Swift Package Manager:

- [Alamofire](https://github.com/Alamofire/Alamofire): networking
- [SDWebImage](https://github.com/SDWebImage/SDWebImage): image loading and caching
