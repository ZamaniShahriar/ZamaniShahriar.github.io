-- Uses each page's subtitle as its description in search results.
-- To write a different one, add `description-meta: "..."` at the top of the page.
function Meta(meta)
  if quarto.doc.is_format("html") and not meta["description-meta"] and meta.subtitle then
    meta["description-meta"] = pandoc.MetaString(pandoc.utils.stringify(meta.subtitle))
    return meta
  end
end
