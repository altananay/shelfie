# iOS

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen)
2.49.0; the generated `Shelfie.xcodeproj` is committed.

```sh
xcodegen generate --spec project.yml
```

XcodeGen 2.49 omits the `package` link on the local `ShelfieKit` product, so
`scripts/patch-package-ref.py` runs as `postGenCommand` and adds it back. Keep that script in sync
when regenerating; without it Xcode 27 reports `Missing package product 'ShelfieKit'`.

The app and test targets use Swift 6 mode with complete concurrency checking. `Info.plist` allows
local networking so the simulator can reach `http://127.0.0.1:8080` (ATS).
