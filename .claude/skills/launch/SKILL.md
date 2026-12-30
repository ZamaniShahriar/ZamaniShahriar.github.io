---
name: launch
description: Guide the first launch of the website, from the last checks to checking the live site.
disable-model-invocation: true
---

Guide the owner through publishing the website for the first time. Stop at the first step that fails, and explain it in plain words.

1. **Date.** Check today's date against `CLAUDE.md`. If it is before the publish date, say so and only do step 2.
2. **Check.** Follow the `prelaunch` skill. Continue only if the result is go.
3. **Publish.** Ask the owner to choose **Terminal > Run Task > Go live** in Positron and type `publish`. The owner does this step. Never type or pipe `publish` into `tools/go-live.sh`, and never change the repository's visibility or Pages settings another way.
4. **Check the live site.** Run `python3 tools/check-live.py`, then open the home page, a research page and the CV on the live address and look at them.
5. **If something is wrong,** say how serious it is. For a small mistake, fix it, and commit and sync when the owner agrees. If something private is showing, give the steps under "Take the website offline" in the README straight away.
6. **Finish.** Update `private/LAUNCH.md`, and offer to remove the Launch status section from `CLAUDE.md`.
