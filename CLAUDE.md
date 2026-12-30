# Personal academic website (Quarto)

The README explains how to edit, check and publish. This file is public once the website is, so keep private details out of it.

## Launch status

- Publish date: 2027-01-01. Until then the repository stays private and GitHub Pages stays off.
- Do not publish, make the repository public or turn on Pages without the owner's explicit go-ahead, given on or after that date.
- The checklist is `private/LAUNCH.md`. Mark each item done, pending or blocked. Git ignores `private/`, so the checklist never goes online.
- Remove this section once the website is live.

## Reporting

When reporting that a task is complete, list what was checked, how it was checked (command, file or address), and anything that was not verified.

## Working here

- The owner edits pages by hand. Run `git status` first, and keep their wording.
- Every render and preview writes to the same `_site` folder. While a preview is running, render in a temporary copy instead.
- To check a render: `python3 tools/check-site.py`, then `quarto run tools/check-browser.ts`. The second one opens every page in Chrome.
- If `quarto` is not found on a Mac, use `/Applications/Positron.app/Contents/Resources/app/quarto/bin/quarto`.
- Papers and research areas live only in `data/publications.yml`, and chart numbers only in `data/charts.yml`.
- Anything pushed to `main` goes online within minutes once the website is public. Commit and push only when asked.
