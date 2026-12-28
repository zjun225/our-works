(async () => {
  const sleep = (ms) => new Promise(r => setTimeout(r, ms));
  const log = [];
  const vis = (e) => e && e.offsetParent;
  const byText = (t) =>
    [...document.querySelectorAll('button,div,span,label,a')]
      .filter(e => vis(e) && (e.innerText || '').trim() === t)
      .sort((a, b) => a.childElementCount - b.childElementCount)[0];
  const click = (t) => { const el = byText(t); if (el) { el.click(); log.push(t); return el; } log.push(t + '✗'); return null; };

  click('外观'); await sleep(900);
  click('奇幻羊皮'); await sleep(1800);

  // 关掉：注记（地名）、等高线、经纬网、图饰——只要地形
  for (const t of ['注记', '等高线', '经纬网', '图饰']) {
    const el = byText(t);
    if (!el) { log.push(t + '?'); continue; }
    const wrap = el.closest('label') || el.parentElement;
    const cb = wrap?.querySelector('input[type=checkbox]');
    const on = (cb && cb.checked) || /on|active|checked/i.test(wrap?.className || '') ||
               /on|active|checked/i.test(el.className || '');
    if (on) { el.click(); log.push(t + '→关'); } else log.push(t + '已关');
    await sleep(350);
  }

  // 等「正在塑造世界」消失（最多 70 秒）
  const t0 = Date.now();
  while (Date.now() - t0 < 70000) {
    const busy = [...document.querySelectorAll('div,span')]
      .some(e => vis(e) && /正在塑造世界|塑造世界/.test((e.innerText || '').slice(0, 40)));
    if (!busy) break;
    await sleep(1000);
  }
  log.push('等待=' + Math.round((Date.now() - t0) / 1000) + 's');
  await sleep(2500);
  return JSON.stringify({ log });
})()
