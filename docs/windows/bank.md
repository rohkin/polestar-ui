#### Bank (`BankFrame`) — Risk: medium
Opened by the interaction manager (Banker, CharacterBanker, AccountBanker),
taken as above (`ns.Interaction`, `C_Bank.CloseBankFrame`). Beside Baganator or Bagnon ours is blocked: off whatever was saved, and it cannot switch on (`blockedBy`; `Addons/Baganator.lua`, `Addons/Bagnon.lua`; `baganator`, `bags-bagnon`). Forever loads
Camelot's `BankFrame.lua` over the mainline `BankFrameTemplates`: a bank of
bags (`C_Bank.ShouldUsePlayerBagsInBank`). The Bank and the Warband bank each
have bought bags (`C_Bank.FetchPurchasedBankTabData`, the first the bank
itself) and bag slots to put more in.
- **Window:** the guide panel, as the combined bags (the player asked,
  2026-12-17; `docs/windows/bags.md`): a plain frame of ours in the
  window's skin and border, on the Menu scale, docked as a panel (`ns.Dock`;
  free, its head drags it). No shell, no starlit band or rim. 460 wide (11
  wells of 36, 4 apart, 12 pad); its height is all of it, never a scrollbar.
- **Head (32):** the banks as text tabs in the heading's face, the shown one
  in the text colour, the others muted ("Bank", "Warband bank", the stock
  page tabs; a lone bank its name alone, not clickable; a client that reports
  tabs instead lists each bank's tabs, "Character Gear" with both banks,
  and "buy a tab" tabs, in the label's face). Then the banker, muted, and on
  the Warband bank what it holds ("Thrall · Holds 500g 0s 0c"). Right: gold
  glyphs for search, Clean up (`layers`; off with nothing bought), the "..."
  menu (Settings..., Use game window), and close. The head sits 50 levels up,
  over the skin's border art (Celestial's ornate frame hid the close). The
  search glyph opens the search over the tabs (`C_Container.SetItemSearch`,
  the bags' too); it closes again once empty and unfocused, and every close
  ends it. The guide's divider under the head.
- **Row (40):** a toggle (`icon-collect`, gold while on;
  `PolestarUIDB.bags.bankSlots`, on at first; off without bag slots) shows the
  bank's bag slots past its first (`FetchMaxNumBankTabs`, 28px wells): a bag
  in one shows its tooltip (`SetBagItem` on `Characterbanktab`/`Accountbanktab`)
  and lights its slots below (the stock `BagIndicator`); a click or drag picks
  it up or puts a bag in (`C_Container.PickupContainerItem`); a slot not
  bought is faded, its tooltip names the next one's cost (the stock "Cost:"
  beside Purchase) and a click buys it. Then the space line, the guide
  window's progress line: "n of m used", "n free". The divider under it.
