# Decisions: the scroll bars

How the bars of the quest list, the quest page and the chain panel (Steps and Rewards) look and move: `Core/ScrollBar.lua` (the groove, the
plain bar), `Core/ScrollThread.lua` (how the thread goes), `Core/ScrollStitch.lua` (its pictures), `L.scroll`, `L.barFade`, the pictures in `tools/scroll_art.py`. Where they stand and what drags them:
`list.md`, "The scroll bars' gutters"; `Core/Scroll.lua`.

## Round 92, "Pulled" (31 Dec 2026)
The user, of the flat bar shown only under the pointer: "I don't like the one that we have currently"; asked for Clean Quest Tracker's
Wisp in its place, "and how it would denote that there is a scroll".
- Round 1: A, the Wisp as it is; B, the Wisp in a lit stretch; C to E, the tracker's other bars and one at the pane's edge. Of B: "it's
  dimmer whenever the mouse is away, and then it's brighter whenever the mouse is on it" liked, but "I want more indication, really,
  whenever it's scrolling ... that it's been pulled down"; of A: "a bit hard to see".
- Round 2, films: B1 Steps back, B2 Pulled, B3 Comet. "Build Pulled", then "This should replace the current one ... So this is the
  default": for everybody, the old bar gone, no setting. Built, and seen in the game.
- **Then, in the game: "I don't like it. It's a bit too much. The one I have in the tracker seems a lot more likable."** Of the lit stretch:
  "the wisp is at the top, but yet it's stronger much below it"; of the light: "the glow on the left hand side compared to the right hand
  side ... doesn't look right"; "It's a bit more subtle ... let's just do the tracker version actually". So **A, the tracker's Wisp**; the
  lit stretch is gone and not to be offered again. Built: "Feels right" (31 Dec 2026).

- Then doubted: "I'm not too sure whether this actually fits the quest log ... a little bit too standout". Never committed, gone.

## Round 92, the thread and the plain bar (rounds 4 to 13, 1 Jan 2027)
Asked for "a subtle thing ... a high degree of quality look", a groove, and "things should never be fully pointed". Liked: a soft inlay, as a
nail pressed into paper, that widens round what lies in it; a stitched one that sews as it goes. **Both are built, to pick from in the
settings** ("I want you to build them both ... make them a setting"): `scrollLook`, "Scroll bars" on the Window page, Plain bar ("The plain
bar should be default") or Thread. Released in 1.8.0.
- **Plain bar** ("C, fuller", "we can lock that in"): a bar in the middle of the groove ("why is it that it looks like it's off center"),
  light running to its front as it goes, the groove giving way before it and closing behind. In the game: not "quite as thick", and no
  "pointed with the roundedness at the end ... perfectly rounded": 5.2 px wide at 1.8 a unit (was 6.2), each end half a circle, its sides'
  shade carried round it; the groove as it was. Then "why is the plain bar so bloody big ... like half the size": half as long as the
  share that is seen. Its length never changes as it goes (drawn out behind like the thread: "I didn't really want to make it stretch at
  all"). What moves is the soft glow in it: down the bar as you scroll down, up as you scroll up, "not all the way, not harshly", then it
  "eases back to spreading throughout the whole bar". About 10% less bright than it was with the mouse on the pane ("a little bit too
  bright"). Then "a stronger glow whenever we scroll, and only whenever we scroll", gathered in the quarter at that end; at rest the bar
  is as it was. Then "looking good", but further to the end it goes to, and it goes out there ("just dissipate out there and within that
  quarter"): going back to the middle, as it first did, "makes it feel like it's going against you a bit". Out at rest, it starts from the
  middle again unseen.
- **Plain bar on the quest page**: still, with no glow ("it doesn't work with the glow ... a bit more static"), and a soft sepia, the
  brown of the paper's torn edge, with a lighter shade round it: the ink one was "a little bit too dark and doesn't kind of fit the page".
  It need not be as the list's, but "fit better and be a bit more subtle". Its size is fine. The thread there keeps its ink.
- **Thread** ("number one is definitely it"): one piece of string of a fixed length, sewn along the groove. Its front comes up out of a hole
  towards you, over and down the next; the loops behind are pulled tight. "I want it to be purely vertical, and then the depth is going like
  towards the screen": nothing ever moves sideways; size, light and shade alone show the height.
- **Its tail** is the same string's other end: it comes through the same holes as the head does. A tail that whipped was turned down ("looks
  absolutely terrible ... too whippish"): nothing elastic or sideways, no swing past its place.
- **Its speed**: first "it's too speedy", so "Gentle, longer" was picked from films: all of it glided after the page, six stitches long. In the
  game that was wrong: "it lags behind ... very unresponsive. I want it to be very responsive ... the same thing that we do with the Wisp,
  where the tail kind of like drags behind ... snaps into to catch up". So now **its front is where the page is in every frame**, and the tail
  drags behind (the string drawn out for that moment) and snaps in, home as the page stops. The
  Wisp's own numbers left the tail creeping for 0.8 s, which a faint trail hides and a string doesn't. Never again a front that trails the page.
- **How taut**: "a bit more taut", less stretch and more snap twice, then stretchier twice, then a limit: from three notches "expand up
  to, say, 4, 4.5 ... keep the snappiness". Then "not feeling the stretchiness ... a wee bit too snappy ... bring it up to 5 notches ...
  loosen up on the snappiness": a stretch has to be seen for a moment to be felt. A click draws it out to 4.3, a fast scroll to 5 and no
  further; home 0.1 s after the page. Hurrying the Wisp's catch-up only made it quicker, as that eases in; now the tail is on a taut
  string's pull: it holds, comes the faster the nearer, and stops dead at home (no swing past it: that is the whip again).
- **Whole notches** ("Yes, keep the whole notches"): "2 steps forward, 1 step back ... it seems to kind of then bounce back up" as a
  scroll stopped. Two causes: at rest its front was drawn back into a hole it had barely left, and the front loop went flat with a wobble.
  Now it only ever lies in whole stitches, never goes back, and goes flat without a wobble. Its notch is known from where the pane's glide
  ends (`bar.ending`), and it goes there in step with the pane, so its front lands with it: no stitch after the page is still. In the hand: the
  nearest notch. At the track's end only when the pane is. Its cost: where a click is less than a notch, some clicks move the page and not
  the thread.
- **Its length**: three notches, fewer on a short track. Six was for the glide, then four ("reduce it in size, height"), then "down to 3".
- Turned down, not to be offered again: the lit stretch, the Wisp, "sewn" and "twisted" looks, pointed ends, the whipping tail.

The Window page shows a longer example list beside it, so that there is a bar to try.

My calls: no motion when a pane or what is in it only changes its length, or comes into view; the gold is softer with the pointer off the
pane, the groove is not; the chain's groove begins clear of the line over it (`L.lbar.top`).

**How it is drawn.** Each state of a stitch (how high, how much of it is there) is a cell of two pictures; a stitch never moves, only its cell
changes. The painter that made the films is `tools/scroll_art.py`'s source: the built bar was laid beside them, frame by frame.

**In the game** (1 Jan 2027): both on the list and the page, the thread dragged, the setting tried on by pointing; no errors. That was
the thread that still glided; since then the user tried each version: "all good". Not: a chain long enough to scroll, a fight.

**Room.** The Wisp's glow was cut off at one side; the places made for it stay: the list's bar midway between the tick boxes and the frame
(`L.thumb.r`), the chain's as far (`L.lbar.r`), the page's clear of the paper's dark edge (`L.ps.bar.right`). Each bar has a frame of its own
that nothing clips (`bar.rail`).
