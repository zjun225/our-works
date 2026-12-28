(async () => {
  const sleep = (ms) => new Promise(r => setTimeout(r, ms));
  const log = [];
  const vis = (e) => e && e.offsetParent;
  const byText = (t) =>
    [...document.querySelectorAll('button,div,span,label,a')]
      .filter(e => vis(e) && (e.innerText || '').trim() === t)
      .sort((a, b) => a.childElementCount - b.childElementCount)[0];
  const click = (t) => { const el = byText(t); if (el) { el.click(); log.push(t + '✓'); return el; } log.push(t + '✗'); return null; };

  // 1) 生成页：城防「无」
  click('生成'); await sleep(800);
  const wu = click('无'); await sleep(400);
  log.push('城防class=' + (wu ? wu.className : '?'));

  // 2) 按新参数生成（让无城墙生效）
  click('按新参数生成'); await sleep(4000);

  // 3) 地图视图
  click('地图'); await sleep(1200);

  // 4) 绘图风格：先关注记，再选羊皮纸
  click('绘图风格'); await sleep(700);
  const ann = byText('注记');
  if (ann) { ann.click(); log.push('注记已切换'); }
  await sleep(900);
  click('羊皮纸'); await sleep(2200);

  // 5) 最终状态
  const onBtns = ['羊皮纸', '彩绘', '版画', '蓝图', '切绘图', '图底铜版', '方志舆图', '测绘图']
    .map(t => { const el = byText(t); return t + (el && /on/.test(el.className) ? '=ON' : ''); })
    .filter(s => s.endsWith('ON'));
  return JSON.stringify({ log, onBtns });
})()
