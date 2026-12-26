# Personal website

Source for my academic website, built with [Quarto](https://quarto.org). Every page is plain Markdown.

## Edit in Positron

1. **File > Open Folder** and choose this folder.
2. Press **Cmd+Shift+B** to start a live preview (or open a `.qmd` file and click **Preview**).
3. Edit and save. The preview refreshes by itself.

| To change | Edit |
|---|---|
| Home page, bio, news | `index.qmd` |
| Research summaries | `research.qmd` |
| Publications (site-wide, including the CV) | `data/publications.yml` |
| CV page and its PDF | `cv.qmd` |
| Menu, footer, default theme | `_quarto.yml` |
| Colors | `styles/dark.scss`, `styles/light.scss` |
| Layout and type | `styles/site.scss` |
| Photo | `images/shahriar-zamani.jpg` |

## Publish

Commit and push to `main` from Positron's Source Control panel. When the repository is public and GitHub Pages is enabled, GitHub rebuilds and publishes the site.

The CV PDF is generated from `cv.qmd`. Do not add a full CV here: it would expose a home address and phone number.

## Credits

Typeface: Schibsted Grotesk (SIL Open Font License, `fonts/OFL.txt`). Signature data: COSMIC Mutational Signatures v3.4.
