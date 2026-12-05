# Joe Henderson

A research site on the life and music of jazz saxophonist Joe Henderson, with a sourced bibliography.

Live site: https://joehenderson.michaelmcarthur.ca/

## About

- Built as a static site (HTML) and hosted on GitHub Pages.
- Bibliography is managed in a public [Zotero group](https://www.zotero.org/groups/6789162/joe_henderson_bibliography) and generated into `resources.html` from the Zotero Web API.

## Site contents

- **Home:** Introduction to Joe Henderson and links to the site's material.
- **Resources and bibliography:** Research sources organized into collections and generated from the public Zotero group.
- **Discography:** Session-by-session discography covering 1958–1997, adapted from the Jazz Discography Project under the GNU Free Documentation License.
- **Henderson (the dog):** A short introduction and photo carousel featuring the site owner's dog.
- **Corrections or suggestions:** A Google Form embedded on the site.
- **Copyright and licensing:** CC BY 4.0 terms for original writing and exclusions for separately licensed material.
- **In preparation:** A biography and listening guide.

## Updating the bibliography

### In VS Code

1. Make and publish your changes in the public Zotero group.
2. Open this repository in VS Code, then open **Terminal > New Terminal**. Make sure the terminal is at the repository root.
3. Run this in the PowerShell terminal:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\update-bibliography.ps1
   ```

   The script needs an internet connection. The execution-policy bypass applies only to this PowerShell process and does not change your system settings.
4. Preview `resources.html` locally and check the generated bibliography.

## Updating the discography

The discography's source of truth is [`data/discography.json`](data/discography.json), and its structure is described by [`data/discography.schema.json`](data/discography.schema.json) using JSON Schema Draft 2020-12. The published [`discography.html`](discography.html) is generated from the JSON data and [`discography.template.html`](discography.template.html), so make content changes in the JSON file rather than editing the generated page.

The optional `about` metadata links Joe Henderson to his Library of Congress Name Authority File (LCNAF) record and relevant Library of Congress Subject Headings (LCSH).

### In VS Code

1. Open `data/discography.json` and find the year and session you want to change. Keep sessions, content blocks, tracks, and related releases in their existing order.
2. Edit the existing text, or copy a nearby item with the same structure when adding a session, track, or release. Preserve the field names and JSON punctuation. A session's `blocks` can contain:
   - `paragraph` entries for personnel or location text (`class` is `pers` or `loc`);
   - `tracks` entries with `number`, `title`, and `release`;
   - `releases` entries with `marker`, `catalogNumber`, `description`, and optional `dateOrStatus` (a string or `null` when the source provides none).
3. If you change discography content, set `lastUpdated` to the change date in `YYYY-MM-DD` format. This date supplies the page's citation metadata and footer.
4. Save the JSON file, open **Terminal > New Terminal**, and run this from the repository root:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build-discography.ps1
   ```

   The build uses Windows PowerShell and has no additional dependencies. It checks the JSON structure and confirms the generated record counts before writing `discography.html`.
5. Preview `discography.html` locally. Check the changed entries, year links, search, source/license notice, and date. Review the Source Control diff to ensure only intended changes appear.

Keep the source attribution, copyright statements, and GNU Free Documentation License information in the JSON `source` object. Do not remove or rewrite them when editing discography entries. The template owns presentation and the search script; edit it only for page layout or behavior, then regenerate the page.

## Credits

- Hosting: GitHub Pages.
