# wow-forever-addons

Addons for WoW: Forever (launched; the notes below were measured on the beta).
Client on this Mac: `/Applications/World of Warcraft/_forever_`, build 1.60.1.71139
as of 2026-11-28 (AddOns under `Interface/AddOns`, saves under
`WTF/Account/<account>/`, characters under realm folder `91`). The beta client
`_classic_beta_` is an empty husk now; `WOW_FLAVOR` selects it if ever needed.
Launch through Battle.net. The scripts find the account folder on their own when
there is exactly one; set `WOW_ACCOUNT` otherwise.

The launch build was measured on 2026-11-28 (next section but one). Where it
disagrees with a beta note further down, the launch measurement wins.

## Client facts (from the three reference repos, see README; verify with ForeverProbe)

- Interface `16001`, build line 1.60.x. The engine is Retail 12.x (Midnight). Write
  against Mainline APIs: `C_Spell`, `C_Item`, `C_Container`, `C_UnitAuras`. The old
  globals (`GetItemInfo`, `GetSpellInfo`, `UnitAura`, `UnitBuff`, `GetItemCount`,
  `GetContainerItemInfo`) are gone. Lua is 5.1.
- Secret values: in combat, unit health, threat and auras are unreadable; damage
  amounts (`UNIT_COMBAT`), range checks and `PLAYER_SWING` stay plain. Never
  boolean-test, compare, or `tostring` a value that might be secret. Check
  `issecretvalue(v)` first, or ask `C_Secrets.Should*BeSecret` before reading.
- `RegisterEvent` on an unknown event throws and aborts the whole file. Use
  `ForeverProbe.safeRegister` or `pcall`.
- `ReloadUI()` is protected. The client stops reporting Lua errors after 100 in a
  session. Do not key "modern engine" off `WOW_PROJECT_ID` (two repos disagree).
- SavedVariables: the kit measured on 2026-09-24 that they were never read back;
  tobarisu reports on 2026-10-06 that they persist. ForeverProbe's login verdict is
  the authority for the current build.

## Measured on the launch build (ForeverProbe `/fp level`, 2026-11-28, build 71139)

One session on a level 20 Human Priest in Redridge, checked against the armory
page for the same character. `scripts/read-probe.py --level` prints the survey.

