#### Trainer (`ClassTrainerFrame`) — Risk: medium
Demand-loaded; opened by the interaction manager (Trainer) and by Forever's
`GameEvent` (`TRAINER_SHOW`): both are taken (`ns.Interaction`,
`CloseTrainer`). Its show and hide also run `UpdateMicroButtons`: one more
reason it is never opened. There is no Train All: Polestar removed its bulk
spell purchase (`QoL.Trainer.Start`) on purpose.
- **Shell:** 560×560 on the compact grid (`ns.Compact`), no sidebar. Band
  title: "Warrior trainer" ("Profession trainer", "Pet trainer", "Trainer"), or
  the category chosen; subtitle: the trainer's name (the pet's at a pet
  trainer) then what can be learnt, or at a profession trainer the rank
  (`GetTrainerTradeskillRankValues`, the stock status bar's "Skill 75
  (+5)/150") in its place; the portrait is gone. Tab row (`ns.TopNav`): the
  stock categories (`Blizzard_TrainerUI_Camelot`: by skill line, sorted by
  name as the stock list) as tabs after All, with counts of what can be
  learnt, when categorized; at its right the sliders button, its dropdown (`ns.SearchInFilter`) the
  search (keeps to the services whose name has it; lit while it runs) over the
  stock filter menu's choices: available, unavailable, used, Clear filters while one is
  off, and Categorize (`C_Trainer.Get/SetCategorizeTrainerUI`; none at a pet
  trainer, which never categorizes). The glyph is lit and its tooltip counts
  the types hidden ("Filter (2 on)"). Many categories crowd the tabs.
- **Main column:** a row per service (service-type headers skipped; the
  rows span the body, a one-line row's name in its middle), as
  `ClassTrainerFrame_InitServiceButton`: icon (desaturated when unavailable),
  name and rank (greyed when unavailable), under it "Requires Level 26,
  Tailoring (75), Defensive Stance" with each unmet part in danger, or
  "Already known"; the cost as a Money line (danger when too dear), at a pet
  trainer the training points ("10 TP"). A profession's next rank
  (`GetTrainerServiceStepIndex`, the stock skill step button) heads the list
  in every view. Hover: the game's tooltip (`SetTrainerService`). Click
  selects, and selects it for the client too (`SelectTrainerService`); the
  first learnable is selected on open. The stock window has no details pane:
  the needs are in the row, the rest in the tooltip.
- **Footer:** the player's money, or a pet's training points left (the stock
  tooltip, `TRAINING_POINTS_TUTORIAL`), at the left; Train (primary,
  `BuyTrainerService`; the stock `CONFIRM_PROFESSION` becomes `W.Modal`), off
  when nothing is selected, known, unavailable, too dear, or a profession
  with no free slot; its tooltip says why (`ns.SetEnabled`), as the stock
  button's for the slot. Redraws on `TRAINER_UPDATE`,
  `TRAINER_DESCRIPTION_UPDATE`, `TRAINER_SERVICE_INFO_NAME_UPDATE`, money and
  training points.
- **Polestar's trainer panel** (0.5.0, `Polestar.UI.TrainerPanel`, the class trainer's
  spell plan): it docks beside the stock `ClassTrainerFrame`, which never shows
  here, so it would float at the screen's centre. `dockPanel` re-anchors it to
  our right edge, 8 out (as Polestar's own `dockToTrainer`), after our show and
  after every `TrainerPanel.Show` (post-hook, set on our first show), only
  while it is up from the trainer (`psFromTrainer`; its `/train` open keeps its
  place). It follows our window (anchored to it); Polestar hides it on
  `TRAINER_CLOSED`. No panel (older Polestar, setting off): nothing happens.
  Its content (a plan of what to buy and the riding saving) is not our list's, so
  docking, not duplicating.
- **Tests:** `stub_trainer.lua` (services with a header, categories and Categorize, the step and rank, training points, both open routes; `stub.trainerPanel()`, a stand-in for Polestar's panel); scenes `trainer` (`TRAINER_SHOW` unregistered, the interaction taken, `ClassTrainerFrame` never shown, needs, header skipped), `trainer-filter` (filter, its count and Clear filters, Categorize, the search), `trainer-pet` (training points), `trainer-profession` (rank, next rank, no slot and the reason in Train's tooltip, a one-line row centred).
