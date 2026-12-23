# Decisions: the window's textures (round 46; built 23 Dec 2026)

Playground: https://claude.ai/artifact/8he9m5ypS7swjipm8Zg6jZ ("Clean Quest Log textures", the approved page).
It replaces round 45's textures (22 Dec; "What it replaced" below).

## What the user asked for
- 22 Dec: "I'm not sure I'm happy with all of my options ... Maybe the texture strength needs to be darkened more ... how
  we can not make it visually overwhelming in terms of the quest list". Then: "I do not like things that are grainy with a
  lot of detail ... The collections is probably like the gold standard in terms of ... the amount of texture at play."
- "I would like it if rewards, quest chain, and quest list would have deep book and collections as their options, and for
  each of those individually, the user can designate the strength and the darker in the settings".
- The foot of the list: "looking like it was embossed like into the background", in different shades; "do the corners like
  the cobwebs do"; behind the quests, so it shows under a long list too.
- Not textured: the picked quest and the pointer's row ("in line with like how World of Warcraft does its hovers"), the
  Settings window, the reward slots ("I do not want the reward box changed").

## The picks (23 Dec 2026)
"allow all of them to be options", "add it all as like settings and configurability", "a high degree of quality so the user
knows exactly what it is they're changing there and what things reflect what". Each part has its own settings and none
follows another (to begin with: the user's own settings, `settings.md`, 23 Dec):

| Part | Choices | To begin with | Sliders |
|---|---|---|---|
| Quest list | Smooth, Collections, Deep book | Deep book | Strength 100, Darker 15 |
| Quest chain, Rewards | the same | Collections | Strength 100, Darker 20 |
| Zone headings | Thin line, Zone map, Old paper (`zone-headings.md`) | Zone map | Strength 90 |
| Foot of the list | Nothing, Old scroll, Scrolls, Cobwebs, Leaves, Hooks, Thin curls, Carved | Scrolls, Pressed in, Natural | Strength 40 |
| Foot of the chain | the same | Nothing | Strength 100 |
| Title bar | Plain, Collections, Sandstone | Sandstone | Strength 100, Darker 15 |
| Path and tabs | Collections, Sandstone | Sandstone | Strength 100, Darker 20 |
| Reward choice box ("Choose 1 of 2") | none: its strength only, 0 to 300% | 110% (100% is as it was) | Strength |

- A foot's picture sits Pressed in, Raised or Flat, in Natural, Dark, Gold or Pale; the cobwebs keep a pair of their own
  (Flat, Pale to begin with), the others share one.
- The chain: "make it defaulted then to collections, but don't have it auto take on the foot of the list style ... its own
  separate settings".
- **The window's frame has no setting**: "thin line kind of reveals things a bit too much ... just stick with what we have
  current day. We can kind of come back to that." The title bar's Dark wood is out.

## Built
- Rules, pure: `Core/TextureRules.lua` (what each part may wear, its saved keys in `Logic.TEX_FIELDS`, the colours in each
  look), `UI/List/HeadRules.lua` (a heading's slice of a map). Sizes: `Core/Layout/Textures.lua`, from the page's pixels.
  Saved account-wide, `Settings/Textures.lua`; read with `ns.Tex(part, what)`, set with `ns.SetTex`.
- Drawn: the panels `UI/Frame/SurfaceArt.lua`, their feet `FootArt.lua`, the two bars `BarArt.lua`, the headings
  `UI/List/HeadMap.lua`, the choice box `UI/Page/PageSlots.lua`. Settings > Textures: `UI/Options/OptionsTextures.lua`.
- The stones, the Collections shadow and the book are the game's own files (`tools/art-src/tile_*.png`,
  `collections_corner.png`, `book_closed.png`). A foot's shapes are traced as smooth strokes over pieces of the game's art
  (`tools/foot_art.py` names each), sharp at any size, into four maps each: shape, slopes that face up, slopes that face
  down, shadow. So one picture gives every finish and shade in every look.
- The stones are grey pictures tinted in the look; in Game classic they are the game's own colours.
- **Under rows the art's light parts quieten and its dark ones stay** (`Logic.FootTones`, `under`): a word is never eaten.
- **A picked foot picture on the chain makes the panel taller** (`ns.ChainFootRoom`): that panel is as high as its steps, so
  the picture would lie behind them. With Nothing its height is as before.
- A heading's map is the zone's own, what you have explored on it over the base (`ns.MapFiles`). A heading with no map (a class, a profession) keeps the thin line.
- The title bar's stone is a frame of its own over the frame's opaque strip, under the buttons (`F.titleArt`).
  The user, 23 Dec: it "doesn't actually extend all the way to the left there behind the icon ... it's actually higher than the frame on
  top of it ... This should actually sit as if it was like underneath the frame". The game's corner picture (the book's ring) has a
  piece of the bar on it, over ours: a second piece lies on that, cut along the ring by `Media/TitleRing`; both start 3 px lower, under
  the frame's gold and its dark line. In game 23 Dec: as drawn, on one `/reload`.

## Settings > Textures (the page's overhaul)
- At its top a small picture of the two windows, each part in what it wears now; pick a part there or by its name (what it
  wears stands beside it). Under it that part's own choices, drawn as the real thing, then its sliders. One part at a time,
  so nothing on the page is about another. Every part but the two feet fits without scrolling.
- Pointing at a part or its settings edges it on the real log, with no tint over it: the tint hid the shade being judged.
  Something not on show says how to see it ("Back shows it").
- The rest greys what has no effect: Strength on Smooth and Plain, how a foot's picture sits with Nothing.

## What it replaced (round 45, 22 Dec 2026; https://claude.ai/artifact/24wrkaaXk9b1DUatGekuFW)
Old book, Parchment and the two crests at Faint, Soft or Clear, a Rewards area of its own and Blur, in Settings > Colours.
Its saved keys (`panelArt`, `panelArtLevel`, `panelArtBlur`, `rewardArt`) are cleared; its art is out of the repo. Learnt:
- Draw the prototype's own picture at its size; a stand-in was "nothing like what you had in your mocks".
- Art laid over another texture loses its dark half; one finished picture for each panel.
- The book at Blizzard's own proportions, never widened. A live blur gives blotches in the client.
