-- For pages in publications/. Finds the paper whose `page:` in data/publications.yml
-- matches the file name, then adds its summary, journal, links and citation.
local str = pandoc.utils.stringify

function Pandoc(doc)
  local slug = pandoc.path.split_extension(pandoc.path.filename(quarto.doc.input_file))
  local p, area
  for _, x in ipairs(doc.meta.publications) do if x.page and str(x.page) == slug then p = x end end
  if not p then error("No paper in data/publications.yml has page: " .. slug) end
  for _, a in ipairs(doc.meta["research-areas"]) do if str(a.key) == str(p.area) then area = a end end
  if not area then error("Unknown area for " .. slug .. ": " .. str(p.area)) end

  local url = "https://doi.org/" .. str(p.doi)
  doc.meta.subtitle = pandoc.MetaInlines{ pandoc.Str(str(p.summary)) }
  doc.meta["description-meta"] = doc.meta["description-meta"] or pandoc.MetaString(str(p.summary)) -- for search engines

  local info = pandoc.Inlines{ pandoc.Emph{ pandoc.Str(str(p.journal)) }, pandoc.Str(", " .. str(p.month) .. " " .. str(p.year)) }
  if p.note then info:extend{ pandoc.LineBreak(), pandoc.Str(str(p.note)) } end
  local links = pandoc.Inlines{ pandoc.Link("Read at the journal", url) }
  if p.pmc then links:insert(pandoc.Link("Free full text", "https://pmc.ncbi.nlm.nih.gov/articles/" .. str(p.pmc) .. "/")) end
  local top = pandoc.Blocks{ pandoc.Div({ pandoc.Para(info), pandoc.Div(pandoc.Para(links), { class = "buttons" }) }, { class = "paper-info" }) }

  local names = pandoc.Inlines{}
  for i, a in ipairs(doc.meta["author-list"]) do
    if i > 1 then names:insert(pandoc.Str(", ")) end
    local name = pandoc.Str(str(a))
    names:insert(str(a):find("Zamani") and pandoc.Strong{ name } or name)
  end
  local cite = pandoc.Blocks{
    pandoc.Header(2, "Authors", { id = "authors" }), pandoc.Para(names),
    pandoc.Header(2, "Cite this paper", { id = "cite" }),
    pandoc.Para{ pandoc.Str(str(p.authors) .. ". " .. str(p.title) .. ". "), pandoc.Emph{ pandoc.Str(str(p.journal)) },
      pandoc.Str(". "), pandoc.Span(str(p.year) .. "; " .. str(p.details) .. ".", { class = "pages" }), pandoc.Space(), pandoc.Link("doi:" .. str(p.doi), url) },
    pandoc.Para{ pandoc.Str("Research area: "), pandoc.Link(str(area.name), str(area.page)), pandoc.Str(". See also "),
      pandoc.Link("all publications", "/publications.qmd"), pandoc.Str(".") } }

  top:extend(doc.blocks)
  top:insert(pandoc.Div(cite, { class = "paper-cite" }))
  doc.blocks = top
  return doc
end
