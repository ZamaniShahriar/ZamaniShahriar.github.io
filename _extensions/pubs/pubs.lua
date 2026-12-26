-- {{< pubs >}}                 all papers, grouped by year
-- {{< pubs selected=true >}}   only papers marked `selected: true`
-- {{< pubs style=cv >}}        compact numbered list (CV page and PDF)
-- Papers come from data/publications.yml.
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

local function full(p)
  local url = "https://doi.org/" .. field(p, "doi")
  local meta = pandoc.Inlines{ pandoc.Emph{ pandoc.Str(field(p, "journal")) },
    pandoc.Str(" " .. field(p, "year") .. "; " .. field(p, "details")) }
  if p.pmc then
    meta:insert(pandoc.Span({ pandoc.Link("Free full text",
      "https://pmc.ncbi.nlm.nih.gov/articles/" .. field(p, "pmc") .. "/") }, { class = "pub-free" }))
  end
  local blocks = pandoc.Blocks{
    pandoc.Div(pandoc.Para{ pandoc.Link(field(p, "title"), url) }, { class = "pub-title" }),
    pandoc.Div(pandoc.Para(authors(field(p, "authors"))), { class = "pub-authors" }),
    pandoc.Div(pandoc.Para(meta), { class = "pub-meta" }) }
  if p.note then
    blocks:insert(pandoc.Div(pandoc.Para{ pandoc.Str(field(p, "note")) }, { class = "pub-note" }))
  end
  return pandoc.Div(blocks, { class = "pub" })
end

local function compact(p)
  local i = authors(field(p, "authors"))
  i:insert(pandoc.Str(". "))
  i:insert(pandoc.Link(field(p, "title"), "https://doi.org/" .. field(p, "doi")))
  i:insert(pandoc.Str(". "))
  i:insert(pandoc.Emph{ pandoc.Str(field(p, "journal")) })
  i:insert(pandoc.Str(". " .. field(p, "year") .. "; " .. field(p, "details") .. "."))
  if p.note then i:insert(pandoc.Str(" (" .. field(p, "note") .. ")")) end
  return pandoc.Blocks{ pandoc.Para(i) }
end

return {
  ["pubs"] = function(args, kwargs, meta)
    local all = meta.publications
    if not all then error("data/publications.yml was not loaded") end
    if str(kwargs["style"] or "") == "cv" then
      local items = {}
      for _, p in ipairs(all) do table.insert(items, compact(p)) end
      return pandoc.Blocks{ pandoc.OrderedList(items) }
    end
    local out = pandoc.Blocks{}
    if str(kwargs["selected"] or "") == "true" then
      for _, p in ipairs(all) do if p.selected then out:insert(full(p)) end end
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
    for _, g in ipairs(groups) do
      out:insert(pandoc.Div({ pandoc.Header(2, g.year, { id = "y" .. g.year }),
        pandoc.Div(g.papers, { class = "pub-list" }) }, { class = "pub-year" }))
    end
    return out
  end
}
