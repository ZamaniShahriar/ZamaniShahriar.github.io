-- {{< pubs >}}                 all papers by year, with filter buttons
-- {{< pubs selected=true >}}   only papers marked `selected: true`
-- {{< pubs area=evolution >}}  short list for one research area
-- {{< pubs style=cv >}}        compact numbered list (CV page and PDF)
-- {{< areas >}}                the research area cards (level=2 when no heading comes before them)
-- Papers and research areas come from data/publications.yml.
local str = pandoc.utils.stringify

local function authors(s)
  local out = pandoc.Inlines{}
  local a, b = s:find("Zamani SA", 1, true)
  if not a then return pandoc.Inlines{ pandoc.Str(s) } end
  out:insert(pandoc.Str(s:sub(1, a - 1)))
  out:insert(pandoc.Strong{ pandoc.Str(s:sub(a, b)) })
  out:insert(pandoc.Str(s:sub(b + 1)))
  return out
end

local function field(p, k) return p[k] and str(p[k]) or nil end
local function doi(p) return "https://doi.org/" .. field(p, "doi") end
local function para(class, inlines) return pandoc.Div(pandoc.Para(inlines), { class = class }) end

-- One paper. The title links to its summary page, or to the journal if it has none.
local function full(p, short)
  local meta = pandoc.Inlines{ pandoc.Emph{ pandoc.Str(field(p, "journal")) },
    pandoc.Space(), pandoc.Span(field(p, "year") .. "; " .. field(p, "details"), { class = "pages" }),
    pandoc.Space(), pandoc.Span(pandoc.Link("Journal page", doi(p)), { class = "pub-link" }) } -- the spaces let the line wrap
  if p.pmc then
    meta:insert(pandoc.Space())
    meta:insert(pandoc.Span(pandoc.Link("Free full text",
      "https://pmc.ncbi.nlm.nih.gov/articles/" .. field(p, "pmc") .. "/"), { class = "pub-link" }))
  end
  local page = p.page and "/publications/" .. field(p, "page") .. ".qmd" or doi(p)
  local blocks = pandoc.Blocks{ para("pub-title", pandoc.Link(field(p, "title"), page)) }
  if p.summary and not short then blocks:insert(para("pub-summary", field(p, "summary"))) end
  if not short then blocks:insert(para("pub-authors", authors(field(p, "authors")))) end
  blocks:insert(para("pub-meta", meta))
  if p.note then blocks:insert(para("pub-note", field(p, "note"))) end
  return pandoc.Div(blocks, { class = "pub", ["data-area"] = field(p, "area") })
end

local function compact(p)
  local i = authors(field(p, "authors"))
  i:insert(pandoc.Str(". "))
  i:insert(pandoc.Link(field(p, "title"), doi(p)))
  i:insert(pandoc.Str(". "))
  i:insert(pandoc.Emph{ pandoc.Str(field(p, "journal")) })
  i:insert(pandoc.Str(". " .. field(p, "year") .. "; " .. field(p, "details") .. "."))
  if p.note then i:insert(pandoc.Str(" (" .. field(p, "note") .. ")")) end
  return pandoc.Blocks{ pandoc.Para(i) }
end

local function filter_buttons(areas, papers)
  local used = {}
  for _, p in ipairs(papers) do used[field(p, "area")] = true end
  local b = { '<button type="button" aria-pressed="true" data-area="">All</button>' }
  for _, a in ipairs(areas) do
    if used[str(a.key)] then
      table.insert(b, string.format('<button type="button" aria-pressed="false" data-area="%s">%s</button>', str(a.key), str(a.name)))
    end
  end
  return pandoc.RawBlock("html", '<div class="pub-filter" role="group" aria-label="Filter by research area">' .. table.concat(b) .. "</div>")
end

return {
  ["areas"] = function(_, kwargs, meta)
    local level = tonumber(str(kwargs.level or "")) or 3
    local cards, minor = pandoc.Blocks{}, pandoc.Blocks{}
    for _, a in ipairs(meta["research-areas"]) do
      local link = pandoc.Link(str(a.name), str(a.page))
      if a.minor then
        minor:insert(para("area-minor", pandoc.Inlines{ link, pandoc.Str(": " .. str(a.question)) }))
      else
        cards:insert(pandoc.Div({ pandoc.Header(level, link), pandoc.Para(str(a.question)) }, { class = "area" }))
      end
    end
    local out = pandoc.Blocks{ pandoc.Div(cards, { class = "areas" }) }
    out:extend(minor)
    return out
  end,

  ["pubs"] = function(_, kwargs, meta)
    local all = meta.publications
    if not all then error("data/publications.yml was not loaded") end
    local function opt(k) return str(kwargs[k] or "") end
    local out = pandoc.Blocks{}

    if opt("style") == "cv" then
      local items = {}
      for _, p in ipairs(all) do table.insert(items, compact(p)) end
      return pandoc.Blocks{ pandoc.OrderedList(items) }
    end
    if opt("selected") == "true" then
      for _, p in ipairs(all) do if p.selected then out:insert(full(p)) end end
      return out
    end
    if opt("area") ~= "" then
      for _, p in ipairs(all) do if field(p, "area") == opt("area") then out:insert(full(p, true)) end end
      if #out == 0 then error("No papers have area: " .. opt("area")) end
      return out
    end

    -- Collect each year's papers first, then build the groups
    local groups = {}
    for _, p in ipairs(all) do
      local last = groups[#groups]
      if not last or last.year ~= field(p, "year") then
        last = { year = field(p, "year"), papers = pandoc.Blocks{} }
        table.insert(groups, last)
      end
      last.papers:insert(full(p))
    end
    out:insert(filter_buttons(meta["research-areas"], all))
    for _, g in ipairs(groups) do
      out:insert(pandoc.Div({ pandoc.Header(2, g.year, { id = "y" .. g.year }),
        pandoc.Div(g.papers, { class = "pub-list" }) }, { class = "pub-year" }))
    end
    return out
  end
}