- **The beta facts hold.** SavedVariables load on a cold start (account and
  per-character). Player health and power are secret out of combat, max values
  plain. Auras read out of combat and throw in combat ("cannot be accessed when
  secret while tainted"); `C_Secrets.ShouldAurasBeSecret()` is still the gate.
  The same 14 globals are missing, the same 2 events unknown, `WOW_PROJECT_ID` 18.
  Zero Lua errors with ForeverProbe and BuffReminder loaded.
- **Zone level ranges come from the group finder, not the map.**
  `C_Map.GetMapLevels` answers 0 for all 56 maps. `C_LFGList.GetAvailableActivities()`
  plus `C_LFGList.GetActivityInfoTable(id)` lists every zone as an activity with
  `categoryID` 116 and `minLevelSuggestion`/`maxLevelSuggestion` (Redridge 13 to
  30, Duskwood 18 to 34, Riverglades 33 to 54, Mount Hyjal 55 to 60). Its `mapID`
  field is the continent (0 Eastern Kingdoms, 1 Kalimdor), not a uiMapID.
- **Dungeons are the same call with `categoryID` 2**, new ones included
  (Deadmines 17 to 26, Hall of Thanes 13 to 20, Ruins of Lordaeron 15 to 22,
  Shadowfang Keep 20 to 30, Excavation Site: Wetlands 26 to 33). Battlegrounds
  are category 118. `GetLFGDungeonInfo(id)` also answers (ids 1 to 131 odd, new
  dungeons 3267 to 3275) but gives one level, not a range. `minLevel` is 0 everywhere.
- **Talents are on the Retail traits path.** `C_SpecializationInfo.GetTalentInfo`
  returned nothing in three query shapes. `C_ClassTalents.GetActiveConfigID()`
  gives a config; `C_Traits.GetConfigInfo` one tree (1114 for Priest) with 53
  nodes; `C_Traits.GetNodeInfo` gives `currentRank`, `maxRanks`, `posX`, `posY`;
  entry, then definition, then `spellID`, then `C_Spell.GetSpellName` gives the
  name. Ranks matched the armory exactly (11 points). The three tabs share the
  tree and separate by `posX` (Discipline near 1620, Shadow near 9080 to 10280).
  `GetNumUnspentTalents()` answers, but wrongly: it gave 0 on a level 21
  character with an unspent point (2026-11-28). Count points as level minus 9
  minus ranks bought. `canPurchaseRank` reflects the tier gate, not whether a
  point is in hand.
- **Professions**: `GetProfessions()` returns indices with nil gaps (slots 1, 2
  and 5 here), so count returns with `select("#")`. `GetProfessionInfo(index)`
  gives name, skill (3rd), max (4th), skill line (7th). `C_SkillInfo` lists the
  same skills twice under two ids (Mining 186 and 2946), plus weapon skills.
- **Gear**: `GetInventoryItemLink` and `C_Item.GetItemInfo(link)` give item
  level (4th), required level (5th, 0 on many quest rewards), subtype, equip
  slot; `GetInventoryItemQuality` is plain. Item level is the measure to rank by.
- **Quests**: `C_QuestLog.GetInfo(i)` gives title, id, level and headers by
  zone; `C_QuestLog.IsQuestTrivial`, `C_QuestLog.IsComplete` and
  `C_PlayerInfo.GetContentDifficultyQuestForPlayer` (0 trivial to 4 very hard)
  are plain. `C_QuestLine.GetAvailableQuestLines` answered an empty list.
  `C_QuestLog.GetQuestsOnMap(map)` gives quest ids with map coordinates.
- **Position is plain**: `C_Map.GetPlayerMapPosition(map, "player"):GetXY()`.
  `C_Map.GetBestMapForUnit` gives the zone map (1433 Redridge) while
  `GetZoneText()` said "Lakeshire Inn" indoors; use the map name for the zone.
- `UnitName("player")` is the first name only, not the full two-part name; the realm name is
  empty; `C_GameRules.GetCurrentGameModeRecordID()` is 15 on Normal.
  `C_Minimap.GetTrackingInfo(i)` lists Find Herbs and Find Minerals with spell ids.
- Not checked this session: the BuffReminder Priest icons, and a wand's
  `PLAYER_SWING` type.

## Measured on this Mac (ForeverProbe, sessions 1 to 3, 2026-10-10, build 70338)

- **Dead zone, measured.** Walking a live boar from melee to range and back: Auto
  Shot (75) answers false inside the dead zone and beyond 35 yd, true between. The
  35 yd item (Zorbin's Ultra-Shrinker, 18904) answers true in both the dead zone and
  the ranged band, false beyond, so "Auto Shot false and 35 yd true" is the dead
  zone, "Auto Shot false and 35 yd false" is out of range. Interact 3 (9.9 yd)
  disagreed with Auto Shot for one sample near 10 yd, so it is only a fallback.
  Wing Clip (2974, 5 yd) answers true in melee and flickers as the mob moves.
  Item range checks answer within the first sample after RequestLoadItemDataByID.
- **The popup was the combat log, confirmed directly.** `/fp events full` in
  session 4 logged ADDON_ACTION_FORBIDDEN once "during RegisterEvent
  COMBAT_LOG_EVENT_UNFILTERED" and once "during UnregisterEvent
  COMBAT_LOG_EVENT_UNFILTERED", nothing else. Never register that event.
- **Pet happiness is readable (session 6, 2026-10-10).** `C_PetInfo.GetPetHappiness()`
  returned plain values (3, 125, 20: happy, 125% damage, loyalty rate), `GetPetLoyalty`
  "Best Friend", `GetPetTrainingPoints` 75/5, `GetPetFoodTypes` the six omnivore
  types for a boar, `CanPetEatItem` true for 6 of 37 bag items with their links,
  and the "Feed Pet Effect" aura on the pet readable by name while it ate. The
  happiness power type (`UnitPower("pet", 4)`) is secret, max 1000; use the
  C_PetInfo call. `UNIT_HAPPINESS` fires about twice a second in combat for
  "pet", "player" and "targettarget", so throttle it. `PetFrameHappiness` exists
  but is not the Classic texture (no GetTexCoord).
- **The stuck loading screen (21:48) was not the addons.** The same launch finished
  loading two minutes later with all four addons on and zero errors. Slow world
  server. The stack sample at the time showed a render loop, not a Lua loop.
- **BuffReminder verified in game (2026-10-10, build 70338).** Dropping the Aspect
  made the icon appear; recasting it made it go away. The Hunter's Mark check
  (target debuff read by name, out of combat) also worked in game via `/br check`.
  The other classes' checks are still offline-only.
- **HunterHUD validated in game (sessions 4 and 5).** With `/hh debug on`, every
  light change (RANGED, DEAD, OUT, NONE on the kill) matched HunterProbe's
  sampler within 0.1 s across three fights, zero Lua errors. Addon icons use
  `## IconTexture` in the TOC, which this engine honours.
- `PLAYER_SWING` carries swingType 2 for Auto Shot (2.091 s on the test hunter) and 0 for
  main-hand swings (2.4 s). `PLAYER_SWING_RANGE_UPDATE` fires once per type at login
  with checksRange false and never again; swing range is closed to addons.
- `GetInventoryItemCount("player", 0)` equals the projectile total in bags (no
  quiver equipped); it drops by the number of shots between BAG_UPDATE_DELAYED events.

- **SavedVariables load on a cold start.** Session 2 came up with session 1's
  counter and logout time, account-wide and per-character. The kit's September bug
  is fixed on this build; design persistence normally.
- **Creature health, max health and power are secret always**, in and out of combat
  (a dead boar's values stayed secret after the fight). Player and pet health and
  power are secret too, even out of combat; only max health and max power are plain.
- **Auras**: readable out of combat; in combat `C_UnitAuras.GetAuraDataByIndex`
  throws "Auras cannot be accessed when secret while tainted by 'ForeverProbe'".
  `C_Secrets.ShouldAurasBeSecret()` flips with combat and is the gate to use.
- **Range checks stay plain in combat.** `C_Spell.IsSpellInRange` for Auto Shot (75)
  answered true/false on a live hostile in combat; the interact distances and the
  LibRangeCheck items answered too. Raptor Strike (0-0 range) answers true at 20+
  yards; Wing Clip answered false there, so it is the melee-range candidate.
  All range calls answer nil on a dead or friendly target.
- `C_Item.IsItemInRange` answers nil until the item is cached; the first query
  triggers the load. HunterProbe now calls `C_Item.RequestLoadItemDataByID` at login.
- `PLAYER_SWING` fires for Auto Shot with swingType 2 and the ranged speed (2.091 s
  on the test hunter). `C_SwingTimer.IsTargetWithinSwingRange` returns nil for addons.
- Ammo: `GetInventoryItemCount("player", 0)` is the ammo stack and decrements one per
  shot; `BAG_UPDATE_DELAYED` fires for each.

- `WOW_PROJECT_ID` is 18: neither MAINLINE (1) nor CLASSIC (2). A new project id.
- `UnitHealth("player")` and `UnitPower("player")` were secret while out of combat at
  login; `UnitHealthMax("player")` was plain. Health is not "secret only in combat"
  on this build. The pet's health was secret too.
- All 14 removed globals the kit listed are missing here as well; 104 planned calls
  present; `UNIT_HEALTH_FREQUENT` and `LEARNED_SPELL_IN_TAB` do not exist.
- Two `ADDON_ACTION_FORBIDDEN` events fired during the automatic event test (the
  "blocked from an action only available to the Blizzard UI" popup). Suspected:
  registering `COMBAT_LOG_EVENT_UNFILTERED`. Now behind `/fp events full`, and the
  warning names the step in flight.
- `C_SwingTimer.EnableRangeCheck` takes `(swingType, enable)`.
- Character saves live under `WTF/Account/<acct>/70/<Name>-<Realm>/`, not under the
  realm's display name. `scripts/seed-probe.sh` enumerates every realm folder.
- Session 1 verdict was NOT LOADED only because no file existed yet; the seed was
  written after that logout. Session 2 settled it (see above).

## LevelAdvisor (started 2026-11-28)

`/la` gives leveling advice for the logged-in character. `Snapshot.lua` is the
only file that reads the client; `Advice/*.lua` are pure functions tested in
`tests/test_advisor.lua` against the real survey of the level 20 Priest;
`Builds/<CLASS>.lua` holds one talent route per class. Plan and phases:
`~/.claude/plans/zazzy-doodling-hopcroft-of-af622ad9-88f4-4df6-a27c-76a3890cff72.md`.

- Confirmed in game 2026-11-28 (build 71139, session 4, zero Lua errors): all
  five sections draw, the mouse wheel scrolls the window, the talent
  description comes from `C_Spell.GetSpellDescription`, and the advice logged
  through ForeverProbe matches the offline tests. At level 21 the talent tab
  said "Spend now: Shadow Focus (to 3/5)" and, once spent, "No points to
  spend" (after the unspent-count fix). Not yet seen: the level-up chat line
  (next chance is 22), and any class other than Priest above level 9.
- `C_EncounterJournal.GetDungeonEntrancesForMap` answers an empty list for all
  56 maps, so dungeon locations stay in `Data/Dungeons.lua` (Classic Era
  geography, Theoretical).
- The Priest build was chosen by analysis (reasons in the file header). The
  other eight are the Finsemble model's routes as published. Checked against
  the client's real tree (names, rank caps, tier gates) so far: Priest and
  Rogue. To check another class: log in on a character of it (any level),
  `/fp level`, log out, then `python3 -I scripts/export-tree.py` and
  `tests/run.sh`; the test walks every build that has a fixture in
  `tests/fixtures/`. Surveys are kept per character since 2026-11-28 (before
  that each one replaced the last, which lost the Paladin and Hunter trees).
- Phase 4 (gathering) confirmed in game 2026-11-28 (session 6, zero errors):
  `Gather.lua` recorded Earthroot, Mageroyal and Copper Vein in Redridge with
  skill, position and skill-ups into `LevelAdvisorDB.gather`.
  `UNIT_SPELLCAST_SENT` carries the node name as its second argument; the
  gathering spells are named "Mining" and "Herb Gathering"; a vein takes
  several strikes, each a separate cast at the same position. Earthroot
  (listed 15) still gave a point at 50 and Copper Vein at 43 to 45, consistent
  with the Classic colour bands. `Data/Nodes.lua` is otherwise still Classic
  Era values. Unproven: the "Requires Mining N" error text.
- The window has tabs (seen working in game 2026-11-28); `/la <section>` opens
  it on that tab, `/la <section> chat` prints instead, `/la reset` returns it to
  the upper left. It opens there by default so it never covers the player and
  target frames.
- On level up the talent point is announced in chat and across the middle of
  the screen (raid warning banner, error line as fallback); `/la flash` previews
  it. Offline-tested only: which style this client shows is unknown.

Open items, in the order they will come up:

1. Level 22 on the Priest: does the level-up line and the screen flash appear
   ("Talent point: Shadow Reach (to 1/2)")?
2. Paladin and Hunter builds are unchecked against their real trees. Their
   surveys were lost before surveys were kept per character; `/fp level` on
   each, then `scripts/export-tree.py` and `tests/run.sh`.
3. `Data/Nodes.lua` is confirmed for three nodes only (Earthroot, Mageroyal,
   Copper Vein). The "Requires <profession> N" refusal text is still unseen.
4. ForeverProbe logs the active Edit Mode layout at each login (added after the
   layout flipped from Modern to Classic around three alt logins on
   2026-11-28, cause unknown, no addon involved). Whether `C_EditMode.GetLayouts`
   answers is unseen. Charles uses the Modern layout.
5. Auction house prices for herbs and ore (rank gathering by gold) is a future
   phase. Charles deferred it; do not start it or bring it up until he does. It
   needs a probe session at an auctioneer first.

Working rules learned on 2026-11-28:

- When asked to compare or analyse options, make the call and implement it;
  do not hand back a menu. The Priest build was decided that way.
- Advice must never read as a reprimand. A client number that disagrees with
  what the player can see (the unspent talent count did) is the addon's bug.
- Guide sites that refuse plain fetches (Mobalytics, the armory) load in the
  Playwright browser; one page view each.
- The repo is public. Keep account, character and realm identifiers out of
  every file and commit message, and do not name other addon authors or their
  private work.

## Conventions and client facts adopted 2026-10-24

Client facts reported by another Forever addon author, measured on the beta,
that we have not re-measured:

- The loot-money chat message (`CHAT_MSG_MONEY`) arrives about 1 s after
  `PLAYER_MONEY` on Forever (captured 2026-10-20); Retail is under 0.5 s. Anything
  that pairs those two events needs a 2 s hold on Forever.
- `ACCOUNT_BANK_*` events are invalid on the beta and none fire at the banker:
  no Warband bank. No crafting orders either, so `C_CraftingOrders` paths are dead
  code here.
- `Enum.PlayerInteractionType.MailInfo` is 17 (reported as confirmed in game 2026-10-19).
- Forever reported `WOW_PROJECT_ID` 1 on an earlier build and 18 now; detect
  the flavour by which TOC loaded, never by project ID. Same conclusion as ours.
- Money, mailbox and auction values were read by a gold-tracking addon on the
  beta, which is evidence they are not secret; we have not probed it ourselves.

Conventions adopted. Apply them in every addon here:

- **Write the verification state next to the code.** A comment that asserts
  client behaviour says either `Theoretical` (assumed from docs or Blizzard
  source, not yet seen) or `confirmed in game <date>` (seen, with the date and
  build). Update it when the probe or a session settles it. Our "Measured on
  this Mac" section stays the index; the comment at the call site is the detail.
- **Compat shims at the top of the file, never at call sites**:
  `local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo`. Do not
  define removed globals back into `_G` (that is what the kit's ForeverCompat
  does, and it taints).
- **Look services up lazily and defensively.** A local getter at use time that
  returns nil, and a caller that reports "unresolved" with a reason string,
  never an error. Never force another addon to load as a side effect of a query.
- **Only scalars into SavedVariables.** Copy rows field by field keeping strings,
  numbers and booleans; never store a frame, a function or a secret value.
- **Separate observation from adjustment.** Scanners write baselines; actions in
  between write deltas with an ID and a reason; readers combine the two. A late
  or wrong scan then cannot corrupt what the addon did in between.
- **Capture at event time, dispatch side effects separately.** One listener per
  event does only the reads that must happen then; everything else goes through
  a dispatcher that can be tested without the event.
- **Attribute unordered events by claims, never by guesses.** Hold a change
  briefly, let exact-amount claims win, then direction-only claims with a TTL,
  then window rules, and log the rest as Unknown with context so each gap can
  become a rule. (The shape fits any "what caused this" problem.)
- **Long work in chunks with a yield**, with a timeout and a cooldown, and a
  `pcall` wrapper that returns `ok, {returns}` so a failed call is never indexed.
- **Diagnostics as a module**: a command registry with metadata (`playerFacing`,
  `destructive`, `temporary`) driving the slash commands and generated help; an
  in-memory session log; a copyable dump window (multi-line edit box, select all
  on show, Escape closes via `UISpecialFrames`). ForeverProbe writes to disk
  instead; adding the dump window to it is the gap.
- **Policies by naming convention** when behaviour varies by a type: a module
  named for the type supplies the variant, the evaluator stays single.
- `hooksecurefunc` only, never replace a Blizzard function. Build a window's
  numbers in full before drawing. Short chat prefix, product name out of chat.
- If an addon here ever gets a Retail twin: one source tree, two TOCs, and a
  one-line flavour file loaded only by the Forever TOC.

## Workflow

- `tests/run.sh` before every deploy: luac, luacheck against the real client
  globals (`.luacheckrc` is generated from the API dump), the stub-driven tests in
  `tests/test_probe.lua`, and the Python reader on the generated file.
- `scripts/deploy.sh` symlinks `addons/*` into the client. Lua edits need `/reload`
  in game; new files or TOC edits need a client restart.
- I cannot run the game. Charles plays, logs out (or `/reload`), and I read
  `scripts/read-probe.py` output. Every measurement must land in `ForeverProbeDB`
  through `ForeverProbe.info/debug/...` so it is readable from disk.
- Porting report: `/fp port` in game, `scripts/read-probe.py --port` from disk.
  Errors are attributed and classified at capture time (missing-api,
  unknown-event, secret-value, nil-index, other). `/fp trace on` is the nil-global
  tracer: a metamethod on `_G`, which taints Blizzard code paths until `/reload`,
  so it is opt in, never restored across sessions, and never for a fight. The
  report is validated offline only; Charles does not want third-party addons
  loaded into his client to exercise it, so an in-game run waits for a real
  porting need.
- Addon style follows tobarisu: small, slash commands, no Ace3, no options panel,
  one `SavedVariables` table per addon, tabs for indentation.
- New addon: folder `addons/Name/` with `Name.toc` (`## Interface: 16001`), add it
  to the stub test if it has logic worth checking, run `tests/run.sh`, deploy.

## Prose

No em dashes anywhere, including comments, READMEs and commit messages.
