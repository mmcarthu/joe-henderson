# Repository instructions

## Discography

- `data/discography.json` is the canonical discography data. Do not edit the data directly in generated `discography.html`.
- After changing discography content or its template, run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build-discography.ps1` from the repository root and review the generated page.
- Keep the page static. Preserve the existing heading and sibling structure used by the client-side discography search.
- Keep source attribution, copyright statements, and GNU Free Documentation License terms intact in the JSON `source` object and generated source notice.
- Update `lastUpdated` in the JSON when discography content changes; it populates the page's citation metadata and footer.
- See the README's “Updating the discography” section for the editing workflow and JSON block types.
