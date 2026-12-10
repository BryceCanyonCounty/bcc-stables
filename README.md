# bcc-stables

## Automatic Feather database setup

`server/database.lua` is the single schema and item-definition source. Startup
waits for Core, MySQL and Inventory, creates all 15 Stables tables and installs
20 item definitions through Inventory `EnsureItemDefinitions`. No SQL import is
required. This alpha targets clean installs; legacy VORP/schema-11 conversion is
not supported. Repeated startup preserves records and existing item definitions.
Feature configuration and provider permissions are still required.

Calls keep simulator, process and recovery evidence on one call row; the active
slot table enforces unique horse/character reservations. Care operations retain
their item receipt and applied condition revision, with a unique generated
pending-horse key. Unused purchase outbox/history and runtime-event tables are
removed. Financial purchase/sale/trade receipts remain separate for recovery.

Inventory must include its generic item-definition API and the
`Config.TrustedItemDefinitionCallers['bcc-stables']` exact-name allowlist. A failed
installation leaves gameplay disabled. `BccStablesStatus` reports schemaVersion 1
and database totals (`tables=15`, `itemDefinitions=20`) after a successful install.


Saved bonding XP is implemented behind `Config.bonding.enabled` (enabled by default),
with automatic database setup. Riding/leading and successful Inventory care
award saved XP; native bonding restores on recall and follows the horse through
trades. Baseline riding/leading/care, cooldown, cancellation and restart restoration
have passed live testing. Migrated-simulator XP and higher bonding unlocks remain pending.

Permanent stat rewards are implemented behind `Config.bonding.statRewardsEnabled`
(enabled by default). The database installer includes progression storage.
Every 1,000 XP awards one rank in health/stamina/handling/acceleration/speed order,
skipping capped stats. Each stat earns at most +2, never above native rank 9.
Starting stats, XP interval and bonus cap are pinned per horse on initialization;
later catalog/config edits do not rewrite existing trained horses. Rank updates
retain actual depleted cores. Permanent Progression in Stats & Details shows
saved effective ranks and the next milestone. The first earned rank, displayed
bonus, restart persistence and cleanup have passed live testing. Native core
preservation at the instant of a rank change and migrated-simulator stat application
remain pending live checks. Trough/hay-prop care and specialist training remain deferred.

XP and training-level messages now use optional `feather-notify` presentation as
well as F8, honoring the existing message toggles. Natural-water drinking,
resting, sleeping and wallowing are implemented behind `Config.worldCare.enabled`
(enabled by default); database setup is automatic.
Target an idle, dismounted, unled horse to use its Drink/Rest/Sleep/Wallow prompts.
Whistling ends care before the normal approach/follow request; attempting to mount
waits for a confirmed stand-up exit, then mounts. No separate Stand/Wake key is used.
Default unlocks require 50/350/1150/2450 saved XP respectively. Drinking restores
20 health/stamina after 15 seconds and can award 5 XP with the care cooldown;
rest restores 5/5 per five seconds, sleep 10/10, and wallowing is animation-only.
Rest/sleep grant no XP. Actual animations and eligibility are observed by the
current network simulator; rewards are server-timed and condition/XP commit
together. Migration cancels the action safely. Live acceptance is pending.

Player horse trades are implemented behind `Config.sales.tradingEnabled` (enabled by default), with automatic database setup and scoped provider configuration.
Stats & Details -> Trade Horse supports free/paid offers and one optional checkbox
for all equipped tack plus bag contents. Contents are collapsed in the shared
Trades tab. Original identities/provenance are retained; paid package and free horse-only
handover have passed live testing.

Stable horse buy-back is implemented behind `Config.sales.enabled` (enabled by default).
Database setup is automatic. The existing catalog
resale multiplier is preserved; tack and saddlebag contents stay with the seller.
Stable buy-back and its dedicated review page have passed live testing.

