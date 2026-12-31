# Decisions: the window's textures (round 46, built 23 Dec 2026; the list's pictures, round 67, 24 Dec)

Playground: https://claude.ai/artifact/8he9m5ypS7swjipm8Zg6jZ ("Clean Quest Log textures", the approved page).
It replaces round 45's textures (22 Dec; "What it replaced" below).

## What the user asked for
- 22 Dec: "I'm not sure I'm happy with all of my options ... Maybe the texture strength needs to be darkened more ... how
  we can not make it visually overwhelming in terms of the quest list". Then: "I do not like things that are grainy with a
  lot of detail ... The collections is probably like the gold standard in terms of ... the amount of texture at play."
- "I would like it if rewards, quest chain, and quest list would have deep book and collections as their options, and for
  each of those individually, the user can designate the strength and the darker in the settings".
- Art at the foot of the list, then called the list footer: asked for 22 Dec, **removed 24 Dec** (below).
- Not textured: the picked quest and the pointer's row ("in line with like how World of Warcraft does its hovers"), the
  Settings window, the reward slots ("I do not want the reward box changed").

## The picks (23 Dec 2026)
"allow all of them to be options", "add it all as like settings and configurability", "a high degree of quality so the user
knows exactly what it is they're changing there and what things reflect what". Each part has its own settings and none
follows another (to begin with: the user's own settings, `settings.md`, 24 Dec):

| Part | Choices | To begin with | Sliders |
|---|---|---|---|
| Quest list | Collections, Old book, Smooth, and since round 67 six engravings (below) | Old book | Darkness 65 |
| Inside a zone | Zone maps; Dungeons, raids and PvP: on or off | both on | Strength 100, Darkness 20 |
| Zone headings | Zone map, Old paper, Carved lines, Simple (`zone-headings.md`) | Zone map | Strength 90 |
| Reward choice box ("Choose 1 of 2") | none: its strength only, 0 to 300% | 120% (100% is as it was) | Strength |

- **Since round 66 (23 Dec 2026, `settings.md`) only these are settings.** The rest is fixed as it was by default
  (`Logic.TEX_FIXED`): Collections on the chain and the rewards, sandstone on the title bar and the paths.
- **The list footer is gone (the user, 24 Dec 2026):** "can you remove the list footer section entirely? That means all of the
  options that we've provided them there for textures ... and anything to do with that", as a simpler list is coming. Out: its
  row and Strength in Settings > Quest list, its drawing, five pictures (5 MB) and the tool that drew them. A save's picks
  (`footList`, `footListStrong`) are dropped. Nothing is drawn under the quests now but the list's own background, with the
  soft shadow under a short list. Don't bring art there back unasked. In game 24 Dec: right on all three
  backgrounds, with a zone open and with none.
- The chain: "make it defaulted then to collections".
- **The window's frame has no setting**: "thin line kind of reveals things a bit too much ... just stick with what we have
  current day. We can kind of come back to that." The title bar's Dark wood is out.
- **Alliance and Horde window frames: dropped by the user, 31 Dec 2026** ("Drop them"). Picked in round 67 (23 Dec) as options, never by the character's faction: T1, low wings over the title
  (Alliance), T4, diamond and horns (Horde), each with the faction frame, quieter; never built.

## The list's pictures (round 67, 24 Dec 2026; https://claude.ai/artifact/WKFK14UnVcgjUwnimJ3K6F)
- **Old book** takes Deep book's place ("Replace Deep book"; the name is the user's), saved as `book` still. Of six ways to merge the
  book with the Collections stone, "I think number 2 is actually probably the best one": the stone stays even, the painting's own
  lines and shading darken and lighten it. A book carved into the stone was turned down: "we kind of lose a lot of the detail of the
  book ... I love how the book looks, in the original". Never redraw or simplify it.
- **Six ancient engravings**: the Alliance's lion from the top (A2), from the side (A4) and its banner (A9c); the Horde's sign the same
  three ways (H2, H4, H9c). "A part of the rock behind it ... worn down over time ... an imprint of the ages"; at 70% strength.
- **Choices only: nothing is ever picked by the character's faction.**
- **One size, one place** ("They should remain statically the same size"): the rows cover it, it never grows, moves or scrolls.
- **While the zone maps are on it never shows behind the quests or the headings** ("so many overlaying textures"): plain stone there, the
  picture from the last zone's foot down. With both of Inside a zone's switches off it shows behind the quests too ("maybe we can offer an
  option"), no setting of its own. Zone headings with a picture stay on plain stone; Carved lines have none, so there it is whole; Simple: `simple-headings.md`.
- Its colour is the look's light, its shade black; checked against the approved pictures in all ten looks. Its settings: `settings.md`.

## Built
- Rules, pure: `Core/TextureRules.lua` (what each part may wear, the colours in each look), `UI/List/HeadRules.lua` (a heading's
  slice of a map). Sizes: `Core/Layout/Textures.lua`, from the page's pixels. Saved account-wide; read with `ns.Tex(part, what)`.
- Drawn: the panels `UI/Frame/SurfaceArt.lua`, the two bars `BarArt.lua`, the headings
  `UI/List/HeadMap.lua`, the choice box `UI/Page/PageSlots.lua`. Their settings: `UI/Options/PageList.lua`.
- The stones, the Collections shadow and the book are the game's own files (`tools/art-src/tile_*.png`,
  `collections_corner.png`; `list_book.png` holds the book's dark and light, `list_*.png` each engraving, as approved at 594 x 837).
- A list picture is one grey texture, `Logic.TEX_ART` naming its file: black that much, then the light that much, worked into one alpha and
  one grey, so it draws as the approved two layers do. On the panel from `SA.ShowArtFrom(y)` down; behind an opened zone's quests on its
  own ground (`UI/List/OpenZone.lua`), the same part of the picture as the panel has there.
- The stones are grey pictures tinted in the look; in Game classic they are the game's own colours.
- A heading's map is the zone's own, what you have explored on it over the base (`ns.MapFiles`). A heading with no map (a class, a profession) is a Simple one (`simple-headings.md`).
- The title bar's stone is a frame of its own over the frame's opaque strip, under the buttons (`F.titleArt`).
  The user, 23 Dec: it "doesn't actually extend all the way to the left there behind the icon ... it's actually higher than the frame on
  top of it ... This should actually sit as if it was like underneath the frame". The game's corner picture (the book's ring) has a
  piece of the bar on it, over ours: a second piece lies on that, cut along the ring by `Media/TitleRing`; both start 3 px lower, under
  the frame's gold and its dark line. In game 23 Dec: as drawn, on one `/reload`.

## What it replaced (round 45, 22 Dec 2026; https://claude.ai/artifact/24wrkaaXk9b1DUatGekuFW)
Old book, Parchment and the two crests at Faint, Soft or Clear, a Rewards area of its own and Blur, in Settings > Colours.
Its saved keys (`panelArt`, `panelArtLevel`, `panelArtBlur`, `rewardArt`) are cleared; its art is out of the repo. Learnt:
- Draw the prototype's own picture at its size; a stand-in was "nothing like what you had in your mocks".
- Art laid over another texture loses its dark half; one finished picture for each panel.
- The book at Blizzard's own proportions, never widened. A live blur gives blotches in the client.
