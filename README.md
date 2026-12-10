# Instance Boss Checklist

An original client-only checklist for ChromieCraft 3.3.5a (interface 30300). It opens when you enter a dungeon or raid. Use `/bosslist` to hide or reopen it, or drag its title to move it. A tick is an observed kill, and the count covers the boss list for the current difficulty.

The panel fits its longest visible text and reserves space for the tick column and buttons. Click **−** beside the close button to collapse it to the instance title and live count, then **+** to expand it.

**New Run** clears this checklist after confirmation. Use it after an actual in-game reset or when you join a fresh copy of the same dungeon. It leaves the game instance and lockout alone. Walking out and back or reloading keeps the most recently tracked instance per character. Entering a different instance starts its checklist fresh. Kills before the addon was active remain unverified.

The English encounter catalogue has 74 maps and 612 difficulty-specific rows. It was generated from A2's build 12340 Map and DungeonEncounter records and its world encounter credit entries. Some wings share a map and therefore a combined list. NPC deaths are matched by GUID only inside the current dungeon or raid. The Sneed row uses the Shredder's death for the encounter, and the Utgarde Keep pair needs both deaths. With the installed Wrath DBM enabled, the checklist also listens for its successful encounter callback. Some scripted outcomes require a matching DBM module and may remain unmarked. A blank row means this client hasn't confirmed the kill.

The addon has no server component and doesn't require AtlasPlus, DBM, or a Hub connection to run. Client locale matching in this test build is English.
