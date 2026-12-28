/* ============ 引擎 ============ */
const $ = s => document.querySelector(s);
let SEED = 0;
function mulberry32(a){ return function(){ a |= 0; a = a + 0x6D2B79F5 | 0;
  let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
  return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
let RNG = Math.random;
function seedRand(n){ if (!n) return; SEED = n; RNG = mulberry32(n); }
const d = n => 1 + Math.floor(RNG() * n);
const pick = a => a[Math.floor(Math.random() * a.length)];
const mod = v => Math.floor((v - 10) / 2);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

let S = null;
const SAVE_VERSION = 3;   // 改数据结构时 +1，读档会提示不兼容

function newState(){
  return {
    name:"未命名的拾灰人", job:"拾灰人",
    attrs:{str:10,dex:10,con:10,int:10,wis:10,cha:10},
    hp:9, hpMax:9, ep:6, epMax:6,
    mem:[], at:"seran", turn:1, weather:5,
    lamp:3, oil:2, salt:1, seed:0, people:12, morale:5,
    visited:["seran"], rel:{}, met:[],
    flags:{}, log:[], combat:null, over:null, bloodUsed:0,
    bg:"瑟兰长大", talents:[], bonus:{hp:0, ep:0, oil:0, ash:0, atk:0}, hardUsed:false,
    vows:[], scenesDone:[], scene:null, companions:[],
    clocks:{ gap:{v:0,max:6}, ledger:{v:0,max:4}, chase:{v:0,max:4}, faceless:{v:0,max:3}, lamp:{v:0,max:6} }
  };
}

/* ---- 通用 ---- */
function hasTalent(n){ return S && S.talents.includes(n); }
function log(t, cls){
  S.log.unshift({t, cls:cls||""});
  if (S.log.length > 80) S.log.pop();
  renderLog();
}
const CLOCK_META = {
  gap:{n:"缺口", full:"灰灾来了：这一夜，北境的灰推进了一整天。"},
  ledger:{n:"账房的账", full:"账房批了字：瑟兰的配额停了，人也撤了。"},
  chase:{n:"追兵", full:"追兵追上来了。"},
  faceless:{n:"无面商人", full:"无面商人收走了他要的东西。"},
  lamp:{n:"第七盏灯", full:"第七盏灯灭了。瑟兰归灰。"}
};

function advanceClock(key, n){
  const c = S.clocks[key];
  if (!c) return;
  c.v = Math.min(c.max, c.v + (n || 1));
  log(`〔${CLOCK_META[key].n}〕${c.v}/${c.max}`, c.v >= c.max ? "bad" : "warn");
  if (c.v >= c.max) fireClock(key);
}

function fireClock(key){
  if (key === "gap"){
    if (S.flags.grayDisaster) return;
    S.flags.grayDisaster = true;
    Object.values(PLACES).forEach(p => p.danger = Math.min(6, p.danger + 1));
    log(CLOCK_META.gap.full + "全图危险度 +1。", "bad");
  } else if (key === "ledger"){
    if (S.flags.quotaCut) return;
    S.flags.quotaCut = true;
    S.people = Math.max(1, S.people - 2);
    S.morale = clamp(S.morale - 1, 0, 10);
    log(CLOCK_META.ledger.full + "人口 −2，人心 −1。", "bad");
  } else if (key === "chase"){
    log(CLOCK_META.chase.full, "bad");
    S.clocks.chase.v = 0;
    startCombat(MONSTERS.find(m => m.name === "灯卫") || MONSTERS[0]);
  } else if (key === "faceless"){
    S.flags.facelessOwns = true;
    log(CLOCK_META.faceless.full + "他看了你一眼，像在确认一件货。", "bad");
  } else if (key === "lamp"){
    log(CLOCK_META.lamp.full, "bad");
    ending("无灯的活法");
  }
  render();
}

function breakVow(name){
  if (!(S.vows || []).includes(name)) return;
  S.vows = S.vows.filter(v => v !== name);
  const v = VOWS.find(x => x.n === name);
  S.flags["breached_" + name] = true;
  log(`你违背了誓言「${name}」：${v ? v.breach : "代价照算"}。`, "bad");
  render();
}

function vowMenu(){
  const box = $("#acts");
  box.innerHTML = "";
  const taken = S.vows || [];
  if (taken.length) log(`你已立誓：${taken.join("；")}`, "warn");
  const free = VOWS.filter(v => !taken.includes(v.n));
  if (!free.length) log("你已经把能立的誓都立了。", "");
  free.forEach(v => {
    box.appendChild(actBtn(v.n, () => {
      S.vows.push(v.n);
      log(`你立了誓：「${v.n}」——${v.d}。`, "good");
      log(`违背的后果：${v.breach}。`, "warn");
      render();
    }, v.d));
  });
  box.appendChild(actBtn("返回", () => render(), ""));
}

function applyEffect(e){
  if (!e) return;
  if (e.flag) S.flags[e.flag] = true;
  if (e.flagOff) delete S.flags[e.flagOff];
  ["hp","ep","oil","salt","people","morale","lamp"].forEach(k => {
    if (typeof e[k] === "number"){
      if (k === "hp"){ S.hp = clamp(S.hp + e[k], 0, S.hpMax); }
      else if (k === "ep"){ S.ep = clamp(S.ep + e[k], 0, S.epMax); }
      else { S[k] = Math.max(0, (S[k] || 0) + e[k]); }
    }
  });
  if (e.mem){
    // 扣记忆：从后往前划掉还完好的
    let n = Math.abs(e.mem);
    for (let i = S.mem.length - 1; i >= 0 && n > 0; i--){
      if (S.mem[i].state === "ok"){ S.mem[i].state = "gone"; n--;
        log(`「${S.mem[i].t}」被划掉了。`, "bad"); }
    }
  }
  if (e.rel) Object.entries(e.rel).forEach(([n, v]) => {
    S.rel[n] = { 好: v[0], 警: v[1], 敬: v[2], 奇: v[3] };
    if (!S.met.includes(n)) S.met.push(n);
  });
  if (e.clock) Object.entries(e.clock).forEach(([k, v]) => advanceClock(k, v));
}

function runScene(id){
  const sc = STORY[id];
  if (!sc) return;
  S.scene = id;
  const sb = $("#sceneBox");
  if (sb){
    sb.classList.add("on");
    sb.innerHTML = `<h3>${sc.title}</h3>` + (sc.lines || []).map(l => `<p>${l}</p>`).join("");
    sb.scrollTop = 0;
  }
  const box = $("#acts");
  box.innerHTML = "";
  (sc.choices || []).forEach((c, i) => {
    box.appendChild(actBtn(c.t, () => chooseScene(id, i), c.hint || ""));
  });
  box.appendChild(actBtn("先放一放", () => { S.scene = null; render(); }, "之后还能回来"));
}

function chooseScene(id, i){
  const sc = STORY[id];
  const c = sc.choices[i];
  applyEffect(c.do);
  if (!S.scenesDone.includes(id)) S.scenesDone.push(id);
  log(`你选了：${c.t}`, "warn");
  S.scene = null;
  const sb2 = $("#sceneBox");
  if (sb2){ sb2.classList.remove("on"); sb2.innerHTML = ""; }
  if (c.next && STORY[c.next]){ runScene(c.next); return; }
  render();
  tick();
}

function maybeScene(){
  if (S.combat || S.over || S.scene) return false;
  const avail = scenesAt(S.at, S);
  if (!avail.length) return false;
  runScene(avail[0][0]);
  return true;
}

function companionAvailable(id){
  const c = COMPANIONS[id];
  if (!c) return false;
  if ((S.companions || []).includes(id)) return false;
  if (c.leaveFlag && S.flags[c.leaveFlag]) return false;
  return !!S.flags[c.joinFlag];
}

function joinCompanion(id){
  const c = COMPANIONS[id];
  if (!c || (S.companions || []).includes(id)) return;
  S.companions.push(id);
  if (c.joinedFlag) S.flags[c.joinedFlag] = true;
  log(`${c.name} 加入了。${c.desc}。`, "good");
  render();
}

function leaveCompanion(id, reason){
  const c = COMPANIONS[id];
  if (!c || !(S.companions || []).includes(id)) return;
  S.companions = S.companions.filter(x => x !== id);
  log(`${c.name} 走了。${reason || ""}`, "warn");
  render();
}

function renderLog(){
  const lines = S.log.slice(0, 22).reverse();
  $("#log").innerHTML = lines.map(x =>
    `<div class="${x.cls}">· ${x.t}</div>`).join("");
  const el = $("#log");
  el.scrollTop = el.scrollHeight;
}

function check(attrKey, dc, adj){
  const a = S.attrs[attrKey] || 10;
  const roller = d(20);
  const total = roller + mod(a) + (adj || 0);
  const ok = total >= dc;
  return {roller, total, ok, crit: roller === 20, fail: roller === 1, dc};
}
function showCheck(label, r){
  const tag = r.crit ? " 大成功" : r.fail ? " 大失败" : "";
  log(`${label}：d20=${r.roller}${mod(S.attrs.str)>=0?"":""} → ${r.total} vs DC${r.dc} ${r.ok?"成功":"失败"}${tag}`,
      r.ok ? "good" : "bad");
}

/* ---- 渲染 ---- */
function render(){
  if (!S) return;
  $("#cTurn").textContent = S.turn;
  $("#cWeather").textContent = WEATHERS[S.weather].n;
  $("#cLamp").textContent = S.lamp;
  $("#cHere").textContent = PLACES[S.at].name;
  const seedEl = $("#cSeed"); if (seedEl) seedEl.textContent = S.seed || "随机";
  renderMap();
  const p = PLACES[S.at];
  const pEl = $("#player");
  if (p.x != null && p.y != null){
    pEl.style.display = "";
    pEl.setAttribute("transform", `translate(${p.x},${p.y+22})`);
  } else {
    pEl.style.display = "none";
  }

  // 状态页
  const hpPct = clamp(S.hp / S.hpMax * 100, 0, 100);
  const epPct = clamp(S.ep / S.epMax * 100, 0, 100);
  const memLeft = S.mem.filter(m => m.state === "ok").length;
  $("#pane-st").innerHTML = `
    <h2>${S.name}</h2>
    <div class="kv"><span>职业</span><span>${S.job}</span></div>
    <div class="kv"><span>出身</span><span>${S.bg}</span></div>
    <div class="kv"><span>天赋</span><span>${(S.talents || []).join(" · ") || "—"}</span></div>
    <div class="kv"><span>誓言</span><span>${(S.vows || []).join("；") || "—"}</span></div>
    <div class="kv"><span>位置</span><span>${p.name}</span></div>
    <div class="kv"><span>HP</span><span>${S.hp}/${S.hpMax}</span></div>
    <div class="bar"><i style="width:${hpPct}%;background:${hpPct>50?'var(--green)':hpPct>25?'var(--gold)':'var(--red)'}"></i></div>
    <div class="kv"><span>精力</span><span>${S.ep}/${S.epMax}</span></div>
    <div class="bar"><i style="width:${epPct}%;background:var(--blue)"></i></div>
    <div class="kv"><span>可用记忆</span><span>${memLeft}/5</span></div>
    <div class="kv"><span>灯明度</span><span>${S.lamp}/10</span></div>
    <div class="kv"><span>灯油</span><span>${S.oil}</span></div>
    <div class="kv"><span>盐</span><span>${S.salt || 0}</span></div>
    ${ATTRS.map(([k,n]) => `<div class="kv"><span>${n}</span><span>${S.attrs[k]} (${mod(S.attrs[k])>=0?"+":""}${mod(S.attrs[k])})</span></div>`).join("")}
    <h2 style="margin-top:16px">进度钟</h2>
    ${Object.entries(S.clocks).map(([k,c]) => {
      const pct = Math.round(c.v / c.max * 100);
      const col = pct >= 80 ? "var(--red)" : pct >= 50 ? "var(--gold)" : "var(--blue)";
      return `<div class="kv"><span>${CLOCK_META[k].n}</span><span>${c.v}/${c.max}</span></div>
              <div class="bar"><i style="width:${pct}%;background:${col}"></i></div>`;
    }).join("")}
    <p style="margin-top:12px;color:var(--dim);font-size:12px">${p.desc}</p>
  `;

  // 记忆页
  $("#pane-mm").innerHTML = `<h2>记忆 · 五段</h2>` +
    S.mem.map((m,i) => {
      const cls = m.state === "gone" ? "gone" : m.state === "grey" ? "grey" : "";
      const tag = m.state === "gone" ? "（划掉——再也想不起来）" : m.state === "grey" ? "（发灰，长休可恢复）" : "";
      return `<div class="mem ${cls}">${["①","②","③","④","⑤"][i]} 「${m.t}」 ${tag}</div>`;
    }).join("") +
    `<p style="margin-top:12px;color:var(--dim);font-size:12px">施法会消耗记忆。划掉的，这一局再也想不起来。</p>`;

  // 人物页
  const met = Object.keys(S.rel);
  const comps = (S.companions || []).map(id => COMPANIONS[id]).filter(Boolean);
  $("#pane-pt").innerHTML = `<h2>同行 · ${comps.length}</h2>` +
    (comps.length ? comps.map(c => `<div style="margin-bottom:8px">
      <div class="kv"><span>${c.name}</span><span>${c.身份}</span></div>
      <div style="font-size:12px;color:var(--dim)">${c.skill}：${c.desc}</div>
    </div>`).join("") : `<p style="color:var(--dim)">还没有人跟你一起走。</p>`) +
    `<h2 style="margin-top:16px">见过的人 · ${met.length}</h2>` + (met.length ? met.map(k => {
    const r = S.rel[k];
    return `<div style="margin-bottom:12px">
      <div class="kv"><span>${k}</span><span>${NPCS[k] ? NPCS[k].job : ""}</span></div>
      <div style="font-size:12px;color:var(--dim);line-height:1.9">
        好感 ${r.好} · 警戒 ${r.警} · 敬意 ${r.敬} · 好奇 ${r.奇}
      </div></div>`;
  }).join("") : `<p style="color:var(--dim)">你还没跟谁说过话。</p>`);

  // 灯与城
  $("#pane-ct").innerHTML = `
    <h2>第七灯 · 瑟兰</h2>
    <div class="kv"><span>灯明度</span><span>${S.lamp}/10</span></div>
    <div class="bar"><i style="width:${S.lamp*10}%;background:var(--gold)"></i></div>
    <div class="kv"><span>灯油</span><span>${S.oil}</span></div>
    <div class="kv"><span>人口</span><span>${S.people}</span></div>
    <div class="kv"><span>人心</span><span>${S.morale}/10</span></div>
    <div class="kv"><span>剧情幕</span><span>第 ${Math.min(5, 1 + Math.floor((S.turn-1)/32))} 幕</span></div>
    <p style="margin-top:10px;color:var(--dim);font-size:12px">
      灯每 5 回合掉 1 点明度。补灯三选一：油 / 守灯人的血（HP 上限永久 −1）/ 留下一个人。
    </p>
    ${hasTalent("会看灯") ? `<p style="color:var(--gold);font-size:12px">你看得出：按现在这样，这盏灯还能撑约 ${S.lamp * 5} 回合。</p>` : ""}`;

  renderRegionPane();
  if (!S.scene){ const sb4 = $("#sceneBox"); if (sb4){ sb4.classList.remove("on"); sb4.innerHTML = ""; } }
  renderActs();
}

function renderMap(){
  const g = $("#dynMap");
  if (!g) return;
  const rid = regionOf(S.at);
  const r = REGIONS.find(x => x.id === rid) || REGIONS[0];
  $("#mapRegion").textContent = r.name;
  $("#mapHint").textContent = r.d + " · 点一个地点就走过去";
  const list = placesIn(rid);
  g.innerHTML = list.map(([k, p]) => {
    const isLamp = /灯|塔|营/.test(p.name);
    const here = k === S.at;
    const stroke = here ? "#e0a83c" : "#4a5560";
    const fill = isLamp ? "#e0a83c" : "#39424c";
    const r2 = isLamp ? 11 : 8;
    return `
      <g class="mnode" data-k="${k}" transform="translate(${p.x || 500},${p.y || 350})" style="cursor:pointer">
        ${isLamp ? `<circle r="30" fill="url(#lampGlow)" opacity=".6"/>` : ""}
        <circle r="${r2}" fill="${fill}" stroke="${stroke}" stroke-width="${here ? 2.4 : 1.3}"/>
        <text y="${r2 + 16}" text-anchor="middle" style="font-size:12px;fill:${here ? "#EBCB8B" : "#9aa6b2"};letter-spacing:.1em">${p.name}</text>
      </g>`;
  }).join("");
  g.querySelectorAll(".mnode").forEach(n => n.onclick = () => moveTo(n.dataset.k));
}

function renderRegionPane(){
  const el = $("#pane-rg");
  if (!el) return;
  const here = regionOf(S.at);
  const r = REGIONS.find(x => x.id === here) || REGIONS[0];
  const list = placesIn(here);
  el.innerHTML = `<h2>${r.name}</h2>
    <p style="color:var(--dim);font-size:12px">${r.d}</p>
    <h3 style="font-size:12px;color:var(--dim);letter-spacing:.12em">本域 ${list.length} 处</h3>
    ${list.map(([k, pp]) => `<div style="display:flex;gap:8px;align-items:center;margin-bottom:6px">
        <button class="go" data-goto="${k}" style="flex:1;padding:6px 10px;font-size:12px">${pp.name}${k === S.at ? "（此处）" : ""}</button>
        <span style="font-size:11px;color:var(--dim)">危险 ${pp.danger}</span></div>`).join("")}
    <h3 style="margin-top:14px;font-size:12px;color:var(--dim);letter-spacing:.12em">跨域（各需 2 回合）</h3>
    ${REGIONS.filter(x => x.id !== here).map(x => `<div style="display:flex;gap:8px;align-items:center;margin-bottom:6px">
        <button data-goto="${x.entry}" style="flex:1;padding:6px 10px;font-size:12px">${x.name}</button>
        <span style="font-size:11px;color:var(--dim)">${x.d}</span></div>`).join("")}`;
  el.querySelectorAll("[data-goto]").forEach(b => b.onclick = () => moveTo(b.dataset.goto, true));
}

/* ---- 行动区 ---- */
function actBtn(label, fn, sub, cls){
  const b = document.createElement("button");
  b.innerHTML = label + (sub ? `<small>${sub}</small>` : "");
  if (cls) b.className = cls;
  b.onclick = fn;
  return b;
}

function renderActs(){
  const box = $("#acts");
  box.innerHTML = "";
  if (S.over) {
    box.appendChild(actBtn("重新开始", () => { localStorage.clear(); location.reload(); }, "", "go"));
    return;
  }
  if (S.combat) return renderCombatActs();

  const p = PLACES[S.at];
  p.acts.forEach(a => {
    box.appendChild(actBtn(a.t, () => doAct(a)));
  });
  box.appendChild(actBtn("休息（短休）", shortRest, "回 1d8+体 HP，回 2 精力"));
  box.appendChild(actBtn("施法", castMenu, "消耗精力或记忆"));
  box.appendChild(actBtn("四处看看", () => rollD100(), "掷 d100 事件"));
  box.appendChild(actBtn("立誓", () => vowMenu(), "换来加值，但要守"));
  if (scenesAt(S.at, S).length) box.appendChild(actBtn("继续刚才的事", () => maybeScene(), "有剧情在这里", "go"));
}

function renderCombatActs(){
  const box = $("#acts");
  box.innerHTML = "";
  const c = S.combat;
  box.appendChild(actBtn("A 攻击", () => cAttack(), `${c.name} AC ${c.ac}`));
  box.appendChild(actBtn("B 施法", () => castMenu(true), "消耗精力或记忆"));
  box.appendChild(actBtn("C 防御", () => cDefend(), "AC +2，本回合"));
  box.appendChild(actBtn("D 撤退", () => cFlee(), "敏捷检定 DC 12"));
  const weak = c.weak || "";
  if (weak.includes("盐")){
    box.appendChild(actBtn(`E 撒盐（剩 ${S.salt || 0}）`, () => cSalt(), "弱点：盐", S.salt > 0 ? "go" : ""));
  }
  if (weak.includes("叫") || weak.includes("真名")){
    box.appendChild(actBtn("E 叫出真名", () => cTrueName(), "弱点：名字", "go"));
  }
  (S.companions || []).forEach(id => {
    const cp = COMPANIONS[id];
    if (!cp) return;
    box.appendChild(actBtn(`${cp.name}：${cp.combat}`, () => cCompanion(id), cp.combatDesc, "go"));
  });
}

/* ---- 回合推进 ---- */
function tick(){
  S.turn++;
  if (Math.random() < 0.5) S.weather = Math.floor(Math.random() * 6);
  if (S.turn % 5 === 0 && S.lamp > 0){
    S.lamp--;
    log(`灯暗了一分（明度 ${S.lamp}/10）。`, "warn");
    if (S.lamp === 0) return ending("无灯的活法");
  }
  if (S.ep < S.epMax && Math.random() < 0.35) S.ep = clamp(S.ep + 1, 0, S.epMax);
  const act = Math.min(5, 1 + Math.floor((S.turn - 1) / 32));
  const prev = Math.min(5, 1 + Math.floor((S.turn - 2) / 32));
  if (act !== prev && act <= 5){
    log(`—— ${ACTS[act-1].name} ——`, "good");
    log(ACTS[act-1].q, "say");
  }
  if (S.mem.every(m => m.state !== "ok")) return ending("空");
  if (S.turn >= 160) return ending(decideEnding());
  render();
}

function decideEnding(){
  if (S.flags.savedLamp) return "第七盏灯亮着";
  if (S.morale >= 7 && S.people >= 18) return "旧都的账清了";
  if (S.mem.every(m => m.state !== "ok")) return "空";
  return "一盏没用的灯";
}

function ending(kind){
  S.over = kind;
  const e = (typeof endingText === "function") ? endingText(kind, S.turn)
                                               : { title: "结局 · " + kind, lines: [], last: "" };
  const sb = $("#sceneBox");
  if (sb){
    sb.classList.add("on");
    sb.innerHTML = `<h3>${e.title}</h3>` +
      e.lines.map(l => `<p>${l}</p>`).join("") +
      `<p style="color:var(--gold);margin-top:14px">${e.last}</p>`;
    sb.scrollTop = 0;
  }
  log(`◆ ${e.title} ◆`, "good");
  log(`存活 ${S.turn} 回合 · 终局：${kind}`, "say");
  log(`遇到的人：${Object.keys(S.rel).join("、") || "无"}`, "");
  log(`最后一盏灯的明度：${S.lamp}/10`, "");
  render();
  $("#bottom").scrollTop = 0;
}

/* ---- 移动 ---- */
function moveTo(k, viaList){
  if (S.combat) return;
  const p = PLACES[k];
  if (!p) return;
  if (S.scene){
    S.scene = null;
    const sb3 = $("#sceneBox"); if (sb3){ sb3.classList.remove("on"); sb3.innerHTML = ""; }
    log("你把这里的事先放下了。", "warn");
  }  // 走开就退出当前场景，之后再回来还能接上
  const cross = regionOf(k) !== regionOf(S.at);
  if (cross) log(`你从${regionOf(S.at) === regionOf(k) ? "" : "另一片地方"}赶了过来，路上花了两天。`, "warn");
  S.at = k;
  if (!S.visited.includes(k)) {
    S.visited.push(k);
    log(`首次抵达 ${p.name}。${p.desc}`, "say");
  } else {
    log(`回到 ${p.name}。`, "");
  }
  // 遭遇
  if (p.danger > 0){
    const roll = d(20);
    if (roll <= p.danger * 2){
      const m = pick(MONSTERS);
      log(`遭遇判定 d20=${roll} → 有东西。`, "bad");
      startCombat(m);
    } else {
      log(`遭遇判定 d20=${roll} → 一路无事。`, "");
    }
  }
  // 抗灰
  if (["ashfield","mine","sea"].includes(k) || p.danger >= 4) ashCheck();
  tick();
  if (cross) tick();
  maybeScene();
}

function ashCheck(){
  advanceClock("gap", 1);
  let extra = (S.bonus.ash || 0) + (hasTalent("记得住") ? 2 : 0);
  if ((S.vows || []).includes("我不吃灰里的东西")) extra += 2;
  const r = check("wis", 15, extra);
  if (r.total >= 15) return log(`抗灰 d20=${r.roller} → 无恙。`, "good");
  if (r.total >= 10){
    const ok = S.mem.filter(m => m.state === "ok");
    if (ok.length){ const m = pick(ok); m.state = "grey"; log(`抗灰失败：有一段记忆发灰了（「${m.t}」）。`, "warn"); }
    return;
  }
  if (r.total >= 5){
    log(`抗灰失败：你忘了自己刚才要做什么。`, "warn");
    return;
  }
  const met = Object.keys(S.rel);
  if (met.length){
    const who = pick(met);
    delete S.rel[who];
    log(`抗灰大失败：你忘了 ${who} 这个人。`, "bad");
  } else {
    log(`抗灰大失败：你想不起自己为什么来这儿。`, "bad");
  }
}

/* ---- 行动分发 ---- */
function doAct(a){
  if (S.combat) return;
  switch (a.k){
    case "talk": return talk(a.n);
    case "explore": return explore(a);
    case "lamp": return lampMenu();
    case "oil": return getOil();
    case "bridge": return bridge();
    case "tree": return tree();
    case "sleep": return longRest(a.free);
    case "pillar": return pillar();
    case "salt":
      S.salt = (S.salt || 0) + 1 + (Math.random() < 0.3 ? 1 : 0);
      log(`你刮了一袋盐（现有 ${S.salt}）。`, "good");
      return tick();
  }
}

function talk(name){
  const n = NPCS[name];
  if (!n) return;
  if (!S.rel[name]) {
    S.rel[name] = {...n.rel};
    S.met.push(name);
    log(`${name}：${n.line}`, "say");
  } else {
    const r = S.rel[name];
    r.好 = clamp(r.好 + (Math.random() < 0.6 ? 1 : 0), -10, 10);
    r.奇 = clamp(r.奇 + 1, -10, 10);
  }
  log(pick(n.talk), "");
  if (name === "索兰") advanceClock("ledger", 1);
  if (name === "塔奇") advanceClock("faceless", 1);
  if (n.gift && !S.flags["gift_" + name]) {
    S.flags["gift_" + name] = true;
    S.ep = clamp(S.ep + 1, 0, S.epMax);
    log(`${name}给了你：${n.gift}（精力 +1）`, "good");
  }
  tick();
}

function explore(a){
  const p = PLACES[S.at];
  const r = check("wis", a.risky ? 16 : 12, a.safe ? 2 : 0);
  showCheck("探索", r);
  if (r.ok){
    const gain = d(6) + 2;
    if (p.name === "盐下矿" || p.name === "黑潮岸") S.oil += 1;
    if (p.name === "盐下矿") S.salt = (S.salt || 0) + 1;
    S.ep = clamp(S.ep + gain, 0, S.epMax);
    log(`你摸清了一段路，精力 +${gain}。`, "good");
    if (Math.random() < 0.35) rollD100(true);
  } else {
    S.hp = clamp(S.hp - d(4), 0, S.hpMax);
    log(`走岔了，被刮伤。HP -${d(4)}`, "bad");
    if (S.hp <= 0) return combatDown();
  }
  tick();
}

function getOil(){
  const r = check("con", 13);
  showCheck("采油", r);
  if (r.ok){
    const n = d(3) + 1;
    S.oil += n;
    log(`装了 ${n} 桶灯油。`, "good");
  } else {
    S.hp = clamp(S.hp - d(5), 0, S.hpMax);
    log(`塌了一小块，HP 损失。`, "bad");
  }
  tick();
}

function bridge(){
  if (S.flags.bridge){
    log("桥已经修好了，路是通的。", "");
    return tick();
  }
  const cost = 8;
  if (S.oil >= cost){
    S.oil -= cost;
    S.flags.bridge = true;
    log(`用 ${cost} 桶油换来的木料和人手，把桥搭上了。以后可以过。`, "good");
  } else {
    log(`缺材料。修桥要 ${cost} 桶油（相当于三天的灯）。`, "warn");
  }
  tick();
}

function tree(){
  const r = check("int", 14);
  showCheck("问树", r);
  if (r.ok){
    log("树记得：三百年前这里站过一个人，他手里也拿着一盏没点的灯。", "say");
    S.flags.treeTruth = true;
  } else {
    log("树干很凉。你什么也没听见，只听见自己。", "");
  }
  tick();
}

function pillar(){
  log("柱子比退潮线还高，上面刻着数目字。你数到第七个就不认识了。", "say");
  if (Math.random() < 0.5){ S.ep = clamp(S.ep + 2, 0, S.epMax); log("你看懂了一点：这些是灯的顺序。精力 +2", "good"); }
  tick();
}

function rollD100(quiet){
  const r = d(100);
  const row = D100.find(x => r >= x[0] && r <= x[1]) || D100[0];
  log(`d100=${r} → ${row[2]}`, "");
  log(row[3], quiet ? "" : "say");
  if (row[2] === "灯出问题"){ S.lamp = Math.max(0, S.lamp - 1); log(`灯明度 −1（${S.lamp}/10）`, "warn"); if (S.lamp === 0) return ending("无灯的活法"); }
  if (row[2] === "灰的异常" && Math.random() < 0.5){
    startCombat(pick(MONSTERS.filter(m => m.name === "活灰" || m.name === "灰人")));
    return;
  }
  if (row[2] === "必须决定"){ S.hp = clamp(S.hp - d(3), 0, S.hpMax); log("你选了，代价是身上多了道伤。", "warn"); }
  render();
}

/* ---- 休息 ---- */
function shortRest(){
  if (S.combat) return;
  const heal = d(8) + mod(S.attrs.con) + (hasTalent("有人等你") ? 2 : 0);
  S.hp = clamp(S.hp + Math.max(1, heal), 0, S.hpMax);
  S.ep = clamp(S.ep + 2, 0, S.epMax);
  log(`短休：HP +${Math.max(1,heal)}，精力 +2。`, "good");
  tick();
}

function longRest(free){
  if (S.combat) return;
  if (!free){
    if (S.oil >= 1){ S.oil--; log("花了一桶油，换一夜有灯的地方。", ""); }
    else { log("没有油，只能睡在城墙根。抗灰检定。", "warn"); ashCheck(); }
  } else {
    log("树把你围住了。这一夜没有灰。", "good");
  }
  S.hp = S.hpMax;
  S.ep = S.epMax;
  S.mem.forEach(m => { if (m.state === "grey") m.state = "ok"; });
  log("长休：HP／精力全满，发灰的记忆恢复了。", "good");
  tick();
}

/* ---- 灯 ---- */
function lampMenu(){
  const box = $("#acts");
  box.innerHTML = "";
  log("灯在塔顶。你手里有三样东西可以给它：油、血、人。", "say");
  box.appendChild(actBtn("倒油（要 3 桶）", () => fixLamp("oil")));
  box.appendChild(actBtn("割手（HP 上限 −1，永久）", () => fixLamp("blood"), "", "danger"));
  box.appendChild(actBtn("留一个人（人口 −1）", () => fixLamp("people"), "", "danger"));
  box.appendChild(actBtn("先不动它", () => { log("你把灯留在那儿。", ""); render(); }));
}

function fixLamp(how){
  if (S.lamp >= 10) return log("灯已经到顶了。", "");
  if (how === "oil"){
    if (S.oil < 3) return log("油不够（要 3 桶）。", "warn");
    S.oil -= 3; S.lamp = clamp(S.lamp + 2, 0, 10);
    log(`倒了三桶油。灯亮了一分，现在是 ${S.lamp}/10。`, "good");
  } else if (how === "blood"){
    S.hpMax = Math.max(3, S.hpMax - 1); S.hp = Math.min(S.hp, S.hpMax);
    S.bloodUsed++; S.lamp = clamp(S.lamp + 2, 0, 10);
    log(`你在灯下割了手。灯记住了你，HP 上限现在是 ${S.hpMax}。`, "warn");
  } else {
    if (S.people <= 1) return log("没有人可以留了。", "warn");
    S.people--; S.lamp = clamp(S.lamp + 3, 0, 10); S.morale = clamp(S.morale - 1, 0, 10);
    S.flags.savedLamp = true;
    log(`有一个人留在了灯室。灯亮了三分，人心掉了一分。`, "warn");
  }
  render();
}

/* ---- 战斗 ---- */
function startCombat(m){
  S.combat = {name:m.name, hp:m.hp, hpMax:m.hp, ac:m.ac, dmg:m.dmg, weak:m.weak, note:m.note, round:1, defend:0, stun:0};
  log(`—— 战斗开始：${m.name}（HP ${m.hp} / AC ${m.ac}，${m.note}）——`, "bad");
  log(`弱点：${m.weak}`, "warn");
  render();
}

function cAttack(){
  const c = S.combat;
  const atkBonus = (S.bonus.atk || 0) + (hasTalent("影子慢半拍") ? 1 : 0);
  let r = check("str", c.ac, atkBonus);
  if (c.advantage){
    const r2 = check("str", c.ac, atkBonus);
    if (r2.total > r.total) r = r2;
    c.advantage = false;
  }
  if (r.ok){
    let dmg = d(6) + Math.max(0, mod(S.attrs.str)) + (r.crit ? d(6) : 0) + (c.dmgBonus || 0);
  c.dmgBonus = 0;
    c.hp -= dmg;
    log(`你打中了（d20=${r.roller}，总 ${r.total} ≥ AC ${c.ac}），伤害 ${dmg}。${c.name} HP ${Math.max(0,c.hp)}。`, "good");
  } else {
    log(`没打中（d20=${r.roller}，总 ${r.total} < AC ${c.ac}）。`, "bad");
  }
  if (c.hp <= 0) return cWin();
  cRound();
}

function cDefend(){
  const c = S.combat;
  c.defend = 2;
  log("你缩起身体，准备好挨一下。AC +2。", "");
  if ((c.weak || "").includes("打断")){
    c.stun = 1;
    log(`它正在做一件事——你打断了它。${c.name} 愣了一回合。`, "good");
  }
  cRound();
}

function cFlee(){
  const r = check("dex", 12);
  if (r.ok){
    log(`你撤了出去（d20=${r.roller} → ${r.total}）。`, "good");
    S.ep = clamp(S.ep - 1, 0, S.epMax);
    S.combat = null;
    return tick();
  }
  log(`撤不掉（d20=${r.roller} → ${r.total}）。它挡在路口。`, "bad");
  cRound();
}

function cCompanion(id){
  const c = S.combat;
  const cp = COMPANIONS[id];
  if (!c || !cp) return;
  if (id === "珂"){
    c.advantage = true;
    log(`珂在你身边蹲下，指了一个方向。这一击你有优势。`, "good");
  } else if (id === "舒"){
    c.dmgBonus = (c.dmgBonus || 0) + 3;
    log(`舒小声说：它那一块颜色是空的。本回合伤害 +3。`, "good");
  } else if (id === "木"){
    c.stun = Math.max(c.stun, 1);
    log(`木对着空气说了一句话。${c.name} 停住了。`, "good");
  }
  cRound();
}

function cSalt(){
  if ((S.salt || 0) <= 0) return log("盐用完了。", "warn");
  const c = S.combat;
  S.salt--;
  c.stun = 2;
  log(`你把盐撒在它身上。${c.name} 退了两步，停住了（2 回合不能动）。`, "good");
  cRound();
}

function cTrueName(){
  const c = S.combat;
  if (!S.flags.knowName) return log("你不知道它的名字。", "warn");
  c.hp = 0;
  log(`你叫出了它的名字。它停住了，然后塌下去。`, "good");
  cWin();
}

function cRound(){
  if (!S.combat) return;   // 战斗已结束（例如施法把它打死），别再结算敌方回合
  const c = S.combat;
  c.round++;
  if (c.stun > 0){ c.stun--; log(`${c.name} 愣住了，这一回合没动。`, "good"); render(); return; }
  const atk = d(20) + 4;
  const myAc = 10 + mod(S.attrs.dex) + (c.defend || 0);
  c.defend = 0;
  if (atk >= myAc){
    const dmg = d(c.dmg[1]) + c.dmg[0];
    S.hp = clamp(S.hp - dmg, 0, S.hpMax);
    log(`${c.name} 打中你，伤害 ${dmg}（HP ${S.hp}/${S.hpMax}）。`, "bad");
    if (c.name === "灰人" && Math.random() < 0.5){
      const ok = S.mem.filter(m => m.state === "ok");
      if (ok.length){ const m = pick(ok); m.state = "gone"; log(`它碰到了你——「${m.t}」这段记忆被抹掉了。`, "bad"); }
    }
  } else {
    log(`${c.name} 扑空了。`, "");
  }
  if (S.hp <= 0) return combatDown();
  render();
}

function cWin(){
  const c = S.combat;
  const gain = c.hpMax + d(10);
  log(`◆ 战斗胜利 ◆`, "good");
  log(`经验 +${gain}，可从残骸取素材。`, "good");
  S.ep = clamp(S.ep + 2, 0, S.epMax);
  if (Math.random() < 0.4){ S.oil++; log("从它身上刮到一桶油。", "good"); }
  S.combat = null;
  tick();
}

function combatDown(){
  S.combat = null;
  log(`◆ 战斗失败 ◆`, "bad");
  log(`你倒下了。濒死——但还没死。`, "bad");
  log(`A 硬撑起身再打一次 / B 扔下东西换一条命 / C 接受被带走`, "warn");
  const box = $("#acts");
  box.innerHTML = "";
  const dcStruggle = hasTalent("不怕死") ? 8 : 12;
  box.appendChild(actBtn(`A 硬撑（DC ${dcStruggle}，风险极高）`, () => {
    const r = d(20);
    const auto = hasTalent("硬骨头") && !S.hardUsed;
    if (auto) S.hardUsed = true;
    if (auto || r >= dcStruggle){ S.hp = 1; log(`你站起来了（d20=${r}）。HP 回到 1。`, "good"); tick(); }
    else { log(`你没站起来（d20=${r}）。`, "bad"); ending("被灰吃掉"); }
  }, "", "danger"));
  box.appendChild(actBtn("B 扔东西（失去一桶油／一段记忆）", () => {
    if (S.oil > 0){ S.oil--; S.hp = 1; log("你扔下油桶，换了一条命。", "warn"); }
    else { const ok = S.mem.filter(m => m.state === "ok"); if (ok.length){ pick(ok).state = "gone"; } S.hp = 1; log("你划掉一段记忆，换了一条命。", "bad"); }
    tick();
  }, "", "danger"));
  box.appendChild(actBtn("C 被带走", () => {
    log("他们拖着你走了。故事转入对方手里。", "warn");
    ending("被灰吃掉");
  }, "", "danger"));
}

/* ---- 施法 ---- */
function castMenu(inCombat){
  const box = $("#acts");
  box.innerHTML = "";
  log("选一个法术。纹术花精力，灰术花记忆。", "");
  SPELLS.forEach(sp => {
    const costTxt = sp.sys === "灰" ? `${sp.cost} 段记忆` : `${sp.cost} 精力`;
    box.appendChild(actBtn(`${sp.n}（${sp.sys}）`, () => doCast(sp, inCombat), costTxt));
  });
  box.appendChild(actBtn("不施法", () => render()));
}

function doCast(sp, inCombat){
  if (sp.sys === "灰"){
    const ok = S.mem.filter(m => m.state === "ok");
    if (ok.length < sp.cost) return log("记忆不够了。", "bad");
    // 让玩家选划哪段
    const box = $("#acts"); box.innerHTML = "";
    log(`要划掉 ${sp.cost} 段记忆。选一段。`, "warn");
    ok.forEach(m => {
      box.appendChild(actBtn(`「${m.t}」`, () => {
        m.state = "gone";
        if (sp.sys === "灰"){
          advanceClock("gap", 1);
          breakVow("我不用灰术");
        }
        resolveSpell(sp, inCombat);
      }, "划掉这段", "danger"));
    });
    return;
  }
  if (S.ep < sp.cost) return log("精力不够。", "bad");
  S.ep -= sp.cost;
  resolveSpell(sp, inCombat);
}

function resolveSpell(sp, inCombat){
  const c = S.combat;
  if (sp.kind === "atk"){
    let dmg = d(sp.dmg[1]) + sp.dmg[0];
    if (c && (c.weak || "").includes("光") && (sp.n === "照路" || sp.n === "灼痕")){
      dmg *= 2;
      log(`${sp.n} 的光打在它身上——怕光，伤害翻倍。`, "good");
    }
    if (c){ c.hp -= dmg; log(`${sp.n} 命中，伤害 ${dmg}。${c.name} HP ${Math.max(0,c.hp)}。`, "good"); if (c.hp <= 0) return cWin(); cRound(); }
    else { log(`${sp.n} 在空气里烧了一下，没有目标。`, ""); render(); }
  } else if (sp.kind === "heal"){
    const holy = (S.vows || []).includes("我不用灰术") ? 2 : 0;
    const h = d(6) + 2 + holy;
    S.hp = clamp(S.hp + h, 0, S.hpMax);
    log(`${sp.n}：HP +${h}（${S.hp}/${S.hpMax}）。`, "good");
    if (inCombat) cRound(); else tick();
  } else if (sp.kind === "buff"){
    log(`${sp.n}：${sp.d}`, "good");
    if (sp.n === "硬皮" && c) c.ac += 0; // 简化：本回合防御
    if (inCombat) cRound(); else render();
  } else if (sp.kind === "escape"){
    log("你穿进灰里。眼前的颜色全没了，你失明了一分钟。", "warn");
    S.combat = null;
    tick();
  } else if (sp.kind === "info"){
    log("灰里有声音，很轻：\"……第七个……是我点的……\"", "say");
    S.flags.heardAsh = true;
    if (inCombat) cRound(); else tick();
  } else {
    log(`${sp.n}：${sp.d}`, "");
    if (inCombat) cRound(); else tick();
  }
}

/* ---- 存档 ---- */
const SLOT_KEY = i => "qideng.slot" + i;

function snapshot(){ return JSON.stringify({v: SAVE_VERSION, savedAt: Date.now(), ...S, combat:null}); }

function save(slot){
  const key = slot ? SLOT_KEY(slot) : "qideng.save.v1";
  localStorage.setItem(key, snapshot());
  log(slot ? `已存到槽 ${slot}（v${SAVE_VERSION}）。` : `已存档（v${SAVE_VERSION}）。`, "good");
}

function loadFrom(key){
  const raw = localStorage.getItem(key);
  if (!raw) return log("这个槽是空的。", "warn");
  try {
    const data = JSON.parse(raw);
    const ver = data.v || 1;
    delete data.v; delete data.savedAt;
    if (!data.clocks) data.clocks = newState().clocks;
    if (!data.vows) data.vows = [];
    if (!data.scenesDone) data.scenesDone = [];
    if (!data.companions) data.companions = [];
    S = data;
    if (S.seed) seedRand(S.seed);
    $("#cover").style.display = "none";
    render();
    log(ver === SAVE_VERSION ? "读取成功。" : `读取成功，但这是旧档（v${ver}）。`, "good");
  } catch(e){ log("存档读不出来。", "bad"); }
}

function load(){ loadFrom("qideng.save.v1"); }

function slotInfo(i){
  const raw = localStorage.getItem(SLOT_KEY(i));
  if (!raw) return null;
  try {
    const dt = JSON.parse(raw);
    return { name: dt.name || "无名", turn: dt.turn || 0, at: (PLACES[dt.at] || {}).name || "?", when: new Date(dt.savedAt || Date.now()).toLocaleString() };
  } catch(e){ return null; }
}

function saveMenu(){
  const box = $("#acts");
  box.innerHTML = "";
  [1,2,3].forEach(i => {
    const inf = slotInfo(i);
    const row = document.createElement("div");
    row.style.cssText = "display:flex;gap:8px;align-items:center;width:100%";
    row.appendChild(actBtn(inf ? `槽 ${i}：${inf.name} · 第 ${inf.turn} 回合 · ${inf.at}` : `槽 ${i}：（空）`,
      () => { save(i); saveMenu(); }, inf ? inf.when : "点一下保存到这里", "go"));
    if (inf) row.appendChild(actBtn("读取", () => loadFrom(SLOT_KEY(i)), ""));
    box.appendChild(row);
  });
  box.appendChild(actBtn("快速存档（自动槽）", () => { save(0); log("快速存档完成。", "good"); render(); }, ""));
  box.appendChild(actBtn("返回", () => render(), ""));
}
function load(){
  const raw = localStorage.getItem("qideng.save.v1");
  if (!raw) return log("没有存档。", "warn");
  try {
    const data = JSON.parse(raw);
    if (data.v !== SAVE_VERSION){
      log(`存档是 v${data.v || 1}，当前版本 v${SAVE_VERSION}——字段可能对不上，先硬读。`, "warn");
    }
    delete data.v;
    if (!data.clocks) data.clocks = newState().clocks;
    S = data;
    $("#cover").style.display = "none";
    render();
    log("读档成功。", "good");
  } catch(e){ log("存档读不出来。", "bad"); }
}

/* ---- 开场 ---- */
function cover(){
  const el = $("#cover");
  const attrsInit = {str:14,dex:12,con:13,int:11,wis:12,cha:10};
  let job = "拾灰人";
  el.innerHTML = `
  <div class="sheet">
    <h1>七 灯 之 地</h1>
    <div class="sub">
      天上破了个洞，落下会吃掉颜色和记忆的灰。人类靠七盏灯活着。<br>
      你是拾灰人，从最穷的第七灯「瑟兰」开始。
    </div>

    <div class="row">
      <label>称谓</label>
      <input id="nm" class="wide" style="max-width:260px" placeholder="你希望被怎样称呼" value="">
      <span class="hint">留空就叫「无名的拾灰人」</span>
    </div>

    <div class="row" id="jobs">
      ${Object.keys(JOBS).map(j => `
        <div class="job ${j==="拾灰人"?"on":""}" data-job="${j}">
          <b>${j}</b><span>${JOBS[j].描述}<br>熟练：${JOBS[j].熟练.join(" / ")}</span>
        </div>`).join("")}
    </div>

    <div class="row">
      <label>出身</label>
      <select id="bgSel" style="width:auto;min-width:170px">
        ${Object.keys(BACKGROUNDS).map(b => `<option value="${b}" ${b==="瑟兰长大"?"selected":""}>${b}</option>`).join("")}
      </select>
      <span class="hint" id="bgTip"></span>
    </div>

    <div class="row">
      <label>天赋（选两个）</label>
      <span class="sp"></span>
      <span class="hint" id="talTip">已选 0/2</span>
    </div>
    <div class="row" id="talentRow">
      ${TALENTS.map(t => `<div class="talent" data-talent="${t.n}" title="${t.d}">${t.n}</div>`).join("")}
    </div>

    <div class="row">
      <label>属性（合计 72，单项 3–18）</label>
      <span class="sp"></span>
      <button id="reroll" style="padding:6px 10px;font-size:12px">随机分配</button>
    </div>
    <div class="row" id="attrRow">
      ${ATTRS.map(([k,n]) => `<label>${n} <input type="number" min="3" max="18" value="${attrsInit[k]}" data-attr="${k}" style="width:64px;margin-left:4px"></label>`).join("")}
      <span class="hint" id="sumTip">合计 72</span>
    </div>

    <div class="row"><label>五段记忆（要具体的，能看见画面的）</label></div>
    <div id="memRow">
      ${[0,1,2,3,4].map(i => `
        <div class="memline"><span class="n">${{0:"①",1:"②",2:"③",3:"④",4:"⑤"}[i]}</span>
        <input class="memIn" placeholder="例：父亲的手在抖，还是把钉子敲进去了"></div>`).join("")}
    </div>
    <div class="row">
      <button id="randMem" style="padding:6px 10px;font-size:12px">随机填记忆</button>
      <span class="hint">施法会划掉其中一段。划掉的，这一局再也想不起来。</span>
    </div>

    <div class="row" style="margin-top:16px">
      <button class="go" id="startBtn" style="padding:11px 22px;font-size:14px">开始</button>
      <span class="hint" id="warn"></span>
    </div>
  </div>`;

  const sum = () => [...el.querySelectorAll("[data-attr]")].reduce((a, x) => a + (+x.value || 0), 0);
  const upd = () => { const s = sum(); $("#sumTip").textContent = `合计 ${s} / 72`; $("#sumTip").style.color = s === 72 ? "var(--green)" : "var(--red)"; };
  el.querySelectorAll("[data-attr]").forEach(x => x.oninput = upd);
  upd();

  const bgTip = () => {
    const g = BACKGROUNDS[$("#bgSel").value];
    $("#bgTip").innerHTML = `优势：${g.优势}　麻烦：${g.麻烦}`;
  };
  $("#bgSel").onchange = bgTip;
  bgTip();

  const chosen = new Set();
  el.querySelectorAll(".talent").forEach(x => x.onclick = () => {
    const n = x.dataset.talent;
    if (chosen.has(n)){ chosen.delete(n); x.classList.remove("on"); }
    else {
      if (chosen.size >= 2){ $("#talTip").textContent = "只能选两个，先点掉一个"; return; }
      chosen.add(n); x.classList.add("on");
    }
    $("#talTip").textContent = `已选 ${chosen.size}/2`;
  });

  el.querySelectorAll(".job").forEach(x => x.onclick = () => {
    el.querySelectorAll(".job").forEach(y => y.classList.remove("on"));
    x.classList.add("on");
    job = x.dataset.job;
  });

  $("#reroll").onclick = () => {
    const keys = ATTRS.map(a => a[0]);
    const base = 72;
    let left = base - keys.length * 6;
    const v = {}; keys.forEach(k => v[k] = 6);
    while (left > 0){ const k = pick(keys); if (v[k] < 18){ v[k]++; left--; } }
    keys.forEach(k => el.querySelector(`[data-attr="${k}"]`).value = v[k]);
    upd();
  };

  const samples = [
    "父亲的手在抖，还是把钉子敲进去了。",
    "第一次看见灯亮，我以为天亮了。",
    "她走的时候没回头，我知道那是故意的。",
    "灰里捡到的第一样东西，是半只鞋。",
    "有人叫过我的名字，我没应。",
    "弟弟发烧那晚，我用雪擦他的脚。",
    "灯油洒了，满地都是亮的东西。"
  ];
  $("#randMem").onclick = () => {
    const shuffled = [...samples].sort(() => Math.random() - 0.5).slice(0, 5);
    el.querySelectorAll(".memIn").forEach((x, i) => x.value = shuffled[i]);
  };

  $("#startBtn").onclick = () => {
    const s = sum();
    if (s !== 72){ $("#warn").textContent = "属性合计要正好 72。"; return; }
    const mems = [...el.querySelectorAll(".memIn")].map(x => x.value.trim()).filter(Boolean);
    if (mems.length < 5){ $("#warn").textContent = "五段记忆都要写（或点随机）。"; return; }

    if (chosen.size !== 2){ $("#warn").textContent = "天赋要选两个。"; return; }

    S = newState();
    S.name = ($("#nm").value.trim() || "无名的拾灰人");
    S.job = job;
    S.bg = $("#bgSel").value;
    S.talents = [...chosen];
    ATTRS.forEach(([k]) => S.attrs[k] = +(el.querySelector(`[data-attr="${k}"]`).value));

    const jb = JOBS[job].加成 || {}, gb = BACKGROUNDS[S.bg].加成 || {};
    const b = S.bonus;
    b.hp  = (jb.hp || 0) + (gb.hp || 0) + (S.talents.includes("能吃苦") ? 2 : 0);
    b.ep  = (jb.ep || 0) + (gb.ep || 0);
    b.oil = (jb.oil || 0) + (gb.oil || 0);
    b.ash = (jb.ash || 0) + (gb.ash || 0);

    S.hpMax = 8 + mod(S.attrs.con) + b.hp; S.hp = S.hpMax;
    S.epMax = 6 + mod(S.attrs.con) + b.ep; S.ep = S.epMax;
    S.oil = 2 + b.oil;
    S.mem = mems.map(t => ({t, state:"ok"}));
    if (!S.seed) S.seed = Math.floor(Math.random() * 900000) + 100000;
    seedRand(S.seed);

    el.style.display = "none";
    log("你到瑟兰的时候，天已经灰了。城墙有一段是用旧船板钉的，钉子露在外面，锈往下淌。", "say");
    log("灯在塔顶，很淡，像有人把黄昏兑了水。门洞里坐着一个瞎眼老人，脚边放一根灯杖。", "say");
    log(`他先开口："换班的？"`, "say");
    log(`你是 ${S.job}（出身：${S.bg}），天赋：${S.talents.join(" · ")}。`, "good");
    log("可用指令：点地图移动／点行动按钮／施法／休息。灯每 5 回合掉 1 点。", "");
    render();
    maybeScene();
  };
}

/* ---- 地图交互 ---- */
function bindMap(){
  document.querySelectorAll(".tab").forEach(t => {
    t.onclick = () => {
      document.querySelectorAll(".tab").forEach(x => x.classList.remove("on"));
      document.querySelectorAll(".pane").forEach(x => x.classList.remove("on"));
      t.classList.add("on");
      $("#pane-" + t.dataset.pane).classList.add("on");
    };
  });
  $("#btnSave").onclick = saveMenu;
  $("#btnLoad").onclick = () => loadFrom("qideng.save.v1");
}

/* ---- 启动 ---- */
document.addEventListener("DOMContentLoaded", () => {
  const usp = new URLSearchParams(location.search);
  if (usp.get("seed")) seedRand(+usp.get("seed"));
  bindMap();
  const raw = localStorage.getItem("qideng.save.v1");
  if (raw){
    try {
      const data = JSON.parse(raw);
      const ver = data.v || 1;
      delete data.v;
      if (!data.clocks) data.clocks = newState().clocks;
      S = data;
      $("#cover").style.display = "none";
      render();
      if (ver !== SAVE_VERSION) log(`旧存档（v${ver}），字段可能对不上。`, "warn");
      log("读到上次的存档。要继续就继续，要重来就点「重新开始」。", "good");
      return;
    } catch(e){}
  }
  S = newState();
  render();
  cover();
});
</script>
</body>
</html>
