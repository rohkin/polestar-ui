#### Bank (`BankFrame`) — Risk: medium
Opened by the interaction manager (Banker, CharacterBanker, AccountBanker),
taken as above (`ns.Interaction`, `C_Bank.CloseBankFrame`). Beside Baganator or Bagnon ours is blocked: off whatever was saved, and it cannot switch on (`blockedBy`; `Addons/Baganator.lua`, `Addons/Bagnon.lua`; `baganator`, `bags-bagnon`). Forever loads
Camelot's `BankFrame.lua` over the mainline `BankFrameTemplates`: a bank of
bags (`C_Bank.ShouldUsePlayerBagsInBank`). The Bank and the Warband bank each
have bought bags (`C_Bank.FetchPurchasedBankTabData`, the first the bank
itself) and bag slots to put more in.
- **Shell:** 560×560 on the compact grid (`ns.Compact`), no sidebar. The
  player's money sits at the right end of the first body row.
- **Tabs:** a top tab per viewable bank, "Bank" and "Warband bank" (the stock
  page tabs' icons; a lone bank shows no tab). A client that reports tabs
  instead lists each bank's tabs ("Character Gear"; the bank's name only when
  both show), with "buy a tab" tabs (the mainline layout).
- **Main column:** title the bank's name; subtitle the banker ("Thrall · 35 of 42 free."), and what
  the Warband bank holds. "Bag slots": a strip of the bank's bag slots past
  its first (`FetchMaxNumBankTabs`): a bag in one shows its tooltip
  (`SetBagItem` on `Characterbanktab`/`Accountbanktab`) and lights its slots
  below (the stock `BagIndicator`); a click or drag picks it up or puts a bag
  in (`C_Container.PickupContainerItem`); a slot not bought is faded, its
  tooltip names the next one's cost and a click buys it (the label says the
  cost too, as the stock "Cost:" beside Purchase). Then an Item Grid of every
  bought bag's slots (36px wells, 4px apart; the stock pages of 88 are one
  scrolling grid): count, quality border, locked faded, quest marks and
  cooldown sweep as `BankPanelItemButtonMixin:Refresh`, and Polestar's marks
  (`Polestar.API.PaintBagButton`, 0.4.5, as the Bags' wells: handed over only
  when a slot's item changes); the search on the tab row
  (`C_Container.SetItemSearch`) dims what does not match. A bank with nothing bought says what buying gives,
  with Buy and its cost; a locked bank (`FetchBankLockedReason`) says why.
- **Footer:** Clean up (`C_Container.SortBank`, asked first while
  `bankConfirmTabCleanUp` is on, with "Do not ask again"); on Warband
  "Deposit money" / "Withdraw money" (`W.Modal` with a Money Input; off as
  `CanDepositMoney`/`CanWithdrawMoney` say, the reason in the tooltip); "Deposit all"
  (`C_Bank.AutoDepositItemsIntoBank`, asked first on Warband).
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
  Tabs, layout and footer only on open, a tab, `BANK_TABS_CHANGED`,
  `BANK_TAB_SETTINGS_UPDATED`, `BAG_CONTAINER_UPDATE` and the money events.
  Scene `bank-sort`.
- **Tests:** `stub_bank.lua` (bags, bag slots, `C_Container` slots, `C_Bank`, the cursor); scenes `bank` (grid, the banker's portrait, bag slots, overlay type `item` and the secure target on the hovered slot, none in combat, nothing picked up while targeting, Clean up), `bank-warband` (money, Withdraw off with its reason, the refund prompt, the lock), `bank-buy-tab` (bag slots, the first purchase, the tab layout).
