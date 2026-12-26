Aurora
======

Aurora is a Blizzard UI skinning addon. It gives the default interface panels and frames one clean, consistent look.

It runs on its own, or embedded inside another addon. RealUI embeds it through `RealUI_Skins`.


Supported Clients
-----------------

One package and one TOC, `Aurora.toc`, cover five clients. Each client loads only its own skin manifest, chosen line by line with a load directive:

| Client | Interface | Load directive | Skin manifest |
| ------ | --------- | -------------- | ------------- |
| Retail (Midnight 12.1.x) | `120107` | `[AllowLoadGameType standard]` | `AddOns_Mainline.xml` |
| WoW Forever (1.60.x) | `16001` | `[AllowLoadGameType camelot]` | `AddOns_Forever.xml` |
| Mists of Pandaria Classic | `50504` | `[AllowLoadGameType mists]` | `AddOns_Mists.xml` |
| Burning Crusade Classic | `20506` | `[AllowLoadGameType tbc]` | `AddOns_TBC.xml` |
| Classic Era (1.15.x) | `11509` | `[AllowLoadGameType vanilla]` | `AddOns_Vanilla.xml` |

Retail is the main development target.

Since 12.1.7.5 Aurora also has the skins for retail 12.2.0 and WoW Forever 1.60.2, written from the source of the two test clients. Each skin checks that a new frame is there before it touches it. The TOC does not list the interface numbers of those patches yet: on a test client, turn on "Load out of date AddOns".

WoW Forever is built on the Mainline UI with a `Camelot` game overlay, so Aurora treats it as a Mainline-family flavor, not as a classic port. The other clients don't know the `camelot` token, and a client treats an unknown token as a match. The Forever line therefore also carries `[ExcludeLoadGameType standard, classic]`. Skins that only Camelot needs live in `Blizzard_X\Camelot\`, beside `Mainline\`.

Don't add a suffixed TOC (`Aurora_Mainline.toc` and so on) back. On its own client, a suffixed TOC takes priority over `Aurora.toc`. The same applies when upgrading from 12.1.0.10 or older: delete the Aurora folder first rather than unzipping over it, or the old `Aurora_*.toc` files stay behind and keep loading.


Quick Start
-----------

  * Type `/aurora` to open the options panel.
  * Type `/aurora help` to list every command.
  * Type `/aurora status` to check configuration, compatibility and integration health.


Options
-------

The options panel is under Settings → AddOns → Aurora. It has four sections:

  * **Features**: turn skinning on or off for bags, banks, chat, loot, tooltips, the character sheet, the objective tracker, the main menu bar and fonts. Turn a component off if another addon handles it. Aurora warns about known clashes, for example with Bagnon, AdiBags, ArkInventory, TipTac and Prat. These changes need `/reload`.
  * **Appearance**:
    * button gradients
    * backdrop opacity
    * a custom highlight color
    * the talent art background and the hero talent anchor presets
    * the **Color Mode** preset, one of **Normal**, **HDR**, **Deuteranopia**, **Protanopia** or **Tritanopia**

    Color Mode changes apply live.
  * **Privacy & Analytics**: turn WagoAnalytics reporting on or off. Aurora sends analytics only while this is on.
  * **Performance**: choose the Lua garbage collection mode:
    * **Smooth** (the default) runs frequent small collection passes.
    * **Default** uses standard Lua behaviour.
    * **Combat Pause** stops collection during combat.

    The change applies at once. A host addon can call `Aurora.ApplyGCMode` / `Aurora.GetGCMode` to change the mode itself.

Settings are saved in `AuroraConfig`. Values are validated on load, and old keys are migrated to their current names.


Slash Commands
--------------

  * `/aurora` - open the options panel.
  * `/aurora help` - list the commands.
  * `/aurora status` - show configuration, compatibility, analytics and integration status.
  * `/aurora debug` - show the debug log (needs LibTextDump).
  * `/aurora skinaudit` - list the skins that failed to apply this session, with the client build and interface version.
  * `/aurora reset` - reset the configuration to defaults (then `/reload`).

