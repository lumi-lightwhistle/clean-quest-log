# Decisions: Swap's open and back

How opening a quest and going back in Swap move and sound, word for word: the three choices, the presses and the
squeeze, the fades and the slide.

## The rewards pinned, bigger medallions (14 Dec 2026)
Superseded parts: `docs/history/decisions-archive.md`, The rewards pinned, bigger medallions (a measurement, the "away" punch back, finish the press and the dissolve: see the bullets after them).

- The squeeze on a quick right-click, measured per frame (15 Dec): the hold starts on the press and Back on the release
  at once; the page is gone (alpha 0) by the 5th frame while the squeeze is under half way (< 1% smaller), so a quick
  click hardly shows it; held, the parchment's corner moves in ~3 px, the text stays crisp. As built (SwapPress.lua,
  SwapMotion.lua unchanged but for ns.ShiftPin); scaling the text too would bring back the row's "jittery" text.
- The squeeze back to the page alone (15 Dec 2026). The user: the squeeze no longer felt as when it was first built
  ("pressed in, then away"). Cause: a later change (02:23) squeezed the text's clip and the pinned rewards' clip with
  the page. In game a Scale animation on a frame that clips its children hides every icon inside it while it plays
  (turn-in, chain, reward medallions vanished at 98.5% and 90%) and leaves the text full size, cut at the clip's edge.
  SwapPress.lua squeezes F.page alone again, as first built; test_swapmotion checks the clips never get one. Checked
  in game after /reload: held at 98.5% every icon stays and Back shows pressed; right-click Back lands on the list.
