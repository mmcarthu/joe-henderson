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

## Credits

- Favicon: illustration generated with AI (Perplexity) from a photo of Henderson ("Mode for Joe"), the site owner's dog.
- Hosting: GitHub Pages.