> Feather refactor in progress. The active manifest currently enables calling the
> existing selected horse, riding, native leading, whistle approach/follow and storing it,
> plus Menu v2 roster, catalog browsing, selection, preview, details and renaming.
> Public paid checkout is implemented behind `Config.commerce.purchasesEnabled`
> (enabled by default). One paid purchase/call/store path is live-confirmed; broader
> fault/concurrency acceptance remains pending. It uses the
> automatic Feather database installer; legacy VORP SQL is not used.
> Feeding is implemented behind `Config.feeding.enabled` (enabled by default), using
> food item use in Inventory and its durable consumption receipts. Per-food core
> benefits are configured in `Config.feeding.foods`; there is no custom Feed prompt.
> Feeding, cancellation and saved-core store/recall have passed live testing.
> Inventory brushing with receipt-backed durability is implemented behind
> `Config.brushing.enabled` (enabled by default); cancellation, mounted use and final-use
> wear reporting have passed live testing.
> The Horse Tack tab browses saddles, saddlecloths, stirrups and saddle horns on the
> selected horse preview. Character-owned purchases, moving/equipping pieces and
> saved equipment restoration are implemented behind `Config.tack.enabled`
> (enabled by default); purchase, equip, moving between horses and recall passed live
> testing for all four categories. Saddle assemblies now keep fitted horns/stirrups
> together through movement and unequip; the assembly checks passed live testing.
> Individual parts can be removed separately. Private stable tack storage is
> implemented and reported working in live testing: existing pieces migrate with their IDs,
> condition and assemblies intact, and new purchases go directly to the collection.
> Food and brushes remain carried items. Tack collection access works without
> owning a horse; Horse Tack uses a labelled local display horse for previews and
> keeps equip actions restricted to owned horses. No starter horse is granted.
> This no-horse preview/access update is test-ready; live acceptance is pending.
> Stable tack buy-back is implemented behind `Config.tack.resaleEnabled` (enabled by default); single-piece and saddle assembly sales passed controlled live testing.
> Offers default to 50% of the original paid price,
> reduced by condition, paid in each piece's original currency. Unequipped saddle
> assemblies sell together; saddlecloths stay separate. Free/paid nearby-player tack trades are now implemented behind
> `Config.tack.tradingEnabled` (enabled by default); the paid saddle assembly path is
> live-confirmed. Player offers allow three minutes to coordinate. Both
> players review exact pieces and price through Tack Trades at the same stable.
> Deploy the matching Inventory surrender receipt,
> Economy CheckIssue API/reason and Admin service-policy grant before enabling it.
> Retain Inventory's trusted unique-grant entry for `bcc-stables`. Paid purchases
> also require `Config.commerce.purchasesEnabled`. Assemblies require Inventory
> scoped collection APIs and the `TrustedCharacterCollections` policy; deploy
> the matching Inventory provider update.
> Missing item definitions are installed automatically through Inventory.
> See [integration status and testing](docs/FEATHER_INTEGRATION.md).

Abilities, trading and training are being consolidated into this resource.
Do not start their separate legacy resources alongside this runtime. The remaining
sections describe preserved legacy gameplay, not features already enabled by the
current Feather manifest.

## Description

Embark on an adventure through the untamed wilderness of the Old West with bcc-stables! Here, your trusty steed awaits, ready to be personalized with unique mane styles, tail variations, coat colors, and stylish accessories. Groom, feed, and clean your horse to keep them at peak performance.

## Features

- **Horse Management**: Buy and sell horses through the stables using cash and/or gold.
- **Ownership Limits**: Maximum owned horses can be set separately for players and trainers in the config.
- **Inventory Management**: Individual inventory size for each horse model.
- **Customization**: Choose horse gender at purchase and use oil lanterns from inventory to equip a lantern to your horse.
- **Owned Tack**: Purchased tack belongs to the character, can be moved between owned horses, and retains its own durability value.
- **Shop Hours**: Set individually for each stable or disable to keep the stable open.
- **Blips**: Colored and changeable per stable location, reflecting if the stable is open, closed, or job-locked.
- **Access Control**: Stable access can be limited by job and job grade.
- **Horse Return**: Return horse at stable (when open) or using the flee button in the horse menu.
- **Care and Maintenance**: Feed and water your horse to increase health and stamina. Brushing your horse will clean it and give a slight increase in health and stamina.
- **Stat System**: Each horse breed has base stats (speed, acceleration, handling, health, stamina) on a 1-10 scale, stored as JSON in the database. Stats increase through the level-up system.
- **Data Persistence**: Horse stats (health, stamina, speed, acceleration, handling) are saved as a JSON object in the `stats` column. Health and stamina core values are derived from these stats on spawn and saved back on despawn.
- **Cooldown**: Configurable cooldown time for selling tamed horses.
- **NPC Spawns**: Distance-based NPC spawns.
- **Progression System**: Ordinary care and riding actions award bonding/stat XP.
- **Optional Professional Training**: Paid player-to-player sessions are supplied by the separate `bcc-horse-training` resource.
- **Config Options**: Only trainers can buy horses from a stable (set per stable).
- **Revival**: Revive your downed horse using the horse reviver item.
- **Looting**: Allow player horse looting.
- **Death Management**: Horse death behavior configured in `config/settings.lua`.

## Horse Training

### XP & Bonding System

Gain XP by riding, feeding, watering, and brushing your horse. As XP accumulates, the horse progresses through bonding levels (0-4) which unlock new abilities and tricks. XP also drives the stat leveling system for permanent stat upgrades.

#### Bonding Levels

