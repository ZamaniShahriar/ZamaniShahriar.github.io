```{=html}
<div class="chart risk">
  <div class="risk-sliders">
    <label>Risk without the exposure: <output data-out="risk">5%</output><input type="range" data-in="risk" min="1" max="40" value="5"></label>
    <label>Odds ratio: <output data-out="ratio">2.5</output><input type="range" data-in="ratio" min="0.2" max="10" step="0.1" value="2.5"></label>
  </div>
  <div class="risk-dots">
    <div><p data-text="without"></p><div class="dots" data-dots="without" aria-hidden="true"></div></div>
    <div><p data-text="with"></p><div class="dots" data-dots="with" aria-hidden="true"></div></div>
  </div>
  <noscript>This tool needs JavaScript. With a risk of 5% and an odds ratio of 2.5, the risk becomes about 12%.</noscript>
</div>
<script>
document.querySelectorAll('.risk').forEach(tool => {
  const get = s => tool.querySelector(s), risk = get('[data-in=risk]'), ratio = get('[data-in=ratio]');
  tool.querySelectorAll('.dots').forEach(d => d.innerHTML = '<i></i>'.repeat(100));
  const draw = () => {
    const p = risk.value / 100, r = +ratio.value, q = r * p / (1 - p + r * p);
    get('[data-out=risk]').textContent = risk.value + '%';
    get('[data-out=ratio]').textContent = r.toFixed(1);
    for (const [key, value, label] of [['without', p, 'Without the exposure'], ['with', q, 'With the exposure']]) {
      const n = Math.round(value * 100);
      get(`[data-text=${key}]`).innerHTML = `${label}: <b>${n || 'fewer than 1'} in 100</b>`;
      get(`[data-dots=${key}]`).querySelectorAll('i').forEach((dot, i) => dot.classList.toggle('on', i < n));
    }
  };
  risk.oninput = ratio.oninput = draw;
  draw();
});
</script>
```
