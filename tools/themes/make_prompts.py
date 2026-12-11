"""make_prompts.py: write Default's Codex prompts to art-src/themes/default/prompts/ (one per sheet) and jobs.txt
(job and the crop it attaches). Another theme gets its own copy of this file with its own wording."""
import os
from common import ART
HEAD = """Use your image generation tool to create ONE image and save it as {out}.png in the current folder. Do nothing else: no other files, no code, no scripts. Ask the image tool for a TRANSPARENT background (true alpha) and save the generated image as it comes, without resizing, cropping or recolouring it.

Two images are attached. The first is a complete World of Warcraft style quest log window, the user's approved concept: it is the style authority. The second is a close crop of the part you are painting.

"""
STYLE = """Material, colour and finish (this matters most): match the concept exactly. Dark aged bronze and brass with warm gold highlights on the raised edges, deep brown-black shadows in the recesses, carved high-relief ribs and thorn-like curling spurs, dark brown wood-grain inlay where the concept shows wood. Same palette, same contrast, same lighting from the upper left. Not brighter, not more saturated, not more orange, not cleaner or more modern.

Thickness and bulk: paint the FULL thickness and depth of the concept, NOT slimmer. An earlier attempt came out too thin, too flat and too plain: this time keep the chunky high-relief carving, the deep bevels, the sharp spurs and every motif at the size the concept shows them. (The game scales the art down itself when it needs a slimmer version.)

Isolation: a clean, isolated game UI sprite. No text or letters anywhere, no icons, no buttons, no quest list, no parchment, no dark window interior, no background, no floor, no drop shadow or glow haze outside the metal. Every pixel that is not part of the frame ornament is fully transparent. Edges are crisp, with no white or coloured fringe.

"""
P = {
"corner_tl": ("1536 x 1024 landscape canvas, split into a left half and a right half. Paint TWO variants of the same piece, one in each half, each kept inside its own half with a little transparent gap between them.",
 """The piece: the window frame's TOP-LEFT CORNER as in the crop: the carved bronze corner with its curling thorn spurs, the start of the top rail (bronze mouldings around a dark wood plank band, a thorn spur rising from its top edge) and the start of the left rail (a bronze post wrapped by a twisting rib), and the big round bronze PORTRAIT RING that sits on the corner.
- The inside of the portrait ring is EMPTY and fully transparent (the game draws a book icon there). No book, no small badge, no number, no gem inside.
- Leave out the hanging lantern and its chain: they are a separate piece.
- In each half: the top rail runs off to the half's RIGHT edge and the left rail runs down to the BOTTOM edge of the image, both cut straight and square, so the piece joins straight edge strips.
- Proportions as the concept: the top band (outer metal edge to the gold lip under the wood plank) is about one quarter of the corner's height in the crop; the ring's diameter is about a third of the crop's width; the left rail about one seventh of the crop's width."""),
"corner_tr": ("1536 x 1024 landscape canvas, split into a left half and a right half. Paint TWO variants of the same piece, one in each half, each kept inside its own half with a little transparent gap between them.",
 """The piece: the window frame's TOP-RIGHT CORNER as in the crop: the carved bronze corner with its curling thorn spurs, the end of the top rail (bronze mouldings around a dark wood plank band) and the start of the right rail (a bronze post wrapped by a twisting rib).
- No close button and no red X: just the frame. Leave a plain dark-wood stretch of the top band where the close button sits (the game draws its own button on top).
- No "Quests 14/40" box, no cog button, no blue banner.
- In each half: the top rail runs off to the half's LEFT edge and the right rail runs down to the BOTTOM edge of the image, both cut straight and square, so the piece joins straight edge strips.
- Proportions as the concept: the top band (outer metal edge to the gold lip under the wood plank) is about one quarter of the crop's height; the right rail about one seventh of the crop's width."""),
"corner_bl": ("1536 x 1024 landscape canvas, split into a left half and a right half. Paint TWO variants of the same piece, one in each half, each kept inside its own half with a little transparent gap between them.",
 """The piece: the window frame's BOTTOM-LEFT CORNER as in the crop: the heavy carved bronze corner foot with its curling spurs, the start of the bottom rail and the end of the left rail.
- Leave out the candles, the candle holder and the red scroll: they are separate pieces.
- No XP bar, no "Level 22" text, no Abandon button.
- In each half: the left rail runs up to the TOP edge of the image and the bottom rail runs off to the half's RIGHT edge, both cut straight and square.
- Proportions as the concept: the corner foot as big and chunky as in the crop."""),
"corner_br": ("1536 x 1024 landscape canvas, split into a left half and a right half. Paint TWO variants of the same piece, one in each half, each kept inside its own half with a little transparent gap between them.",
 """The piece: the window frame's BOTTOM-RIGHT CORNER as in the crop: the heavy carved bronze corner foot with its curling spurs, the end of the bottom rail and the end of the right rail.
- Leave out the quill, the blue box it stands in and the coins: they are separate pieces.
- No XP bar, no text, no Close button, no parchment.
- In each half: the right rail runs up to the TOP edge of the image and the bottom rail runs off to the half's LEFT edge, both cut straight and square.
- Proportions as the concept: the corner foot as big and chunky as in the crop."""),
"rail_top": ("1536 x 1024 landscape canvas. Paint TWO variants of the same piece as two horizontal strips, one in the upper half and one in the lower half, each spanning the full width, each about 260 px tall, with a transparent gap between them.",
 """The piece: a straight, REPEATABLE stretch of the window's TOP RAIL as in the crop: bronze mouldings above and below a dark brown wood plank band, a bevelled gold lip along the bottom edge, and low carved thorn spurs along the top edge.
- It must tile horizontally: both ends cut straight and square, and the left and right ends must match each other so copies join without a seam. Keep the big spurs away from the ends; one modest spur group in the middle is fine.
- No title plaque, no gem, no text."""),
"rail_bottom": ("1536 x 1024 landscape canvas. Paint TWO variants of the same piece as two horizontal strips, one in the upper half and one in the lower half, each spanning the full width, with a transparent gap between them.",
 """The piece: the window's BOTTOM RAIL as in the crop, with its small carved CENTRE ORNAMENT (the pointed bronze diamond boss that hangs below the rail) in the middle of each strip. Left and right of the ornament the rail is plain bronze moulding over dark wood, straight and repeatable.
- Both ends cut straight and square, and the plain parts must tile horizontally without a seam.
- Leave out the buttons (Untrack, Share): only the rail below them."""),
"rail_side": ("1024 x 1536 portrait canvas. Paint TWO variants of the same piece as two vertical strips, one in the left half and one in the right half, each spanning the full height, with a transparent gap between them.",
 """The piece: a straight, REPEATABLE stretch of the window's LEFT SIDE RAIL as in the crop: a bronze post with bevelled gold edges and a carved rib twisting around it, dark wood showing between.
- It must tile vertically: top and bottom cut straight and square, and the two ends must match so copies join without a seam.
- Leave out the candle at the bottom of the crop and anything from the quest list."""),
"plaque": ("1536 x 1024 landscape canvas. Paint TWO variants of the same piece, one in the upper half and one in the lower half, each centred, with a transparent gap between them.",
 """The piece: the TITLE PLAQUE behind the words "Quest Log": the long bronze-framed cartouche with pointed ends and a dark wood centre, and the small gold diamond-and-dart flourishes left and right inside it.
- NO TEXT: the centre of the plaque is plain dark wood (the game writes the title there).
- Leave out the blue gem crest above it: it is a separate piece.
- Plaque proportions as the concept: about five and a half times as wide as it is tall."""),
"crest_tick": ("1536 x 1024 landscape canvas as a 2 x 2 grid of four cells, each item centred in its cell with transparent space around it.",
 """Top row, two variants of the TITLE CREST from the crop: the blue faceted diamond gem in its pointed carved bronze mount with swept spurs left and right, as in the concept's top centre.
Bottom row, two variants of a small XP-bar GOAL MARKER in the same bronze: a slim upright bronze end-stop (about twice as tall as it is wide) holding a small round dark green glass gem that is UNLIT (dim, dark, no glow), in the style of the bronze bar caps in the second image."""),
"tab": ("1024 x 1536 portrait canvas. Paint TWO variants of the same piece side by side, each centred in its half, each a tall narrow piece about five times as tall as it is wide.",
 """The piece: the QUEST CHAIN SIDE TAB from the crop: the narrow upright bronze-framed strap with a dark leather centre that sticks out from the right side of the small Quest Chain panel, rounded at its top, square at its bottom.
- NO TEXT and no arrow: the dark centre is plain (the game writes "Quest Chain 3/3" and draws the arrow).
- Leave out the red wax seal hanging below it: the game has its own."""),
"xp": ("1536 x 1024 landscape canvas. Paint TWO variants of the same piece as two horizontal strips, one in the upper half and one in the lower half, each spanning the full width, with a transparent gap between them.",
 """The piece: the bronze FRAME of the XP BAR, its LEFT END. Take the style from the second image (the classic bronze bar), matched to the concept's bronze: a carved bronze cap with curled spurs at the left, then a thin bronze tube moulding (a bevelled rim above and below) running straight to the right edge of the strip, cut straight.
- The channel inside the tube, where the bar's colour fill goes, is EMPTY and fully transparent. No purple, no blue, no fill, no dashes, no labels, no text.
- The tube is thin: its channel is about 6 times as long as... no: the channel's height is about one fifteenth of the strip's width; the cap is about twice the tube's height.
- No diamond ornament on top, no label panel: only the tube and its cap."""),
"extras": ("1536 x 1024 landscape canvas, the four items spread out in a row, each with transparent space around it.",
 """The pieces, as shown in the crop sheet (the second image), as four separate isolated props:
1. the hanging brass LANTERN with its warm lit glass and the short chain/hook above it;
2. the two lit CANDLES (one tall, one short) on their small bronze holder;
3. the blue-and-white feather QUILL standing in its small blue-and-gold box;
4. a small heap of GOLD COINS (two short stacks and a few loose coins).
A faint warm glow in the lantern glass and the candle flames is fine, but no glow haze around the objects and no shadow on the ground."""),
}
REFS = {"corner_tl":"corner_tl","corner_tr":"corner_tr","corner_bl":"corner_bl","corner_br":"corner_br","rail_top":"rail_top","rail_bottom":"rail_bottom","rail_side":"rail_side","plaque":"plaque","crest_tick":"crest","tab":"tab","xp":"xp_style","extras":"extras"}
for k,(canvas,piece) in P.items():
    piece = piece.replace("The tube is thin: its channel is about 6 times as long as... no: the channel's height", "The tube is thin: the channel's height")
    txt = HEAD.format(out=k) + piece + "\n\n" + STYLE + "Canvas: " + canvas + " The two variants differ a little in their carving details; both follow the concept closely.\n" if "TWO" in canvas else HEAD.format(out=k) + piece + "\n\n" + STYLE + "Canvas: " + canvas + "\n"
    (ART / "prompts").mkdir(exist_ok=True)
    open(ART / "prompts" / ("%s.txt"%k),"w",newline="\n").write(txt)
open(ART / "prompts" / "jobs.txt","w").write("\n".join("%s %s"%(k,REFS[k]) for k in P))
