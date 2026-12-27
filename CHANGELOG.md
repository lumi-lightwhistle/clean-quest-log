# Changelog

A version written here by hand is the next release, in these words. The others come from the pull requests' titles
(`docs/RELEASING.md`) and are on the [Releases page](https://github.com/lumi-lightwhistle/clean-quest-log/releases).

## 1.2.0

**The quest chain tells you more**, with Questie installed:

- **What a quest opens:** when a chain splits into several quests, they are listed at the end ("Opens 3 quests"). Click one to read it
- **Choices:** quests where you can do only one are marked "Choose 1 of 2", and the chain's rewards count one of them
- **What the next quests need**, such as a level, a profession or a reputation: in red what you're missing, in green what you already have
- **More complete chains:** steps that were missing are there now, and quests you could never do are gone
- **Rewards:** the gold of each step adds up to the chain's total, and the last reward shows every item you can choose from

## 1.1.0

**The whole quest log works with a controller**, when you play with the game's controller interface:

- **Read, focus, share or abandon** a quest, see its places on the map and walk its whole chain, all from the D-pad. The buttons are shown under the log
- **Search, sorting and settings** work with it too
- **In a fight** the game's own quest log opens instead, as add-ons can't use the controller then
- **This is new:** nobody has tried it with a real controller yet, or in a fight. If a button does something odd, please
  [tell us on GitHub](https://github.com/lumi-lightwhistle/clean-quest-log/issues). Settings > Window > "Use the game's quest log" gives you the game's own log back

For the mouse too:

- **"Track all" and "Untrack all"** in a zone's menu

## 1.0.1

- **Booty Bay and other towns** show their zone's map on their heading again, whichever Questie you have

If you play without Questie:

- **The map's quest icons** come back if you had picked "Questie only"
- **The map turns to a quest's zone** when you open the quest, and "Show on map" works
- **No more** "Auto-open chains" box that does nothing, or "+0 XP" on finished quests

## 1.0.0

The first release: your quests, the map and the whole quest chain in one window, in place of the game's quest log.

- **The whole quest chain** beside each quest: the steps you did, yours and the ones to come, with what each one pays. Click a step to read it and see it on the map. Needs Questie
- **Right-click to go back**, from a step to your own, then to your list
- **Your zone at the top** of the list, which follows you as you travel. Sort the other groups in your own order, or show only finished quests
- **The map beside your quests**: open a quest and the icons of the others fade; point at a goal and its places light up
- **XP waiting in finished quests** on the XP bar, with what each quest pays and the level you will reach
- **Your party** on each quest, and on each step of its chain
- **Ten themes**, and settings for colours, sizes, zone pictures and map icons, which show on the log as you change them
- **Works with** Questie (recommended) and Clean Quest Tracker: click a quest there and it opens here

Press L to open it, or type `/cql`.