- **Level 1**: Horse can drink from rivers and lakes.
- **Level 2**:
  - Horse can rest. *(Future update will regain stamina)*
  - Shocking events disabled for a calmer horse.
  - Trick: **Rear-Up** by pressing `left-ctrl` + `space`
- **Level 3**:
  - Horse can sleep. *(Future update will regain health and stamina)*
  - Gunshot flee response disabled.
  - Trick: **Skid/Slide** by pressing `left-ctrl`
- **Level 4**:
  - Horse can wallow.
  - Trick: **Dance** by pressing `space`
  - Trick: **Side-Pass** by pressing `space` + `A` or `D`

#### Stat Leveling System

- Every `xpPerLevel` XP (default: 1000), the horse gains a level and one stat increases by 1.
- Stats cycle in order: **Health → Stamina → Handling → Acceleration → Speed** (repeats every 5 levels).
- Stat upgrades are permanent and saved to the database.
- XP continues to accumulate even after reaching max bonding level — stat upgrades are independent of bonding.

### Health & Stamina System

- Health and stamina are derived from the horse's `health` and `stamina` stats (1-10 scale), scaled to 0-100 core values on spawn (`stat * 10`).
- **Boosts** (from feeding, watering, brushing) use `EnableAttributeCoreOverpower` to temporarily exceed the horse's natural maximum with a gold-core visual effect. Boosts decay naturally and are **not** saved to the database.
- On despawn/return/flee, current core values are read, converted back to the 1-10 scale, and saved in the `stats` JSON column.
- The separate `health` and `stamina` database columns have been removed — all stat data is stored in the `stats` JSON column.

## Horse Taming

- Tame wild horses and return to a trainer area to sell or register your tamed horse.
  - If you want to keep the tame and have room in your stable, pay a registration fee, and it will be added to your stable.
- Job check if Trainer job is required.
- If the player does not have the Trainer job, the tamed horse can be given to a trainer to sell or register.

## Horse Trading

- While leading your horse, approach another player, and a trade prompt will appear.
- Tack is character-owned, so equipped tack is returned to the sender's inventory when a horse is traded.

## Horse Tack

Tack settings live in `config/tack/catalog.lua`, with each component category in its own `config/tack/categories/<category>.lua` file. Currency is configured once for the entire tack shop:

```lua
TackConfig = {
    currency = TackCurrency.EITHER,
}
```

- `TackCurrency.CASH`: cash only
- `TackCurrency.GOLD`: gold only
- `TackCurrency.EITHER`: the player chooses cash or gold at checkout
- `TackCurrency.FREE`: no charge

Components contain explicit display labels and both possible prices:

```lua
{ label = 'Saddlecloth 1', hash = '0x127E0412', cashPrice = 10, goldPrice = 1 }
```

Purchased pieces are stored in `bcc_horse_tack_items`; equipped slots are stored in `bcc_horse_tack_loadouts`. Durability is persisted but is not consumed in this release. The service layer supports unequipped item transfers, while player-facing tack trading is reserved for a later UI.

## Tips

- **Whistling**: A short whistle will call your horse. A long one will set your horse to follow you. A second whistle or mounting your horse will cancel following.
- **Horse Info**: Press `Q` in the horse prompts to view standard horse info.

## Commands

- `/horseRespawn`: Respawn your horse while bypassing the distance check.
- `/horseInfo`: View more detailed horse info than the standard **Show Info** display.
- `/horseSetWild`: *Dev Mode Only* - Set a tamed horse wild to test taming.
- `/horseWrithe`: *Dev Mode Only* - Set horse to writhe state to test reviving.

## Configuration

### Horse Catalog (`config/horse_catalog.lua`)

Each horse breed includes base stats on a 0-9 configuration scale. The UI displays these values as 1-10:

```lua
stats = { speed = 5, acceleration = 4, handling = 3, health = 6, stamina = 7 }
```

These base stats are used on initial spawn and can be increased through the level-up system.

### Care Boosts (`config/care.lua`)

Boost values are additive on top of the current core value (0-100). When the boost would exceed the horse's natural maximum, `EnableAttributeCoreOverpower` is used to create a temporary gold-core effect that decays naturally. Boosts are **not** saved to the database.

```lua
Config.care.boosts = {
    brush = { health = 10, stamina = 10 },
    feed = { health = 20, stamina = 20 },
    drink = { health = 20, stamina = 20 },
}
```

### XP & Leveling (`config/training.lua`)

```lua
Config.training.xpPerLevel = 1000
Config.training.xpRewards = {
    brush = 1,
    pat = 1,
    feed = 1,
    drink = 1,
    riding = 5,
    leading = 5,
}
Config.training.showXpMessage = true
Config.training.showLevelUpMessage = true
```

## Dependencies

