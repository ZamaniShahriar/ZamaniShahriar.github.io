---
name: prelaunch
description: Check that the website is ready to publish and report go or no-go with evidence. Use before the first launch and before large updates. Never publishes.
---

Check whether this website is ready to publish. Do not commit, push, publish or change any page. Do not rely on earlier summaries: run every check again.

1. Read `private/LAUNCH.md` if it exists, and run `git status`. Note any edits that are not committed or not synced.
2. Build a temporary copy, so a running preview is not disturbed:

   ```bash
   copy=$(mktemp -d) && rsync -a --exclude=/_site --exclude=/.quarto --exclude=/.git --exclude=/private ./ "$copy/" && cd "$copy" && quarto render
   ```

   On a Mac without `quarto` on the path, use `/Applications/Positron.app/Contents/Resources/app/quarto/bin/quarto`.
3. In that copy, run both checks:
   - `python3 tools/check-site.py`: papers, charts, local links, CV file, phone numbers
   - `quarto run tools/check-browser.ts`: layout, both themes, accessibility, search descriptions, buttons
4. Search the `.qmd`, `.yml` and `_includes` files for placeholder text (TODO, lorem ipsum, "coming soon"), and for dates that will look old on the publish date.
5. Look for private details in everything that becomes public: the text of the CV PDF, `git ls-files`, and past versions (`git log --all -p`). Look for a home address, phone numbers, personal email, and other people's details.
6. Open each outside link once. Some publishers block automated visits, so report those as not verified, not as broken.
7. Run `bash tools/go-live.sh </dev/null`. With no answer given, it only checks GitHub and stops. It should say `READY`.

Report a table with each item as pass, fail or not verified, and the evidence for it. End with a clear go or no-go. If asked to save the report, save it as `private/launch-report.md`, because a new file anywhere else stops the Go live task.
