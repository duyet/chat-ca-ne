# Cá Lóc Lì Đòn

An iPhone game: a knife chops, the fish dodges.

All art and all sounds are made by code in this repo. The game has no
ads, accounts, purchases or network use.

## How it plays

- Tap to chop there. Drag to carry the knife, lift the finger to chop.
- A fish always dodges the first chop. Its eyes and body point where it will go.
- When it lands it is dizzy for a moment. Chop the middle line of its body then.
- Off the middle line, the fish flips over and you start again.

## Layout

| Path | What it holds |
|---|---|
| `GameCore/` | The rules, levels, saving and a simulated player. No Apple frameworks. |
| `App/` | SwiftUI menus, the SpriteKit scene and the sounds. |
| `design/` | The art as code. `design/render.mjs` draws it into the asset catalog. |
| `UITests/` | Runs the app on a simulator and keeps screenshots. |
| `Config/App.xcconfig` | The app name and the bundle id. Change them only here. |
| `scripts/` | Simulator, signing and TestFlight helpers, adapted from duyet/aidr. |

## Build

Needs a Mac with Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

    xcodegen generate
    open ChatCaNe.xcodeproj

The rules also build and test on Linux: `swift test --package-path GameCore`.
