# Decisions: the quest page's title and the line under it

## The header line (round 61, 23 Dec 2026)
The round asked how the parchment lays out its information, in pictures (no playground). Shown "Level 54 ·
[swirl] Blackrock Depths" with a line running on from it, the user: "The only thing that I actually don't mind is this attachment here. I
don't like my current in-game icons used to denote a group quest ... using the icon for dungeons there and what the dungeon name is. But
the level is fine ... that's the only change I would accept right now". It changes the approved page's line of 22 Dec (`page.md`).
- **Built** (`K.BuildLevel`, `PageBlocks.lua`; `K.PlaceRun`, `PageInk.lua`; sizes `L.level`): the level, then what sets the quest apart, and the soft
  rule from there to the right, clear at its end. No rule between the title and that line any more.
- **No place's name on it, for any quest** (23 Dec, seen in game as "Level 58 · Raid · Tanaris · Complete"): "you can leave out the name of the zone from
  the tagline ... And any location zone that might be there for any quest". A dungeon, raid or PvP quest: its icon, then that word; a battleground
  is PvP's. Another tag (Class) is a word. (Until then a dungeon had its name there.)
- Elite: "Elite" with its icon; in a dungeon the word alone, as the dungeon has the icon.
- What the quest has come to follows its words: "Complete" (`C.stepDone`, the list's finished green in ink) or "Failed"; a chain step the same,
  with "Not yet" or "Done". Nothing at the line's right end any more.
- **The elite icon** ("EliteIcon", `Core/Widgets.lua`): the gold dragon of elites' name plates
  (`nameplates-icon-elite-gold`), in place of the two yellow people. The user: "For group quests, use
  number 1, the gold dragon"; shown with it: the silver dragon, the ring of a dragon, a skull, the group finder's eye.
- **PvP**: your side's crest ("PvPBadge"), as before the list's battleground names, not the crossed swords. The user: "is it possible to use the crest
  that we do on the quest list zone names one for PvP zone quests? Use those."

## The map behind the title (round 61, 23 Dec 2026)
The user, on four pages: "I do want 3, which is the map behind the header. I think that looks fantastic"; it "just looks really good as it is". Then, of six
ways to show a quest is complete: "I like the map comes in the color, but I don't want there to be the question mark ... whenever we complete the quests, it
just gets color. That wee bit of the map, in that very subtle way." Then, of eight flourishes: "Build A and H together" (A the word, H the spread).
- **Built** (`UI/Page/PageMap.lua`, `L.pageMap`, pieces as `HeadMap.lua`'s): a slice of the zone's own map at the top right in the page's brown, the quest's
  place always at the same spot of it: its first goal's known place; with nothing to do on the way, whom it goes to; else what its zone is known by.
- A dungeon's or raid's big painting likewise; one without (Onyxia) its door on the zone outside. A battleground, or a place with no map: none, as pictured.
- Complete: the same bit in its own colours, there at once on a page opened later. Completed as you look: they spread from the quest's place, once, in 0.9 s.
  Failed: brown. The masks leave more brown by the words, so the level line reads over a bright map.
- Each map as bright as the next: its brown and its colours are set against its own mean light (the third number in `L.headMap.at`; a painting's `low`).
- "Complete" is there because some zones are brown already (Eastern Plaguelands) and a battleground has no map.
- **Built with it, as on the approved picture:** the headings' rules run on beside their words, not under them; "3 of 3", not "3 of 3 done"; a done goal is its
  name alone, its tick saying the rest, and a failed one its name with the quest log's red cross; the scroll bar at the page's right edge, from under the corner's
  metal (the user: it "seems a little bit kind of coming out from the right a little bit too much").
- Turned down: the goals as a trail with the map under them, the map at the page's foot, any "?" on the map or in the line ("That really does not look good at
  all"), a gold line, "Return to ..." as a last goal, the big letter in green, colour bit by bit.
- **In game 23 Dec:** the level line (elite, dungeon, raid), the map in brown and in colour, "Complete", the spread and the page's squeeze (no gaps between
  the map's pieces), the scroll bar. The crest and the spread were tried on a delivery, as the log had no PvP quest. Not seen: a failed quest, a
  battleground's page, a quest finishing as you look, the page in combat.
- **Found there:** after a PvP quest the next page's dragon, dungeon or raid icon was cut off: `SetAtlas` keeps an earlier `SetTexCoord`, so `ns.SetIcon`
  resets it first. In game, crest to raid and back.
- The line without place names: in game on an elite, a dungeon, a raid quest and a dungeon step (it also ends the long lines over the coloured map).
