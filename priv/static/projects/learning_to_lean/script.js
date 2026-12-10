(() => {
  const title = document.querySelector('.hero h1');
  const firstLine = title.querySelector('.title-line');
  const fittedLine = title.querySelector('.title-line-fit');
  function fitTitle() {
    // Keep the letterforms intact; only adjust tracking to match line widths.
    fittedLine.style.letterSpacing = getComputedStyle(firstLine).letterSpacing;
    const targetWidth = firstLine.getBoundingClientRect().width;
    const characters = [...fittedLine.textContent].length;
    for (let pass = 0; pass < 3; pass++) {
      const difference = targetWidth - fittedLine.getBoundingClientRect().width;
      if (Math.abs(difference) < 0.05) break;
      const spacing = parseFloat(getComputedStyle(fittedLine).letterSpacing) || 0;
      fittedLine.style.letterSpacing = `${spacing + difference / characters}px`;
    }
  }
  function fitDetailImages() {
    document.querySelectorAll('.pixel-viewport').forEach(viewport => {
      if (!viewport.clientWidth) return;
      const images = [...viewport.querySelectorAll('img')];
      const nativeWidth = images.reduce((sum, img) => sum + Number(img.getAttribute('width')), 0);
      const panels = viewport.querySelector('.split-panels');
      const gap = panels ? parseFloat(getComputedStyle(panels).columnGap) || 0 : 0;
      const available = viewport.clientWidth - gap * Math.max(0, images.length - 1);
      // Never resample to a fractional size. Narrow screens scroll at 1×.
      const maxScale = Number(viewport.dataset.maxScale) || 2;
      const scale = Math.max(1, Math.min(maxScale, Math.floor(available / nativeWidth)));
      viewport.style.setProperty('--integer-scale', scale);
      viewport.dataset.overflow = String(nativeWidth * scale + gap * Math.max(0, images.length - 1) > viewport.clientWidth);
    });
  }
  fitTitle();
  window.addEventListener('resize', fitTitle);
  window.addEventListener('resize', fitDetailImages);
  if (document.fonts) {
    document.fonts.ready.then(fitTitle);
    document.fonts.addEventListener('loadingdone', fitTitle);
  }
  const buttons = [...document.querySelectorAll('[data-set-lang]')];
  function setLanguage(lang) {
    if (!['ja', 'en'].includes(lang)) return;
    document.documentElement.lang = lang;
    document.querySelectorAll('[data-lang]').forEach(el => { el.hidden = el.dataset.lang !== lang; });
    buttons.forEach(button => button.setAttribute('aria-pressed', String(button.dataset.setLang === lang)));
    document.title = 'Learning to Lean on Many Minds';
    fitDetailImages();
    try { localStorage.setItem('learning-to-lean-language', lang); } catch (_) {}
    const hash = location.hash;
    if (hash) {
      const target = document.getElementById(hash.slice(1).replace(/^(ja|en)-/, `${lang}-`));
      if (target) {
        history.replaceState(null, '', `#${target.id}`);
        target.scrollIntoView({ behavior: 'instant' });
      }
    }
  }
  buttons.forEach(button => button.addEventListener('click', () => setLanguage(button.dataset.setLang)));
  let initial = 'ja';
  try { initial = localStorage.getItem('learning-to-lean-language') || initial; } catch (_) {}
  if (/^#en-/.test(location.hash)) initial = 'en';
  if (/^#ja-/.test(location.hash)) initial = 'ja';
  setLanguage(initial);
})();
