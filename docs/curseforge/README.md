# The CurseForge listing

Everything the Polestar: UI project on CurseForge (https://www.curseforge.com/wow/addons/polestar-ui, project id 1798489) needs, in one folder:

| File | What it is |
|---|---|
| [description.html](description.html) | The project description for CurseForge's WYSIWYG editor: paste it whole into its HTML source view. An evergreen overview of the whole addon (no version numbers or "new in"; what changed lives in CHANGELOG.md and the Files tab). Every image has its width and height, so each shows at the column's width |
| [description.md](description.md) | The same text for the Markdown editor, if the HTML one is ever unusable (made from description.html) |
| [preview.html](preview.html) | A local preview: description.html at CurseForge's description width (836 px) on a dark page with approximated description styles; open it in a browser |
| `media/*.jpg` | The description's still pictures (below), taken in the game |
| `gallery/*.jpg` | The gallery: 1920x1080 pictures, uploaded by hand (titles below) |
| `images/logo-400.png` | The project avatar (CurseForge asks for 400x400 pixels), not made yet: Polestar's emblem on a night tile, no text |

The description's images point at `main` on GitHub
(`https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/...`),
so they load as soon as this folder is on `main` and the repository is public.
CurseForge does not show SVG reliably and cannot follow relative links. Its
sanitizer keeps headings, paragraphs, lists, links, `code`, `hr`, tables and
`img` with `width` and `height`; it drops classes and most styles, and gives
tables striped row backgrounds. An empty paragraph (`<p>&nbsp;</p>`) spaces the
sections. CurseForge does not allow links to downloads hosted elsewhere, so the
description links to the source, the issues and the changelog on GitHub, never
to the releases page.

Pictures are the game window's own pixels, as shot (1x, never upscaled), shown
at their own size (at most the column's 836 px); each `<img>` carries its real
width and height. The whole-screen shots (HUD layout, damage meter, bank, World
Map) are not taken yet: their text sections have no picture.

| File | Size | JPEG | Shown at | Shows |
|---|---|---|---|---|
| `media/setup.jpg` | 555x488 | 56 KB | as stored | The setup page, Layout step |
| `media/character.jpg` | 823x454 | 100 KB | as stored | Character, gear and stats drawer |
| `media/spellbook.jpg` | 605x505 | 49 KB | as stored | Spellbook |
| `media/talents.jpg` | 656x547 | 78 KB | as stored | Talents with staged points |
| `media/professions.jpg` | 666x505 | 68 KB | as stored | Professions (no slot in the description yet) |
| `media/bags.jpg` | 387x575 | 83 KB | as stored | Combined bags in categories |
| `media/collections.jpg` | 622x523 | 75 KB | as stored | Collections, Appearances |

The in-game shots come from `npm run shots` (`/puishots`, see docs/ingame.md), the
whole-screen ones from a real character in each layout. Show no version and no
character names that matter.

## Summary

For the project's summary field (plain text, at most 150 characters; this one
is 126):

```text
Every game window and the whole HUD remade in Polestar's look for WoW: Forever, with five role screen layouts. Needs Polestar.
```

## Project settings

- [ ] **Name:** Polestar: UI (live at https://www.curseforge.com/wow/addons/polestar-ui)
- [ ] **Slug:** `polestar-ui`
- [ ] **Summary:** the text above
- [ ] **Description:** [description.html](description.html), pasted whole into the WYSIWYG editor's HTML source view
- [ ] **Avatar:** `images/logo-400.png`
- [ ] **Categories:** Unit Frames (primary), Action Bars, Bags & Inventory, Map & Minimap, Chat & Communication, Tooltip, Buffs & Debuffs, Combat
- [ ] **Game flavour and version:** Forever, the version the .toc's Interface line names (16001)
- [ ] **Licence:** GNU General Public License version 3 (GPL-3.0; the repository says "or later")
- [ ] **Source URL:** https://github.com/rohkin/polestar-ui
- [ ] **Issues URL:** https://github.com/rohkin/polestar-ui/issues
- [ ] **Wiki or docs URL** (if asked): https://github.com/rohkin/polestar-ui/blob/main/README.md
- [ ] **Experimental:** off, so the project syncs to the CurseForge app
- [ ] **Allow comments:** on
- [ ] **Relations:** Polestar (https://www.curseforge.com/wow/addons/polestar) as a required dependency; the .toc has `## Dependencies: Polestar`

The category names are CurseForge's World of Warcraft addon categories as
remembered, not checked against its search page: look at the project's
category picker and drop any name it lacks (it allows a primary plus a few
more).

## Uploads

### The file

Nothing is uploaded by hand. The file comes from the GitHub tag workflow: a
version tag runs the BigWigs packager (`.pkgmeta`, which ignores `tools`),
which builds the zip and sends it to CurseForge for project 1798489 along with
the GitHub release (`node tools/release.js`, see the release skill). Its addon
folder `PolestarUI` sits at the top level, as CurseForge and its app expect.

### The gallery

The files in `gallery/`, 1920x1080 (night ground, title and one line, the window scaled up 1.35x to 1.7x), in this order, each with its title and
description. `01-featured.jpg` is the featured one (the project's thumbnail).
Like the description they show no version, so they stay true.

| File | Title | Description | JPEG |
|---|---|---|---|
| `01-featured.jpg` | Polestar: UI | Every window and the HUD in Polestar's look, for WoW: Forever: Character, Bags and Talents side by side | 299 KB |
| `02-setup.jpg` | Start from a screen layout for your role | Five role layouts place the whole screen; the one for your class and spec is marked | 151 KB |
| `03-character.jpg` | Character, in Polestar's look | Gear around the model, a stats drawer, gear sets, reputation and currency | 218 KB |
| `04-talents.jpg` | Talents with points staged until Apply | The trees on the class's art; spend freely, then commit once | 167 KB |
| `05-spellbook.jpg` | Spellbook with every tab and cooldown | Search, filter and drag spells to your bars | 133 KB |
| `06-bags.jpg` | Bags sorted into categories | One grid in groups, with a search that understands #kind, q>rare and ilvl>50 | 172 KB |
| `07-professions.jpg` | Professions and crafting | Recipes, skill levels and crafting in one quiet window | 156 KB |
| `08-collections.jpg` | Collections | Appearances, mounts, toys and pets, each counting what you have | 154 KB |

## For a new release

1. Tag the release; the workflow uploads the zip (above). The changelog is the
   version's section of CHANGELOG.md.
2. The description is evergreen: it says what Polestar: UI is and does, never
   which version did what, so a release usually needs no change to it. Only
   when a release adds a whole window or HUD piece, or removes one, edit
   [description.html](description.html), make the same change in
   [description.md](description.md), and paste the new description.html between
   the markers in [preview.html](preview.html) with the
   `https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/`
   prefix taken off.
3. Get the change onto `main` first: the description's images load from there.
4. On CurseForge, open the description in the WYSIWYG editor, switch it to its
   HTML source view, replace everything with description.html, save, and check
   that each picture shows at the column's width.
