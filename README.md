# TDD-unsplash-feed

**A small Swift package that loads photos from Unsplash, built test first.**

[![CI](https://github.com/A-bv/TDD-unsplash-feed/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/TDD-unsplash-feed/actions/workflows/ci.yml)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white)
![iOS 15+ | macOS 12+](https://img.shields.io/badge/platform-iOS%2015%2B%20%7C%20macOS%2012%2B-007AFF?logo=apple&logoColor=white)
![SPM](https://img.shields.io/badge/SPM-compatible-success)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

<table align="center">
  <tr>
    <td align="center"><img src=".github/demo.gif" height="380" alt="The package running in a sample iOS app"></td>
    <td align="center"><img src=".github/tdd-pkg-macos.png" height="380" alt="The package running in a sample macOS app"></td>
  </tr>
  <tr>
    <td align="center"><sub><em>iOS, a scrolling feed</em></sub></td>
    <td align="center"><sub><em>macOS, a grid gallery</em></sub></td>
  </tr>
</table>

The project shows Test-Driven Development step by step. In the [commit history](https://github.com/A-bv/TDD-unsplash-feed/commits/main), rewritten to be easy to follow, the test for each feature comes first, then the code.

## Install

In Xcode, **File ▸ Add Package Dependencies…** and paste:

```
https://github.com/A-bv/TDD-unsplash-feed
```

## Usage

Get a free access key from [Unsplash](https://unsplash.com/oauth/applications), then create a loader and show the photos:

```swift
import SwiftUI
import UnsplashFeed

struct FeedView: View {
    @State private var images: [UnsplashImage] = []
    @State private var failed = false
    let loader = UnsplashFeed.makeRemoteFeedLoader(accessKey: "YOUR_ACCESS_KEY")

    var body: some View {
        List(images, id: \.id) { image in
            VStack(alignment: .leading) {
                AsyncImage(url: image.url) { $0.resizable().scaledToFill() } placeholder: { ProgressView() }
                    .frame(height: 200)
                    .clipped()
                if let profile = image.authorProfileURL,
                   let link = URL(string: "\(profile)?utm_source=your_app_name&utm_medium=referral") {
                    Link("Photo by \(image.authorName) on Unsplash", destination: link)
                }
            }
        }
        .overlay { if failed && images.isEmpty { Text("The photos couldn't be loaded.") } }
        .task {
            do { images = try await loader.load() } catch { failed = !(error is CancellationError) }
        }
    }
}
```

Unsplash [requires](https://help.unsplash.com/en/articles/2511315-guideline-attribution) this credit for each photo. Replace `your_app_name` with the name of your app.

`load()` returns the address of each photo, its description, its author and a link to their Unsplash profile. When it fails, it throws one of these errors:

- **`connectivity`:** the network failed.
- **`errorResponse(statusCode:)`:** Unsplash answered with an error, e.g. 401 for a wrong access key or 503 when it's down.
- **`invalidData`:** Unsplash sent an answer that can't be read.
- **`CancellationError`:** the load was stopped, e.g. because the user left the screen.

A loader always loads the same page of 10 photos. For the next page, or a longer one, create another loader:

```swift
let nextPage = UnsplashFeed.makeRemoteFeedLoader(accessKey: "YOUR_ACCESS_KEY", page: 2, perPage: 10)
```

## How it was built

Test-Driven Development means writing a test before the code. Each feature commit is marked with its step:

- 🔴 **Red:** a test for something the package can't do yet, so it fails.
- 🟢 **Green:** just enough code to make it pass.
- 🔵 **Refactor:** tidier code, with the tests still passing.

For example, here is a test:

```swift
func test_load_deliversConnectivityErrorOnClientError() async {
    let (sut, client) = makeSUT()
    client.stub(error: anyNSError())

    await assertThrows(RemoteFeedLoader.Error.connectivity) {
        _ = try await sut.load()
    }
}
```

And the code that first made it pass:

```swift
do {
    _ = try await client.get(from: url)
} catch {
    throw Error.connectivity
}
```

## Accessibility

**Not graded.** This package has no screen.

## Architecture

The package has three parts:

- **Feed loader:** what your app calls to get the photos. In your tests, a fake one can replace it.
- **Remote loader:** the real Feed loader. It gets the list from Unsplash and turns it into photos your app can use.
- **HTTP client:** makes the network call.

## Tests

```sh
swift test
```

The tests cover the loader, the web address, the network client and the whole package together. They run offline, with fake answers.

## License
MIT. See [LICENSE](LICENSE). Not affiliated with Unsplash.
