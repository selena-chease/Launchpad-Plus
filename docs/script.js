(() => {
  document.documentElement.classList.add('js');
  const $$ = (s, root = document) => [...root.querySelectorAll(s)];
  const still = matchMedia('(prefers-reduced-motion: reduce)');

  // Header turns solid once scrolled; the hero window settles flat.
  const header = document.querySelector('header'), stage = document.querySelector('.stage3d');
  const onScroll = () => {
    header.classList.toggle('solid', scrollY > 20);
    const left = Math.max(0, Math.min(1, stage.getBoundingClientRect().top / innerHeight));
    stage.style.setProperty('--tilt', still.matches ? '0deg' : (left * 14).toFixed(2) + 'deg');
  };
  addEventListener('scroll', onScroll, { passive: true });
  addEventListener('resize', onScroll);
  onScroll();

  // Tour: copy each step's image into the pinned window and follow the scroll.
  const steps = $$('.step'), pin = document.querySelector('.pin');
  const frames = steps.map(step => {
    const img = step.querySelector('img').cloneNode();
    img.alt = '';
    pin.append(img);
    return img;
  });
  const show = i => steps.forEach((step, n) => {
    step.classList.toggle('on', n === i);
    frames[n].classList.toggle('on', n === i);
  });
  show(0);
  const watch = new IntersectionObserver(
    entries => entries.forEach(e => e.isIntersecting && show(steps.indexOf(e.target))),
    { rootMargin: '-50% 0px -50% 0px' });
  steps.forEach(step => watch.observe(step));

  // Tabs, with arrow-key support.
  $$('[data-tabs]').forEach(group => {
    const tabs = $$('[role="tab"]', group);
    const select = i => tabs.forEach((tab, n) => {
      tab.setAttribute('aria-selected', n === i);
      tab.tabIndex = n === i ? 0 : -1;
      document.getElementById(tab.getAttribute('aria-controls')).hidden = n !== i;
    });
    tabs.forEach((tab, i) => {
      tab.addEventListener('click', () => select(i));
      tab.addEventListener('keydown', e => {
        const move = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key];
        if (!move) return;
        e.preventDefault();
        const next = (i + move + tabs.length) % tabs.length;
        select(next);
        tabs[next].focus();
      });
    });
    group.querySelector('[role="tablist"]').hidden = false;
    select(0);
  });

  const copy = document.getElementById('copy');
  copy.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(document.getElementById('cmd').textContent);
      copy.textContent = 'Copied';
    } catch {
      copy.textContent = 'Select and copy';
    }
    setTimeout(() => copy.textContent = 'Copy', 2000);
  });
})();
