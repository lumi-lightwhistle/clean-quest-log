# Decisions: what a quest gives, and whose word on it counts

How it looks: `page-rewards.md` (the quest's own page), `chain-overview.md` (the chain's rewards).

## Our own list of the quests with a choice (28 Dec 2026)
The game leaves out the "choose one" rewards of a quest it has on disk from an earlier session, and Questie lacks many of the new ones. So
someone who has played before they install the add-on would miss choices. The user: "What's wrong with doing the backup? If that's only just
for the current state, and then I'm sure we wouldn't have to do it then going forward". Then: "build the backup ... explore all the avenues ...
ensure that what you're doing here is correct ... that this backup will solve the gap for any user coming in today, and at least get them to
a high degree of correctness".
1. **The list** (`Data/QuestChoices.lua`): 800 quests with a choice of items and what each gives, as the game's own server says. Not only those
   Questie lacks: what Questie has of the others can change, and it can't tell a choice from what everyone gets.
   How complete: the server was asked about every number any source knows and 10,379 more round them. It answered for 5,767 quests. 743 of 743
   quests ForeverLevelingBiS also has with a choice are the same, no amount differs. Not in it: what the server wouldn't answer about (31 of
   ForeverLevelingBiS's), and 96404 and 96414, whose choices aren't in the quest's record (the game brings them itself when asked).
   In the game, 28 Dec 2026: 800 of 800 right just after a `/reload` and again a minute later, for 574 of them with item names still missing; no Lua error.
2. **Whose word counts** (`Data/QuestGives.lua`): what the game lists is so; **what it doesn't list proves nothing**. It can leave out all choices or
   some, on disk or fresh from the server (96982: 2 of 3). So its word is never taken for whole; it is filled up from what it said before on this
   computer (dropped at the game's next version), else from our list. An older word gives way where today's contradicts it: a choice now
   given to all, or one our list hasn't. So a choice a patch only takes away stays till the list is brought up to date.
3. **When its data are in** (`Data/QuestData.lua`, the only place that listens for them): not at the game's event but when all the items
   have names, two frames long; no page is final before that, and what comes later is looked at again.
   Accepting a quest waits for names likewise. An item without a name says "1 of it" whatever the number: that amount is never kept, an older word's shows.
4. **Questie's items** (`Q.GivesOf`, one rule for the quest's page and the chain's panel) come on top of all but our list. The game always lists what
   everyone gets, so two or more items only Questie has are choices: true of 599 of the 614 such quests. For the other 15 the server's record has no choice;
   Questie may know better (rewards not given out yet, or got another way: the user, 28 Dec 2026, "Questie will have information which will
   be updated before"), so its items stay, and the panel says "One or more of 3", not "Choose 1 of 3", also once the quest's page has been open. One alone is a guess at most; beside choices the
   game lists, it is a choice.
5. **So it is said exactly**: "Choose 1 of 3" where it was "One or more of 3", in Questie's order; "All 2" for two that everyone gets; how many
   of each (200 arrows, not 1).
6. **Its tooltip** is the item's own, by its ID (30 Dec 2026; the user missed the vendor and auction prices on rewards): on the quest log's,
   Auctionator prices the reward of the game's selected quest, not this one's (`docs/agents/quirks/quests.md`). Only when the item's own is empty is
   the quest log's asked for, while the item is still at the place in the game's list it was read from: the list grows as you accept a quest, in a
   fight too, where the page can't be read again. A stack is priced as one.
   In game 30 Dec: The Last Barov's trinket shows the game's Sell Price and Auctionator's Vendor. Not seen: a choice, the chain's panel.
7. **From here on**: with the add-on on, the choices of any quest are kept the first time its data come, whoever asked for them, and those in
   your log each time you accept a quest. So a quest newer than the list is missing only for someone who had it on disk before they installed the
   add-on. The list is brought up to date with a release after a patch with new quests (`docs/RELEASING.md`, "What quests give").
8. **Not used**: ForeverLevelingBiS's list ("may not be copied, modified, redistributed"): only compared with.
