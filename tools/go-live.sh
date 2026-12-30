#!/bin/bash
# Publish this website for the first time. In Positron: Terminal > Run Task > Go live.
# It checks that everything is ready, then asks before changing anything. It is safe to run again.
set -euo pipefail
cd "$(dirname "$0")/.."
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
stop() { echo "STOP: $1"; exit 1; }

command -v gh >/dev/null || stop "The GitHub command line tool is missing. Install it with: brew install gh"
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner) || stop "Could not reach GitHub. Check your connection, or sign in with: gh auth login"
url="https://$(basename "$repo" | tr '[:upper:]' '[:lower:]')"

[ "$(git branch --show-current)" = main ] || stop "Switch to the main branch first."
[ -z "$(git status --porcelain)" ] || stop "Some edits are not committed. Commit them, click Sync Changes, then run this again."
git fetch -q origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || stop "This Mac and GitHub differ. Click Sync Changes, then run this again."
built=$(gh run list --workflow publish.yml --commit "$(git rev-parse HEAD)" --json conclusion --jq 'any(.[]; .conclusion == "success")')
[ "$built" = true ] || stop "GitHub has not finished building your latest version, or the build failed. See https://github.com/$repo/actions"

echo "READY: your latest version is on GitHub and builds without errors."
echo
echo "Going live makes $repo public, including past versions of every file,"
echo "and puts the website at $url"
read -r -p "Type publish to go live, or press Return to stop: " answer || true
[ "${answer:-}" = publish ] || { echo; echo "Stopped. Nothing was changed."; exit 0; }

if [ "$(gh repo view --json visibility --jq .visibility)" != PUBLIC ]; then
  echo "1/3 Making the repository public"
  gh repo edit "$repo" --visibility public --accept-visibility-change-consequences
fi

echo "2/3 Turning on GitHub Pages"
pages=
for _ in 1 2 3 4 5; do
  if gh api -X POST "repos/$repo/pages" -f build_type=workflow >/dev/null 2>&1 ||
     gh api -X PUT "repos/$repo/pages" -f build_type=workflow >/dev/null 2>&1; then pages=on; break; fi
  sleep 3
done
[ "$pages" = on ] || stop "Could not turn on Pages. In Settings > Pages, set Source to GitHub Actions, then run this again."
gh repo edit "$repo" --homepage "$url"

echo "3/3 Building and publishing (a minute or two)"
newest() { gh run list --workflow publish.yml --event workflow_dispatch --limit 1 --json databaseId --jq '.[0].databaseId // ""'; }
before=$(newest)
gh workflow run publish.yml --ref main
run=$before
for _ in {1..30}; do run=$(newest); [ "$run" != "$before" ] && break; sleep 2; done
[ "$run" != "$before" ] || stop "The build did not start. Run this again."
gh run watch "$run" --exit-status --interval 5 >/dev/null || stop "The build failed. See https://github.com/$repo/actions"

for _ in {1..30}; do
  if curl -sfL -o /dev/null "$url"; then
    echo "LIVE: $url"; open "$url"
    python3 tools/check-live.py || stop "The site is online, but the lines above need a look. See 'If something looks wrong' in the README."
    exit 0
  fi
  sleep 5
done
stop "Published, but $url is not answering yet. Try it in a few minutes, or run this again."