- **Grid:** every bought bag's slots (the stock pages of 88 are one grid):
  count, quality border, locked faded, quest marks and cooldown sweep as
  `BankPanelItemButtonMixin:Refresh`, and Polestar's marks
  (`Polestar.API.PaintBagButton`, 0.4.5, as the Bags' wells: handed over only
  when a slot's item changes); the search dims what does not match. Taller
  than the screen allows, it takes more columns (up to the screen's width),
  then smaller wells (32, 28), as the combined bags; never narrower than 460.
  A bank with nothing bought says what buying gives; a locked bank
  (`FetchBankLockedReason`) says why.
- **Categories:** with the bags sorted into categories (their setting,
  `PolestarUIDB.bags.view`; the "..." menu's "Sort into categories" here
  switches both), so is the bank, in the bags' groups (`ns.BagCategories`:
  their order, names, colours, custom groups, pins, hidden and folded ones,
  shaped in the bags' window): a plain heading per group, no count, the
  groups packed side by side as the combined bags (`Bags.lua`
  layoutGroups); a heading's click folds its group (its caret, `Cat.Caret`, shows which). The empty slots are one
  free entry ("35 slots", over the first empty slot's well at alpha 0, as the
  bags', so a drop there lands in it; its tooltip counts the free slots), the rest hidden. A slot keeps its group
  until the next layout: an item taken out leaves an empty well where it was;
  one put in an empty slot, or another item in a slot whose group differs,
  lays the bank out again (`repaint`; `Cat.Of` only for a slot whose item
  changed). The fit tries shapes by laying the groups out (a binary search on
  the columns). `ns.BagsRefresh` (a bags setting or group changed) repaints
  the bank (`ns.BankRefresh`).
- **Footer (32):** the divider, then the bank's actions as the guide window's
  links: "Buy (cost) ›" for a bank with nothing bought, "Deposit all ›"
  (`C_Bank.AutoDepositItemsIntoBank`, asked first on Warband), on Warband
  "Deposit money ›" / "Withdraw money ›" (`W.Modal` with a Money Input; off
  as `CanDepositMoney`/`CanWithdrawMoney` say, the reason in the tooltip);
  the player's money at the right. Clean up is the head's glyph
  (`C_Container.SortBank`, asked first while `bankConfirmTabCleanUp` is on,
  with "Do not ask again").
- **Slots:** drag and left-click pick up and place
  (`C_Container.PickupContainerItem`, not protected); a refundable item placed
  in a Warband slot asks first and goes only if still held
  (`ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM`); right-click moves the item to the
  bags, which is the protected `UseContainerItem`: a secure button of ours
  over the hovered slot (`ns.Overlay`, type `item`, "bag slot"), out of combat.
  While a spell waits for its item (an enchant, a stone), picking up is
  applying it, forbidden to us: the overlay's secure click applies it
  (`*target-bag*`, `*target-slot*`), and our own clicks and drags, on slots
  and bag slots, pick nothing up.
  Split with shift-click (`C_Container.SplitContainerItem`, a stepper
  `W.Modal`). Our dialogs close with the bank.
- **Left to the stock code:** tab settings (name, icon, filters, "Assign to")
  open only from a right-click on a stock `BankPanelTab`, which Forever's bank
  of bags never makes; the menu itself (`BankPanel.TabSettingsMenu`) is a child
  of the never-shown `BankFrame` and reads the global `BankPanel`. The bags'
  right-click into the bank is the stock bag button's code: it deposits into
  `BankFrame:GetActiveBankType()` and warns of refunds only while the stock
  bank shows, so with ours it cannot pick the Warband bank or warn.
- **Updates:** as the stock BankPanel: `ITEM_LOCK_CHANGED(bag, slot)` paints its
  one well; `BAG_UPDATE` of a shown container or the bank's bag slots,
  `PLAYERBANKSLOTS_CHANGED` and `PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED` one
  repaint of the contents a frame (the stock `MarkDirty`; the stock panel
  waits for no `BAG_UPDATE_DELAYED`, so neither does ours), which lays
  everything out only if a container came, went or changed size;
  `BAG_UPDATE_COOLDOWN` the cooldowns, `INVENTORY_SEARCH_UPDATE` the dimming.
  Tabs, layout and footer links only on open, a tab, `BANK_TABS_CHANGED`,
  `BANK_TAB_SETTINGS_UPDATED`, `BAG_CONTAINER_UPDATE` and the money events.
  Scene `bank-sort`.
- **Tests:** `stub_bank.lua` (bags, bag slots, `C_Container` slots, `C_Bank`, the cursor); scenes `bank` (the head's tabs, glyphs and search, the space line, grid, bag slots and their toggle, overlay type `item` and the secure target on the hovered slot, none in combat, nothing picked up while targeting, Clean up), `bank-warband` (money, Withdraw off with its reason, the refund prompt, the lock), `bank-buy-tab` (bag slots, the first purchase, the tab layout), `bank-game-looks` (the plain head over the game's looks), `bank-categories` (groups, the free entry, a slot taken out and one put in, back to the grid, a fold).