- [vorp_core](https://github.com/VORPCORE/vorp-core-lua)
- [vorp_inventory](https://github.com/VORPCORE/vorp_inventory-lua)
- [bcc-utils](https://github.com/BryceCanyonCounty/bcc-utils)
- [feather-menu](https://github.com/FeatherFramework/feather-menu/releases)

## Legacy VORP installation (reference only)

1. Make sure dependencies are installed/updated and ensured before this script.
2. Download the latest release `bcc-stables.zip` at [/releases/latest](https://github.com/BryceCanyonCounty/bcc-stables/releases/latest).
3. Add the `bcc-stables` folder to your resources folder.
4. Add `ensure bcc-stables` to your `server.cfg`.
5. Legacy VORP database installation is no longer supplied by this Feather resource.
6. Add images from `assets/inventory` to: `...\vorp_inventory\html\img\items`.
7. Restart the server.

The `stats` JSON column stores progression ranks. Current health and stamina core percentages are stored separately in `current_health` and `current_stamina`.

## Credits

- lrp_stables
- [ByteSizd](https://github.com/AndrewR3K) - Vue Boilerplate for RedM
- [SavSin](https://github.com/DavFount) - UI conversion to VueJS
- Stephenlikewhoa
- [Dokoboe](https://github.com/dokoboe)

## GitHub

- [bcc-stables](https://github.com/BryceCanyonCounty/bcc-stables)

Tack categories: saddles, saddlecloths, stirrups, saddle horns, saddlebags, bedrolls, bridles, holsters, horseshoes, masks, manes, tails and mustaches. Saddle-dependent bags/bedrolls/holsters remain independent pieces; horns/stirrups remain saddle assemblies. Bag storage is bound to the unique saddlebag piece when Config.saddlebags.enabled is true. See docs/FEATHER_INTEGRATION.md for the item seed and Inventory collection allowlist update.

Saddlebag storage follows the unique bag piece (Config.saddlebags: 50 slots / 250 weight by default). Filled bags may be traded with explicit contents disclosure; stable buy-back requires empty bags. Native Cargo access, contents persistence/movement and filled-bag trades have passed live testing. See docs/FEATHER_INTEGRATION.md for Inventory policy/deployment.

Native target-menu Flee now uses the same generation-fenced store/clear flow as HorseStore, respecting Config.stable.fleeEnabled and retaining condition and saddlebag contents. See docs/FEATHER_INTEGRATION.md for the target_menu.lua manifest update and live test.

Target-menu Flee uses the original run-away native, followed by server Store cleanup at ten seconds or over 200 metres. Normal HorseStore remains immediate; occupancy is rechecked before deletion.

### Feather injury/revival testing

Recoverable injuries are implemented behind `Config.death.enabled` (enabled by default). Enable persistent writhe, keep permanent death false, and set
`reviveHealth` / `reviveStamina` (default 25 each). Use the existing Inventory
Horse Reviver beside a downed horse. Committed injury survives storing and
restarting. Tack/cargo remain intact. No legacy death commands are loaded.
The automatic installer creates the reviver definition with its Use flag enabled
and grant Inventory purpose `stables.revive.v1` for `consumable_horse_reviver`.
See docs/FEATHER_INTEGRATION.md, Recoverable horse injuries, for deployment and
live acceptance steps. Implemented and offline-tested; live testing pending.
### Native Revive prompt follow-up (2026-10-30)

The primary revival interaction is now the native horse Revive prompt, using
original Horses INPUT_REVIVE handling for the current downed target. The shared
nearby-horse reader handles this even when Cargo/Flee/world-care are disabled.
The client sends only generationId; server-side Inventory membership lookup
selects the owned reviver instance and reuses the same durable care receipt.
Missing items and stale calls cannot consume or revive. Inventory Use remains
an optional equivalent entry point, not a required player step. Live acceptance
should activate the native Revive prompt rather than opening Inventory.
475 offline tests pass; native prompt rendering/animation is live pending.
No additional manifest, configuration or SQL changes beyond the injury build.
### NPC professional training (Feather)

The integrated instructor courses are optional: database setup is automatic;
merge the Config.training block from config/settings.lua, and enable training with
saved bonding enabled. Existing surveyed grounds provide leading/riding courses
through an outdoor instructor's L prompt and feather-menu-v2. Defaults are $35
on completion, up to 75/112 XP, and 1000 professional XP per horse per UTC day.
Training shares saved bonding/permanent progression. Unfinished courses cancel
without payment; completed payment/XP is durably recovered. Storing cancels an
unfinished course. Keep the standalone bcc-horse-training resource stopped.
502 offline tests pass; live training acceptance is pending. Flaming Hooves is
still deferred. Full setup/test details are in docs/FEATHER_INTEGRATION.md.
