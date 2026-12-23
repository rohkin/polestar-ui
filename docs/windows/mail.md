#### Mail (`MailFrame`, `OpenMailFrame`) — Risk: low
Opened by the interaction manager (MailInfo), taken as above
(`ns.Interaction`, `CloseMail`).
- **Shell:** the compact grid (`ns.Plain`, `ns.Compact`), 560×560 (was
  760×600), no sidebar. Top tabs (`ns.TopNav`): Inbox, Send Mail (no Send Mail
  for a trial account, `GameLimitedMode_IsActive`); stock has no tab icons.
  The subtitle counts letters or attachments; the mailbox has no search.
- **Inbox:** a row per letter (`GetInboxHeaderInfo`): the package or the
  sender's icon in a well (the first item's quality border), sender in Label,
  subject in Small (each one line, truncated); unread letters text and textDim, read ones textDim and
  textMuted with the icon faded; days left at the right (warning under 3,
  danger in hours under a day); money and COD as Money lines. The open
  letter's row has the selection wash and accent bar. Tooltip as
  `InboxFrameItem_OnEnter`: the one item (`SetInboxItem`) or "Multiple items
  (n)", the money or COD, when it is deleted or returned. Shift-click
  (`MAILAUTOLOOTTOGGLE`) takes a letter whole (`AutoLootMailItem`, never a
  COD's) and opens it. Over 50 letters the subtitle says how many wait; room
  made fetches more (`CheckInbox` as often as `C_Mail.CanCheckInbox` allows,
  as `InboxMixin:Update`). The stock 7-a-page paging is one scrolling list.
  Footer: "Open all" (the stock `C_Mail.SetOpeningAll` loop, one money or item
  per `MAIL_INBOX_UPDATE`; "Opening..." and off while it runs (off with no mail too, its tooltip saying why); skips GM and
  COD letters and items `MAIL_FAILED` names; stops with the bags full).
- **Open letter:** a flyout right of the list (`ns.DockFlyout`): sender,
  subject, body text; an auction invoice (`GetInboxInvoiceInfo`: sold, won,
  pending with its arrival time) or a crafting order
  (`C_Mail.GetCraftingOrderMailInfo`) as label and amount lines; then an Item
  Grid: the letter's copy (`TakeInboxTextItem`, when takeable and not yet
  taken), its money (`TakeInboxMoney`), its items (`TakeInboxItem`, tooltip
  with the COD). Take (all; off with nothing left), Reply (`SendMail` with the reply ID; off for the
  game's letters, oneself and no sender), Return or Delete; an off button says
  why in its tooltip. COD asks first
  naming the price, or says the money is short (`COD_CONFIRMATION`,
  `COD_ALERT`); Delete asks only while items or money remain (`DELETE_MAIL`,
  `DELETE_MONEY`); closing a letter whose copy was taken and that holds
  nothing more deletes it (not a pending sale's), as the stock `OnHide`;
  switching to another letter deletes none (`InboxFrame_OnClick`). An index
  moves as letters come and go, so the Delete and COD dialogs and each step
  of Take first check it still is the same letter (`letterAt`, `same`:
  sender, subject, money, COD, items, days) and else do nothing. Both
  dialogs close with the window.
  Outbid and cancelled auction letters are plain letters with money or items.
- **Send:** To, Subject, Body (Tab walks them, Enter in To or Subject goes
  on). To completes names as the stock `SendMailNameEditBox`: the game's
  `C_AutoComplete.GetAutoCompleteResults` with `AUTOCOMPLETE_LIST.MAIL`, in
  its order (your characters, then friends, then guild); typing at the end
  fills in the rest of the first name, highlighted; a list of five under the
  field (the fifth "..." when more match; a tag says Friend, Guild, Group or
  Recent) that Tab, Shift-Tab and the arrows walk, Enter or a click takes,
  Escape closes; Backspace lists nothing. The list is ours: the stock
  `AutoCompleteBox` is chat's too (CLIENT.md rule 15). Then 12 attachment wells
  (`ClickSendMailItemButton`, never while a spell waits for its item; how to
  attach in the well's tooltip; an item dropped on the page takes the first free
  well; `SetSendMailShowing` while the page shows, so the bags' right-click
  attaches), Money or COD (COD needs an item, capped at 10,000 gold with the
  stock error; the switch's tooltip says it needs an item), the postage. The
  subtitle counts the attachments ("2 of 12 attachments."). The subject follows the first item (its name, and
  the stack as "Name (20)") while it is empty or still the last one filled in,
  and empties when the last item goes; one the player wrote stays
  (`SendMailFrame_Update`). "Send" is off until To and Subject are filled, and from
  the press until `MAIL_SUCCESS` or `MAIL_FAILED`, its tooltip saying which. A refundable attachment
  (`MAIL_LOCK_SEND_ITEMS`) asks in Polestar's dialog and answers
  `RespondMailLockSendItem`; `MAIL_UNLOCK_SEND_ITEMS` closes it. A reply sent
  goes back to the inbox. Hiding clears the page, as the stock hide.
- **Left to the stock window:** Report spam (`CanComplainInboxItem`): the
  stock `ReportFrame` opened from our code would reach
  `C_ReportSystem.SendReport` tainted, and that call has restrictions. The read
  emote the stock show performs (`C_ChatInfo.PerformEmote`) has restrictions
  too, and ours opens from the interaction, not a click, so ours does not
  perform it. The stationery art and the gamepad options menu have no counterpart.
- **Taint:** no protected calls.
- **Tests:** `stub_mail.lua` (inbox headers, attachments, COD, invoices,
  waiting mail, the send lock, name completion in the client's order; its
  attach fires `MAIL_SEND_INFO_UPDATE` as the client does); scenes `mail-game-looks` (the skin's compact sizes), `mail` (inbox, no emote, Open all, waiting mail,
  shift-click), `mail-open` (a letter with its copy, attachments and COD,
  Reply, Delete and Return), `mail-invoice`, `mail-send`.
