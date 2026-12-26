-- In the CV PDF, push [2019 – 2023]{.when} to the right margin.
-- On the website the same span is placed by styles/site.scss.
function Span(el)
  if el.classes:includes("when") and quarto.doc.is_format("typst") then
    el.content:insert(1, pandoc.RawInline("typst", "#h(1fr)"))
    return el.content
  end
end
