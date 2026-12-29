```{=html}
<script>
document.querySelectorAll('.pub-filter button').forEach(button => button.addEventListener('click', () => {
  const area = button.dataset.area;
  document.querySelectorAll('.pub-filter button').forEach(b => b.setAttribute('aria-pressed', b === button));
  document.querySelectorAll('.pub').forEach(p => p.hidden = !!area && p.dataset.area !== area);
  document.querySelectorAll('.pub-year').forEach(y => y.hidden = !y.querySelector('.pub:not([hidden])'));
}));
</script>
```