The options panel and slash commands live in `gui.lua`. An embedding host usually includes only `Skin\skin.xml` and a flavor manifest, so `/aurora` does not exist there and the host supplies its own options UI. Under RealUI, `RealUI_Skins` stores `AuroraConfig` per profile.


Layout
------

  * `Skin/`: the engine and its public API (`Aurora.Base`, `Aurora.Skin`, `Aurora.Hook`, `Aurora.Color`, `Aurora.Theme`, `Aurora.Util`). `Skin/init.lua` sets the flavor flags (`private.isRetail`, `isForever`, `isMists`, `isBCC`, `isVanilla`, …).
  * `Skin/Interface/AddOns/`: one folder per Blizzard addon, holding the per-flavor skins (`Mainline\`, `Camelot\`, `Classic\`, `TBC\`, `Mists\`, `Vanilla\`), and the generated `AddOns_<Flavor>.xml` manifests.
  * `Skin/shared/`: skin bodies shared across flavors. Each flavor calls them through a thin wrapper.
  * `config.lua`, `compatibility.lua`, `analytics.lua`, `integration.lua`, `aurora.lua`, `gui.lua`: configuration, conflict detection, analytics consent, error handling, startup, and the options UI.
  * `dev/`: tooling for developers. The packager leaves this folder out.

**Never edit the manifests by hand.** Regenerate them with `dev/updatexmls.py`. The script resolves each client's TOCs against the `wow-ui-source*` checkouts next to the repo, and it also reports:

  * skin templates a flavor calls but never registers
  * positional `select(n, ...)` child picks that break when a client adds a child

`AddOns_Mainline.xml` was last made from the source of retail 12.2.0. Until that patch is live, don't regenerate it from the live source: the lines for the training room and the house guestbook would be dropped, and their skins would not load.

`dev/forever_report.py` rebuilds the gap analysis between Camelot and Mainline.

Every skin runs inside `pcall`. A skin written for frames that a client lacks therefore fails without an error message. After logging in on a new or updated client, run `/aurora skinaudit` to get the list of skins to fix.


Buttons and Taint
-----------------

Since 12.1.7.1 Aurora writes no fields, methods or marks of its own onto Blizzard's buttons. When Blizzard's secure code reads a field an addon wrote on a frame, that code path is tainted, and a protected update on the button can then be blocked. Skins come in two layers:

  * **Every button, all five clients:** Aurora keeps a button's skin state in its own weak-keyed table. `Skin.FrameTypeButton` still post-hooks `Enable`, `Disable` and `SetEnabled`, and those hooks only recolour what Aurora made. Use `Skin.SetButtonColor`, `Skin.GetButtonColor`, `Skin.SetButtonTextures` and `Skin.GetButtonTextures` instead of the old `SetButtonColor`/`GetButtonColor` methods and `_aurora*` fields on the button. `Skin.GetItemButtonBorder` returns an item button's icon border frame. The legacy `Reskin` still forwards the two old methods.
  * **Buttons a protected update enables or disables:** `Skin.TaintSafeFrameTypeButton(Button, shape, sublevel)` draws the button and its states on a frame of Aurora's own (`"panel"`) or with widget calls only (`"flat"`), and writes nothing onto the button. `Skin.FrameTypeButton` leaves such a button alone. Among others, the quest frame, loot window, group and dungeon finder, game menu, raid window, ready check, friends, guild, spell book and talents buttons use it.

Since 12.1.7.4 tabs and status bars have the same kind of skin, which leaves no field, script or hook of Aurora's on Blizzard's frame:

  * **Tab-system tabs:** `Skin.TaintSafeTabSystemButtonTemplate(Button)` skins one tab of a `TabSystemTemplate` strip. The open tab shows by Blizzard's own white label, an open icon tab by an outline in the highlight color. The strip can rebuild its tabs at any time, so call it again after a rebuild; a second call on the same tab is safe. The talents and spell book, friends, transmog, bank, housing and professions windows use it. The older `Skin.TabSystemButtonTemplate` now calls it.
  * **Status bars Blizzard updates on a secure path or with secret values:** `Skin.TaintSafeFrameTypeStatusBar(StatusBar, keepTexture)` gives the look of `Skin.FrameTypeStatusBar`. The Personal Resource Display and the vehicle bar's health and power bars use it. Pass `keepTexture` for a bar whose fill texture Blizzard changes later.

Some frames keep Blizzard's art on purpose, because the game redraws them on every update and any skin there would taint it: the chat windows' scroll bar and jump-to-bottom button, the loot window's and the Recruit-a-Friend list's scroll bars, the group finder's search results scroll bar, and the classic spell book's bottom tabs.

A git checkout loads `dev/buttonscan.lua`, which the packager leaves out. `/aurora buttonscan` counts addon-owned keys on Blizzard's buttons; run it to check that a build leaves them clean.


Developer Notes
---------------

**Color Mode on your own frames**: an addon built on Aurora can have a frame's backdrop follow Color Mode with `Aurora.Color.RegisterPaletteElement(frame, colorToken, alpha, withBorder)`, where `colorToken` is the name of a color in `Aurora.Color`, such as `"frame"` or `"button"`. Pass `true` for `withBorder` (since 12.1.7.5) if the border has that color too. Releases up to 12.1.7.4 ignore the argument, and the border keeps its old color until a reload.

**Corner cropping**: since 12.1.7 on retail (earlier on Forever), `NineSliceUtil.UpdateCornerCropping` re-sets the texture, texture coordinates and size of a NineSlice's two bottom corners on every call; its callers are `ScrollingFlatPanelMixin:Resize` (the loot window, the Crafting Results windows), the bags' `UpdateFrameSize` and the ready check's `OnLoad` (which crops before Aurora's skin runs). Aurora's backdrop uses those corners as its 1px border pieces, so the crop brings Blizzard's corner art back over the skin. Since 12.1.7.3 one post-hook on `UpdateCornerCropping` (`Skin/Interface/AddOns/Blizzard_SharedXML/NineSlice.lua`) puts the two corners back on any NineSlice Aurora skinned, so a skin needs no `Resize` hook of its own. The hook runs inside the loot window's open, combat included: it only re-sets the two pieces' texture, size and texture coordinates, writes nothing onto Blizzard's tables and does not re-run `ApplyBackdrop`. The classic clients have no such function and skip the hook.


**`GameTooltip_InsertFrame`**: Aurora does not replace this global, and should not. Releases up to 12.1.0.12 replaced it to guard secret `Round()` inputs on the loot history roll tooltips. The cost was trinket upgrades: the replacement wrote `insertedFrames` on the item upgrade preview tooltip, and on confirm Blizzard read that tainted field one call before `C_ItemUpgrade.UpgradeItem()`, which was then refused for any item whose effect text reached the truncation branch. The secret values only appeared because the loot history already ran tainted, from Aurora's own overrides there, which are gone. An A/B with Blizzard's original confirmed both sides: trinket upgrades go through and the LFR loot history is clean.

**`ShouldShowMawBuffs`**: Aurora does not wrap this global, and must not again. From 12.1.0.8 to 12.1.0.13 it did, to hide a throw from `C_UnitAuras.GetAuraDataByIndex("player", 1, "MAW")` in the objective tracker's delve and LFR stage blocks. A login taint log showed the wrapper caused the problem it was meant to hide: the scenario tracker reads the global on every layout, from its first update at login, and reading an addon-written global taints that execution, which then spread to the whole tracker's layout state. The throw only happens when the tracker is already tainted. The objective tracker skin rewrite (Aurora 12.1.0.14) removed that taint, so the wrapper is gone; fix taint at its source rather than by replacing a Blizzard global.


Bug Reports
-----------

Please report issues on [GitHub](https://github.com/RealUI/Aurora).
For support, discussion and quick troubleshooting help, join the [RealUI Discord](https://discord.gg/sasExJYxgf).
