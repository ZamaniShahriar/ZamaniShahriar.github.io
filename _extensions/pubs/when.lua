-- In the CV PDF, give [2019 – 2023]{.when} its own right-hand column, so long
-- titles wrap instead of running into the date.
-- On the website the same span is placed by styles/site.scss.
local function raw(s) return pandoc.RawInline("typst", s) end

function Para(el)
  if not quarto.doc.is_format("typst") then return nil end
  local date
  local body = pandoc.Inlines{}
  for _, x in ipairs(el.content) do
    if x.t == "Span" and x.classes:includes("when") then date = x.content else body:insert(x) end
  end
  if not date then return nil end
  local out = pandoc.Inlines{ raw("#grid(columns: (1fr, auto), column-gutter: 1.5em)[") }
  out:extend(body)
  out:insert(raw("]["))
  out:extend(date)
  out:insert(raw("]"))
  return pandoc.Para(out)
end
