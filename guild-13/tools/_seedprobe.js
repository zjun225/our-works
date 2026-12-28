(async () => {
  const sleep = (ms) => new Promise(r => setTimeout(r, ms));
  const out = { log: [] };
  const vis = (e) => e && e.offsetParent;
  const byText = (t) =>
    [...document.querySelectorAll('button,div,span,label,a')]
      .filter(e => vis(e) && (e.innerText || '').trim() === t)
      .sort((a, b) => a.childElementCount - b.childElementCount)[0];

  out.hashBefore = location.hash;

  // 生成页：列出所有输入框与按钮，找种子
  byText('生成')?.click(); await sleep(700);
  out.inputs = [...document.querySelectorAll('input')].filter(vis).map(i => ({
    type: i.type, value: i.value, ph: i.placeholder, cls: (i.className || '').slice(0, 24)
  }));

  // 随机按钮（名字旁边那个）
  const rnd = byText('随机');
  out.rndFound = !!rnd;
  if (rnd) { rnd.click(); out.log.push('随机✓'); }
  await sleep(3500);
  out.hashAfterRandom = location.hash;
  out.titleAfter = document.title;

  // 统计页看名字/人口是否变了
  byText('统计')?.click(); await sleep(800);
  const aside = [...document.querySelectorAll('aside,div')]
    .filter(e => vis(e) && e.offsetWidth > 200 && e.offsetWidth < 460 && e.offsetHeight > 300)
    .sort((a, b) => b.offsetHeight - a.offsetHeight)[0];
  out.stats = (aside?.innerText || '').slice(0, 160);

  return JSON.stringify(out);
})()
