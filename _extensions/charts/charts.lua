-- {{< chart NAME >}} draws a chart from data/charts.yml as plain HTML and CSS.
-- The keys in the data decide the kind of chart:
--   rows with est, lo, hi    estimates with confidence intervals, on a log scale
--   before, after            two shares for each row, 0 to 100%
--   series                   lines over time
-- Colors and layout are in styles/charts.scss.
local str = pandoc.utils.stringify

local function esc(x)
  return (str(x):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end
local function num(x) return tonumber(str(x)) or error("Not a number in data/charts.yml: " .. str(x)) end
local function pc(x) return string.format("%.2f%%", x) end

local function frame(d, name, body)
  return string.format([[<figure class="chart" data-chart="%s"><figcaption><strong>%s</strong><span>%s</span></figcaption>
%s
<p class="chart-note">%s Source: <a href="https://doi.org/%s">%s</a>.</p></figure>]],
    name, esc(d.title), esc(d.subtitle), body, esc(d.note), esc(d.doi), esc(d.source))
end

local function row(label, plot, value)
  return string.format([[<div class="chart-row" role="row"><span class="chart-label" role="rowheader">%s</span>]]
    .. [[<span class="chart-plot" aria-hidden="true">%s</span><span class="chart-value" role="cell">%s</span></div>]], label, plot, value)
end

local function axis(class, plot)
  return string.format([[<div class="chart-row %s" aria-hidden="true"><span class="chart-label"></span>]]
    .. [[<span class="chart-plot">%s</span><span class="chart-value"></span></div>]], class, plot)
end

local function forest(d)
  local lo, hi = math.log(num(d.min)), math.log(num(d.max))
  local function x(v) return 100 * (math.log(v) - lo) / (hi - lo) end
  local f = "%." .. (d.digits and str(d.digits) or "1") .. "f"
  local out = {}
  for _, r in ipairs(d.rows) do
    local e, a, b = num(r.est), num(r.lo), num(r.hi)
    table.insert(out, row(esc(r.label),
      string.format([[<i class="ref" style="left:%s"></i><i class="ci" style="left:%s;width:%s"></i><i class="dot" style="left:%s"></i>]],
        pc(x(1)), pc(x(a)), pc(x(b) - x(a)), pc(x(e))),
      string.format("<b>" .. f .. "</b> (" .. f .. " to " .. f .. ")", e, a, b)))
  end
  local ticks = {}
  for _, t in ipairs(d.ticks) do
    table.insert(ticks, string.format([[<em style="left:%s">%s</em>]], pc(x(num(t))), str(t)))
  end
  table.insert(out, axis("chart-axis", table.concat(ticks)))
  table.insert(out, axis("chart-ends", string.format("<span>← %s</span><span>%s →</span>", esc(d.low_label), esc(d.high_label))))
  return string.format([[<div class="chart-rows" role="table" aria-label="%s">%s</div>]], esc(d.title), table.concat(out, "\n"))
end

local function compare(d)
  local out = {}
  for _, r in ipairs(d.rows) do
    local a, b = num(r.before), num(r.after)
    table.insert(out, row(esc(r.label),
      string.format([[<i class="ci soft" style="left:%s;width:%s"></i><i class="dot muted" style="left:%s"></i><i class="dot" style="left:%s"></i>]],
        pc(a), pc(b - a), pc(a), pc(b)),
      string.format("%.1f%% → <b>%.1f%%</b>", a, b)))
  end
  local ticks = {}
  for t = 0, 100, 25 do table.insert(ticks, string.format([[<em style="left:%d%%">%d%%</em>]], t, t)) end
  table.insert(out, axis("chart-axis", table.concat(ticks)))
  return string.format([[<p class="chart-legend"><span><i class="muted"></i>%s</span><span><i></i>%s</span></p>
<div class="chart-rows" role="table" aria-label="%s">%s</div>]], esc(d.before), esc(d.after), esc(d.title), table.concat(out, "\n"))
end

local function trend(d)
  local n, max = #d.x - 1, num(d.max)
  local legend, grid, lines, points, xs, head, rows = {}, {}, {}, {}, {}, {}, {}
  for _, t in ipairs(d.ticks) do
    table.insert(grid, string.format([[<i class="grid" style="bottom:%s"><em>%s%%</em></i>]], pc(100 * num(t) / max), str(t)))
  end
  for _, s in ipairs(d.series) do
    local tone, name, pts = str(s.tone), esc(s.name), {}
    table.insert(legend, string.format([[<span><i class="%s"></i>%s</span>]], tone, name))
    table.insert(head, "<th>" .. name .. "</th>")
    for i, v in ipairs(s.values) do
      local left, y = 100 * (i - 1) / n, 100 * num(v) / max
      table.insert(pts, string.format("%.2f,%.2f", left, 100 - y))
      table.insert(points, string.format([[<span class="point %s" tabindex="0" role="img" style="left:%s;bottom:%s" aria-label="%s, born %s: %.1f%%"><b>%s: %.1f%%</b></span>]],
        tone, pc(left), pc(y), name, esc(d.x[i]), num(v), esc(d.x[i]), num(v)))
    end
    table.insert(lines, string.format([[<polyline class="%s" points="%s"/>]], tone, table.concat(pts, " ")))
  end
  for i, x in ipairs(d.x) do
    table.insert(xs, string.format([[<span style="left:%s">%s</span>]], pc(100 * (i - 1) / n), esc(x)))
    local cells = {}
    for _, s in ipairs(d.series) do table.insert(cells, string.format("<td>%.1f%%</td>", num(s.values[i]))) end
    table.insert(rows, "<tr><td>" .. esc(x) .. "</td>" .. table.concat(cells) .. "</tr>")
  end
  return string.format([[<p class="chart-legend">%s</p>
<div class="trend"><div class="trend-plot">%s<svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">%s</svg>%s</div><div class="trend-x" aria-hidden="true">%s</div></div>
<details class="chart-table"><summary>Show the numbers</summary><table data-quarto-disable-processing="true"><thead><tr><th>Born</th>%s</tr></thead><tbody>%s</tbody></table></details>]],
    table.concat(legend), table.concat(grid), table.concat(lines), table.concat(points), table.concat(xs), table.concat(head), table.concat(rows))
end

return {
  ["chart"] = function(args, _, meta)
    local name = str(args[1] or "")
    local d = meta.charts and meta.charts[name]
    if not d then error('No chart called "' .. name .. '" in data/charts.yml') end
    return pandoc.RawBlock("html", frame(d, name, d.series and trend(d) or d.before and compare(d) or forest(d)))
  end
}
