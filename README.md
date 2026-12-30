# Personal website

My academic website, built with [Quarto](https://quarto.org). Pages are plain text files, edited in Positron.

## Edit, check, publish

1.  **Open:** in Positron, choose **File \> Open Folder** and pick this folder.
2.  **Preview:** press **Cmd+Shift+B**. The site opens in your browser and refreshes when you save. Run only one preview at a time.
3.  **Check:** stop the preview (**Ctrl+C** in its terminal), then choose **Terminal \> Run Task \> Check website**. A line starting with `OK` means every page, paper, chart and link is in place.
4.  **Publish:** open the Source Control panel, type a short message, and click **Commit**, then **Sync Changes**. GitHub rebuilds the site in a minute or two.

While the repository is private, step 4 saves your work to GitHub and tests that it builds, but nothing goes online.

## Go live for the first time

Do this once. It makes everything here public, including past versions of every file.

1.  Commit and sync your last edits (step 4 above), and give GitHub a minute or two to build them.
2.  Choose **Terminal \> Run Task \> Go live**. It checks that everything is ready and changes nothing until you type `publish`. To check without publishing, press **Return** instead.

To do it by hand on github.com: make the repository public (**Settings \> General \> Danger Zone**), set **Settings \> Pages \> Source** to **GitHub Actions**, then choose **Actions \> Build and publish website \> Run workflow**.

The site will be at <https://zamanishahriar.github.io>. From then on, step 4 above updates it.

## What to edit

| To change | Edit |
|------------------------------------|------------------------------------|
| Home page, bio, news | `index.qmd` |
| Papers, wherever they are listed | `data/publications.yml` |
| Research area names and cards | the end of `data/publications.yml` |
| Research pages | `research.qmd` and the files in `research/` |
| A paper's summary page | its file in `publications/` |
| Talks and posters | `_includes/_talks.md` |
| Learn pages | the files in `learn/`; the list of them is `_includes/_learn-list.md` |
| CV | `cv/shahriar-zamani-cv.qmd` (see [Use your own CV](#use-your-own-cv)) |
| Numbers in the charts | `data/charts.yml` |
| The five icons under the photo | `_includes/_profile-links.md` |
| Photo | `images/shahriar-zamani.jpg` |
| Browser tab icon | `images/favicon.svg`, and `images/favicon.png` (the same icon, 192 pixels) |
| Site name, menu, footer | `_quarto.yml` |
| Colors | `styles/dark.scss`, `styles/light.scss` |
| Layout and type | `styles/site.scss`, `styles/charts.scss` |

## Common jobs

News, talks and papers appear in the order they are written, so add new ones at the top.

### Add news

In `index.qmd`, under `## News`:

``` markdown
[June 2027]{.when} New paper in *Journal Name* on the topic. [Read it](https://doi.org/10.1000/example).
```

### Add a talk or poster

In `_includes/_talks.md`. Keep the backslash at the end of the first line:

``` markdown
**Title of the talk** [Jun 2027]{.when}\
Talk, Name of the Meeting, City, State
```

### Add a paper

In `data/publications.yml`, under `publications:`. Keep the indentation:

``` yaml
  - title: "Title of the paper"
    authors: "Zamani SA, Second AB, Last CD"
    journal: "Journal Name"
    year: 2027
    details: "12(3): 45–67"
    doi: "10.1000/example"
    month: June
    area: genomics
    summary: "One plain sentence on what the paper found."
```

`area` is `evolution`, `genomics`, `x-chromosome` or `other`. Add `selected: true` to show the paper on the home page, and `pmc: "PMC1234567"` to link to a free copy.

To give the paper a summary page, copy a file in `publications/` and rename it, for example to `my-paper.qmd`. Give it exactly the same title as in the block above, then add `page: my-paper` to the block.

### Use your own CV

The CV is generated from `cv/shahriar-zamani-cv.qmd`. To use a finished PDF instead:

1.  Remove your home address, phone number and other people's details. Everything in the PDF becomes public.
2.  Delete `cv/shahriar-zamani-cv.qmd`.
3.  Save your PDF as `cv/shahriar-zamani-cv.pdf`.

Keep the full version in `private/`, which Git ignores.

## If something looks wrong

- **The preview shows old text.** Press **Ctrl+C** in its terminal and start it again.
- **The check lists problems.** Each line names the file and what is missing.
- **The published site did not change.** Open the **Actions** tab on GitHub. A red cross means the build stopped, and the previous version of the site stays online.
- **You want to undo an edit you have not committed.** In Source Control, right-click the file and choose **Discard Changes**.

## Special pieces

| Write this in a page | To get |
|----|----|
| `{{< chart liver >}}` | a chart from `data/charts.yml` |
| `{{< pubs area=evolution >}}` | the papers in one research area |
| `::: {.numbers}` | large key numbers (see `research/evolution.qmd`) |
| `::: {.pathway}` | a row of steps (see `research/evolution.qmd`) |

## Credits

Typeface: Schibsted Grotesk (SIL Open Font License, `fonts/OFL.txt`). Icons: Simple Icons (CC0) and Bootstrap Icons (MIT). The browser tab icon is an original drawing after Photo 51, the X-ray image of DNA by Rosalind Franklin and Raymond Gosling (King's College London, 1952).
