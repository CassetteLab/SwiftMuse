# Contributing to SwiftMuse

Thanks for taking the time to contribute! This document covers everything you need to get started.

---

## Table of contents

- [Code of conduct](#code-of-conduct)
- [Reporting bugs](#reporting-bugs)
- [Suggesting features](#suggesting-features)
- [Development setup](#development-setup)
- [Making changes](#making-changes)
- [Coding conventions](#coding-conventions)
- [Adding an endpoint](#adding-an-endpoint)
- [Pull requests](#pull-requests)

---

## Code of conduct

Be kind and constructive. Harassment, dismissiveness, or personal attacks have no place here.

---

## Reporting bugs

Open a [GitHub issue](https://github.com/CassetteLab/SwiftMuse/issues) with:

- A short, descriptive title
- The SwiftMuse version (`0.1.0`, `main`, etc.)
- The AudioMuse-AI instance version, if relevant
- A minimal reproduction — ideally a failing test or a short code snippet
- The actual vs. expected behaviour

---

## Suggesting features

Open a GitHub issue with the `enhancement` label. Describe the use case first, then the proposed API. If you have a concrete implementation in mind, feel free to sketch it out.

---

## Development setup

```bash
git clone https://github.com/CassetteLab/SwiftMuse.git
cd SwiftMuse
swift build
swift test
```

No external tools are required. The project has zero dependencies.

### Recommended environment

- Xcode 16+ or any editor with Swift LSP support (VS Code + SourceKit-LSP)
- Swift 6.0 toolchain (ships with Xcode 16)

> **Note:** the test target uses [swift-testing](https://github.com/apple/swift-testing), whose macros need a full Xcode toolchain. If `swift test` reports `plugin for module 'TestingMacros' not found`, point at Xcode explicitly:
> ```bash
> DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
> ```

---

## Making changes

1. Fork the repository and create a feature branch from `main`:
   ```bash
   git checkout -b feat/my-feature
   ```
2. Write your code and tests (see [Adding an endpoint](#adding-an-endpoint) for the standard pattern).
3. Run the full test suite locally:
   ```bash
   swift test
   ```
4. Commit with a conventional commit message (see below) and open a PR.

### Commit message format

```
<type>: <short description>

[optional body]
```

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `ci`, `chore`.

Examples:
```
feat: add alchemy playlist endpoint
fix: decode top_genre when present
docs: add scoping example for multi-server instances
```

---

## Coding conventions

- **Swift 6 strict concurrency** — all public types must conform to `Sendable`, zero actor-isolation warnings
- **No force unwraps** (`!`) in library code
- **No external dependencies** — only `Foundation` and `os`
- **Formatting** — 4-space indentation, no trailing whitespace
- **Access control** — `public` for anything consumers need, `internal`/`private` for everything else
- **Credential safety** — never log the `Authorization` header or the full `URLRequest`; redact the token in any description
- **Tests** — every new endpoint needs at least a decode test and a request-shape test (see below)

---

## Adding an endpoint

Follow the pattern used throughout the codebase. The client is an `actor`; each API area lives in its own `SwiftMuseClient+*.swift` extension file, and each uses the shared `send(path:method:jsonBody:)` helper.

### 1. Add the model (if new types are needed)

Create `Sources/SwiftMuse/Models/MyModel.swift`. Conform to `Decodable`, `Sendable`, and `Equatable` (and `Identifiable` if it has an `id`). Map snake_case wire keys with `CodingKeys`, and decode only the fields you actually use so the type stays resilient to the API growing.

```swift
public struct MyModel: Decodable, Sendable, Equatable {
    public let itemID: String
    enum CodingKeys: String, CodingKey { case itemID = "item_id" }
}
```

### 2. Add the endpoint method

Create `Sources/SwiftMuse/Endpoints/SwiftMuseClient+MyArea.swift`:

```swift
private struct MyResponse: Decodable {
    let results: [MyModel]
}

extension SwiftMuseClient {
    public func myEndpoint(query: String) async throws -> [MyModel] {
        let body: [String: any Sendable] = ["query": query]
        let data = try await send(path: "/api/my/endpoint", jsonBody: body)
        do {
            return try JSONDecoder().decode(MyResponse.self, from: data).results
        } catch {
            throw SwiftMuseError.decoding(String(describing: error))
        }
    }
}
```

The shared `send(...)` helper attaches the bearer token, sets `Content-Type`, and maps the status code to an `SwiftMuseError` — so an endpoint method only builds its body and decodes its result.

### 3. Write tests

Extend `Tests/SwiftMuseTests/SwiftMuseClientTests.swift`, stubbing the network with `MockHTTPTransport`. Every endpoint needs at minimum:

- A **decode test** — the stubbed body decodes into the expected model values
- A **request-shape test** — the correct path, method, and JSON body are sent

```swift
@Test("myEndpoint decodes results and sends the query")
func myEndpoint() async throws {
    let transport = MockHTTPTransport()
    transport.stub(path: "/api/my/endpoint", status: 200,
                   json: #"{"results":[{"item_id":"42"}]}"#)

    let client = SwiftMuseClient(
        configuration: SwiftMuseConfiguration(urlString: "http://host:8000")!,
        transport: transport
    )
    let results = try await client.myEndpoint(query: "hello")

    #expect(results.first?.itemID == "42")
    #expect(transport.jsonBody(forPath: "/api/my/endpoint")?["query"] as? String == "hello")
}
```

### 4. Update the README

Add the endpoint to the API surface table in `README.md`.

---

## Pull requests

- Target the `main` branch
- One logical change per PR
- The CI must be green before merging
- Include a short description of what changed and why

For large or breaking changes, open an issue first to discuss the approach before investing time in an implementation.
