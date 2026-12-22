# Decisions: the chain's drawer over the map

How the chain's panel sits over the map (13-14 Dec 2026). Its four tabs, the selection panel under them and the rounds
word for word: `docs/history/decisions-archive.md`, "The quest chain before round 44". What replaced them:
`chain-panel.md`.

## Still so
- Depth d4 (the user's pick, "make the chain panel over the map less flat"): a soft shadow (`SoftShadow.tga`, 12, alpha 0.6)
  on the map side and below, a 0.8 bronze line on the drawer's open sides (`F.mmEdge`).
- Its top is always flush under the header, its foot flush on the footer when the panel reaches it; a short chain stops
  above it and keeps its foot line.
- The game's "Dungeon" atlas (green "Raid" for raids) marks a dungeon; its art fills 75% of the tile, so it is drawn 1.4x
  its box, centred (Layout `swirl`). Raids are a fixed list of area IDs (`Logic.RAIDS`).
- A step's place is where it really sends you: its objectives' zones, then the giver's and the ender's; the filed zone only
  as a fallback (`Logic.StepAt`).
