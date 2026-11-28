# Useful Barrels mod description

Currently is WIP, this is technical description that isn't finished yet.

## Barrel states (short glossary)
- **Sealed**: a barrel as found in the world. Contents hidden; nothing can be added or taken.
- **Unscrewed** (pipe wrench): the plug is off. Contents visible; fluids can be added (funnel) and taken (rubber hose).
- **Cut open** (welding torch + mask): the whole lid is cut off. Collects rain. Water can be scooped out with carried
  containers without a hose; other fluids still need a hose.
- **Lid closed** (cut barrels only, no tools): "Close Lid" / "Open Lid". A closed barrel keeps its contents and doesn't
  collect rain; it works like an unscrewed barrel (funnel to add, hose to take). It looks like an uncut barrel for now.

### Fluid transfers
- **One consistent transfer speed** on every route: context menu, Transfer Liquid window, Fill / Fill All, and all
  hose transfers. Adjustable (sandbox "transfer time per litre"); the funnel bonus applies on top.
- **"Add All"** in the barrel's "Add fluid" menu: pours every carried container in one go, stops when the barrel is full.
- **Better "Fill" menu:** lists every carried container that can take the barrel's fluid, including part-filled ones
  (e.g. a bucket with 1 L of petrol next to empty buckets), not only empty water containers.
- **Transfer Liquid window** works with barrels: the hose / funnel rules are shown in the window, the character holds
  the bucket at the barrel, and amounts move gradually (also in MP).
- **Barrel <-> barrel and barrel <-> world objects in both directions:** "Add from Object" and the new
  **"Pour into Object"**, within hose length. Add from: sinks, wells, troughs, rain collectors, other barrels.
  Pour into: troughs, rain collectors, other unsealed barrels.
- **Fill from fuel pumps** ("Add from Fuel Pump"): needs power and fuel left in the pump.
- **Vehicles both ways:** refuel a car from the barrel and fill the barrel from a car's tank; hovering a car in the
  menu highlights it.
- **Generator refuel** from nearby barrels with a tooltip showing the fluid and amount.
- **Plumbing:** an open barrel on the floor above a plumbed sink / bath / shower feeds it (vanilla pipe-wrench plumbing):
  Drink, Wash, Fill, tainted water filtered clean, the barrel's level updates. Sealed barrels never feed plumbing;
  non-water fluids come out through Fill only, or are refused (sandbox "Plumbing delivers any fluid").
- **Walking away keeps what was transferred:** a stopped hose transfer keeps the litres already moved.

### Tools
- **Tools can be nearby, not only in your inventory:** a hose or funnel dropped on the floor within the tool
  search distance counts.
- **Optional auto-equip** of the pipe wrench / welding torch and mask for unscrewing and cutting.
- **Configurable blowtorch uses per cut.**
- **Funnel speed bonus** optionally for all containers, not just barrels.

## Switching from the old "Useful Barrels" (B42)
- The old version is deprecated: it stays on the Workshop but won't get further updates.
- (verify) How to switch: unsubscribe from the old mod, subscribe to this one, load the save. Barrels already on the
  map are converted when their area loads. Barrels the old version had already changed: describe the result once tested.
- Never run both versions at the same time.

## Sandbox options
- Leave a value at 0 to use the mod's defaults: 200 L, 300 health, rain factor 0.4.
- **Capacity, health and rain factor** apply to new barrels, and to existing ones the next time they change state
  (unscrew, cut, close / open lid). A barrel never shrinks below what it already holds, and damage is kept as a percentage.
- **Initial contents** (spawn chance, min / max fill, fluid list) only affect barrels found after the change.
  Fluid list example: `Petrol Petrol Bleach Acid` (repeat a fluid to make it more likely).
- Hose length: how far a barrel may be from a car, generator, fuel pump or water source. Tool search distance: how far a
  funnel or hose on the ground still counts. Blowtorch uses per cut.
- "Hide unavailable options": options you can't use right now are hidden instead of shown in red.
- List the main toggles: tool requirements (pipe wrench, welding torch), hose for taking, funnel for adding, funnel
  speed-up, generator / car refuel, fill from vehicles, fuel pumps and world objects.

## FAQ
- **Evaporation:** petrol slowly evaporates from containers that catch rain (game rule, FluidContainerUpdateSystem:
  rain factor > 0, can be emptied, mostly petrol; indoors too). A cut-open barrel evaporates petrol; sealed, unscrewed
  and lid-closed barrels don't. Store petrol with the lid closed. A closed lid also stops rain collection, so you can
  keep a barrel's contents clean.
- **Why does Fill on my cut-open barrel say a rubber hose is required?** Scooping without a hose works only when the
  barrel holds nothing but water (clean, tainted or carbonated) and you fill a carried container (bucket, bottle...).
  Petrol, bleach or any mix with a non-water fluid needs a rubber hose, as do all transfers to another barrel or a
  world object. Check the barrel's contents: its water-level overlay is tinted by the fluid (yellow = petrol).
  Sandbox options turn the hose off: "hose for taking" (Fill / transfer window) and the world-objects hose option
  (barrel ↔ barrel / world object).
- **Water turned acidic / strange?** Fluids mix when you pour one into another. A barrel that already holds
  something will mix whatever you add.
- **Mods compatibility?** Not verified yet and planned for the next update, so use at your own risk.
- **Plumbed sinks have no sub-options** Check whether you have any containers available for the fluid.

## Knows issues

### Sprites
- Faint left edge on some barrels: a column looks missing. The pixels match vanilla, which has a nearly transparent left edge (alpha 14–48).
- Stray pixels in useful_barrels_1_0 and _1, copied from vanilla. They're harmless now that icons use drum icons, but they're still in the pack.

### Wooden barrel
- Vanilla bug: the vanilla "Open Lid" fails on a carpentry_02_126 that has no health, UB is not responsible with that.