- The page's pushed look (15 Dec 2026). The user: holding the right button, "only the parchment paper in the back"
  moves; "it doesn't feel like my right click is pressing". No animation reaches inside the page's clips here (a
  Scale hides their icons, a Translation does nothing), so the press is by placement: while held, the text area and
  the pinned block sink 1 unit right and down (`swapMotion.sink`, Blizzard's pushed label) and a dark wash
  (`C.pagePress`, 16%) lies over the whole page; let go, both come up at once and Back takes over. The parchment's
  squeeze stays. The wash is shown before the squeeze starts: a frame shown while its parent's Scale plays drew as a
  small square. In game: held, parchment (207,157,94) to (173,132,78), text 2 px right and down; let go and after
  Back, exactly as before; no errors.
- The press leaves with the page (15 Dec 2026). The user saw a flicker on letting go: the wash and the sink came up
  as Back began. Now a right-click Back keeps them (SwapPress.lua goes Back itself, then sinks the text area again
  after Back's relayout placed it afresh) and they come up at the motion's end (ns.SwapPressDone), when the page has
  gone; let go off the page, they come up at once as before. In game, a quick click per frame: wash on and text sunk
  (57.6) on every frame from 0 to 179 ms while the page fades 1.00 to 0; afterwards wash off, text back at 56.57.
- Performance and smoothness review of both motions (15 Dec 2026). The user: the crossfade "doesn't load in as snappy
  as before" and the rewards, divider and frame look "really jittery"; asked to make both far more performant and
  smooth. Measured in game first: no performance problem (8-12 ms frames, ~107 fps, one relayout on the first frame,
  3 placements a frame after). What was wrong: (1) the crossfade's list faded out evenly over the whole 0.2 s while
  drawn over the page, so its rows lay over the page's text for most of the fade (the muddle seen as jitter), and the
  page came in on the gentler curve; (2) the slide moved by fractions of a pixel: text snaps to pixels, textures don't,
  so the rewards' numbers and icons stepped apart; (3) every frame re-anchored the page's text frame, even with nothing
  moving. Now (SwapMotion.lua): the crossfade's page comes in on the first build's snappy curve (SNAP) and the outgoing
  pane is gone in the first 30% (`swapMotion.out`); the slide stands on whole screen pixels (ns.XPPixel); a layer is
  re-anchored only when its pixel changes. In game: crossfade open, list 0.28/0.10/0.04 and page 0.41/0.64/0.74 over
  the first 3 frames, 0 placements a frame after the first (was 3); slide positions all multiples of the 0.556-unit
  pixel. test_swapmotion checks both, and that a crossfade frame re-anchors nothing.
- Fade through: the writing never doubles (15 Dec 2026). The user: the crossfade "doesn't go to like 100% opacity at
  any one point ... it just stops like halfway there and then just completely disappears"; on a quick click "the text
  and stuff stays on afterwards for a bit"; do what the best do, and restructure if needed. Recorded per frame: the
  dissolve drew the list's writing over the page's (both readable mid-motion), GLIDE's tail left the outgoing pane at
  10-30% for over half the motion before it was cut, and the header's controls switched at once; the list's surface is
  dark slate, the page bright parchment. Now (SwapMotion.lua) Material's fade through and shared axis (MDC-Android
  FadeThroughProvider, threshold 0.35; MaterialSharedAxis X; standard easing 0.4, 0, 0.2, 1): the slate crossfades over
  the whole motion, the outgoing writing goes in the first 35% of the eased progress and the incoming comes after it,
  never both; the slide runs the whole motion; a turn starts where it stands (`swapMotion.seam` scaled by the outgoing
  writing). In game (~8.5 ms frames): fade open, the list's writing gone by ~60 ms, the page's 0.03 to 1.00 after it;
  slide text 30 to 0 (Back 0 to 30); four fast open/Back pairs, worst overlap of the two writings 0.000.
- The list's controls on one frame (15 Dec 2026). The user, through the golden-tests chat: "I'm ready for the hit to
  be taken if what you think is the best pattern and structure", "Yes, send this decision. Go ahead." `F.listCtl`
  (Toolbar.lua) holds All, Ready, the divider, the search and the fold: Swap's page hides it as one, the motion fades
  it with the list's writing (each control was hidden on its own, so the row popped). Goldens rebaselined once for it
  (`golden.py --remap`: only F.listCtl and the controls one level under it).
- Back on the release (15 Dec 2026). The user: "a quick right click will actually finish the animation. So if we do it
  quickly, that's why it feels like it's not as snappy". The wait for the press ("finish the press", above) is gone:
  Back starts on the release and the squeeze goes on to its end as the page leaves. In game: Back 1.3 ms after the
  button came up.
- A deeper page squeeze (15 Dec 2026). The user: "make the squeeze just a little bit more pronounced ... a little bit
  too subtle". The page 98.5% to 97.5% (`swapMotion.page`), the wash 16% to 20% (`C.pagePress`); the sink stays 1 unit,
  Blizzard's pushed-text offset. In game, held: the parchment draws in, every icon stays, Back pressed.
  Then the user: "now it's become jittery because of the text. Maybe we need to revert that": the page is back at
  98.5% (the text doesn't scale with the parchment, so a deeper squeeze moves the paper under still text); the 20%
  wash stays (a still layer). Recorded in game, a quick click per frame: the text sinks 1 unit on the press, stays
  sunk through Back and comes up at 157 ms with the page gone; its writing fades out over ~40 ms.
  Checked in game at a test squeeze of 0.9 (then 0.985 again), both rewards looks: only the parchment shrinks; the
  text, the medallions and Blizzard's pinned block keep size and place. Nothing scales the page's text.
- A row's click without a change of shade (17 Dec 2026). The user: "whenever you click, it presses down, and then
  whenever you release, it goes to then a different shade ... It would be like butter." Two steps showed:
  - the press tint went deeper in one frame;
  - on the release the pick redrew the leaving list, so the band jumped to the clicked row and its title turned
    white as the list faded.
  Now:
  - the tint eases between the hover's and the press's depth over the press's 90 ms, both ways (`RowInput.lua`);
  - the leaving list keeps its look while it goes and is drawn with the pick once it has gone (`ns.listLater`,
    Selection.lua, SwapMotion.lua's finish).
  In game, probed 40 ms after the release: the clicked row has no band and its full press tint. After Back the band
  is on the pick alone.

## Swap's open and back (15 Dec 2026)
The brief: make opening a quest and going back in Swap feel tactile and high quality, subtle, in the game's idiom,
interruptible, never animating unseen. Playground: `CQL-session-prompts/35-open-back/` (published as "Open and back
feel"). The user's picks, word for word:
- "press both; squeeze row subtle; motion fade; open 200 ms, back 160 ms; ease decel; mid-click turn; right-click btn +
  page squeeze subtle; return mark none; sound book" and the same with "motion axis 30u", and "I want instant, the
  crossfade, and the slide and fade. So they have an option to choose from" (instant = "the way it is today").
- "The squeeze should be on the right click close" (the page squeezes while the right button is held; the row's
  squeeze on a left press stays, as picked).
- Built: `db.swapMotion` "instant" / "fade" / "slide" (the cog, Layout: "Swap opens and goes back": At once,
  Crossfade, Slide and fade). Default "slide" (my call: the user's last pick; one click in the cog changes it).
  `UI/Frame/SwapMotion.lua` (the motion), `SwapPress.lua` (the presses); sizes `L.mm.swapMotion`.
- In game the panes (their art) fade in place and only what they hold slides (the list's rows, the page's text,
  inside the clips they already have), so nothing slides over the docked map; the mock slid the whole pane. The
  pinned rewards and the button strip fade with their pane. The press and the sounds go with the motion: "At once" is
  exactly as before (no press, no sound). Sounds: IG_SPELLBOOK_OPEN / CLOSE (the mailbox letter's book).
- "Strong ease-out" is CSS's cubic-bezier(0.05, 0.7, 0.1, 1) in a Lua stepper (the game's AnimationGroups only ease
  IN / OUT / IN_OUT); the squeezes are the game's Scale animations (OUT), held by a long end delay.

Superseded parts: `docs/history/decisions-archive.md`, Swap's open and back (the Game-checked 15 Dec log).

- 15 Dec, the user: the row's squeeze "causes the text to look weird and it looks jittery ... make it 100 times smoother";
  on closing "the slide-in is very, very quick and doesn't really match the mock feel". Measured in game (110 fps, no
  stalls): the picked strong ease-out moved 45% in the first frame, and the incoming content slid while still clear
  (on Back about 4 of its 30 units were seen). Now: an ease-out cubic (0.33, 1, 0.68, 1), the incoming content slides
  only once it shows (all 30 units seen), a stalled frame slows it (steps of 50 ms at most), and the row's squeeze is
  its tint only (the text stays crisp, 1 unit in). The page's right-click squeeze still scales the page.
- 15 Dec, the user: an option to turn off the open and close sounds. The cog, Layout: "Sound on open and back"
  (`db.swapSound`, on by default, greyed with "At once", which is silent anyway).

## The settings window (15 Dec 2026)
- 15 Dec, the user: a quick right-click still read as a step. Now the wash fades in with the squeeze (90 ms, OUT), and
  Back takes the parchment's squeeze on from where it stands to half as deep again (97.75%) over its 160 ms
  (`ns.SwapSqueezeOn`), so press and exit are one movement. Measured in game frame by frame: an instant click and a
  release 60 ms in both go 1 -> 0.9775 with no pause at the hand-off.
