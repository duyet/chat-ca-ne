# Cá Lóc Lì Đòn

A game for iPhone and iPad: a knife chops, the fish dodges.

All art and all sounds are made by code in this repo. The game has no
ads, accounts, purchases or network use.

## How it plays

- Tap to chop there. Drag to carry the knife, lift the finger to chop. A drag
  that stops short scares the fish, a long press chops hard, and a swipe leans
  the blade or cuts along the way.
- A fish always dodges the first chop. Its eyes and body point where it will go.
- When it lands it is dizzy for a moment. Chop the middle line of its body then.
- A fish that was hit lies still for a moment. Every chop then cuts it once
  more where the blade lands, and even slices earn more.
- Each customer has an order: a number of slices, no touched chili, a fast hand.
  The orders give the stars.
- Fifteen kinds of food lie on the board. Each one is cut, rolls, spills or
  stops the blade in its own way, and only a chop that lands on it cuts it.
- Now and then a fish pulls out a little knife of its own.
- Twenty levels in five places, each once more in hard mode. The fish learn,
  bluff and talk back.
- Chopping earns fish scales and experience, for better knives and small skills.
- There are secrets. `docs/secrets.md` gives them all away.

## Layout

| Path | What it holds |
|---|---|
| `GameCore/` | The rules, levels, saving and a simulated player. No Apple frameworks. |
| `App/` | SwiftUI menus, the SpriteKit scene and the sounds. |
| `Strings/` | Every visible word, one file for each of the ten languages. `node scripts/strings.mjs` puts them into the app. |
| `design/` | The art as code. `design/render.mjs` draws it into the asset catalog. |
| `UITests/` | Runs the app on a simulator and keeps screenshots. |
| `Config/App.xcconfig` | The app name and the bundle id. Change them only here. |
| `scripts/` | Simulator, signing and TestFlight helpers, adapted from duyet/aidr. |
| `docs/store/` | App Store texts and art; `check.mjs` checks limits, `push.mjs` compares or writes them. |

## Build

Needs a Mac with Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

    xcodegen generate
    open ChatCaNe.xcodeproj

The rules also build and test on Linux: `swift test --package-path GameCore`.

## Languages

Vietnamese is the original. English and the other eight languages were written by
a machine, and no native speaker has checked them. The fish tell their own jokes
in each language. To fix a line, edit `Strings/<language>.json` and run
`node scripts/strings.mjs`.
