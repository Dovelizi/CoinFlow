// Generates the lieflat-style icon preview pages.
// Usage: node design/lieflat/build.mjs
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { A, B, LABELS } from './icons.mjs';

const here = dirname(fileURLToPath(import.meta.url));

const BASE_CSS = `
:root{
  --bg:#F0EFEB; --ink:#1C1C1A; --muted:#8F8E88; --faint:#C6C5BF; --grid:#DEDDD6;
  --dark:#1C1C1A; --dink:#F0EFEB; --dmuted:#8F8E88; --dfaint:#55554F; --dgrid:#2E2D29;
  --L1:#1C1C1A; --L2:#4A4944; --L3:#6A6963; --L4:#8F8E88; --L5:#B0AFA9; --L6:#C6C5BF; --L7:#D8D7D1;
}
*{margin:0;padding:0;box-sizing:border-box}
html{-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility}
body{background:var(--bg);color:var(--ink);font-family:'Inter','PingFang SC','Hiragino Sans GB',sans-serif;padding:44px 52px}
.page{max-width:1320px;margin:0 auto}
.top{display:flex;justify-content:space-between;align-items:flex-end;margin-bottom:26px}
h1{font-size:21px;font-weight:800;letter-spacing:-.02em}
.lede{font-size:11.5px;color:var(--muted);margin-top:6px;line-height:1.65;max-width:760px}
.meta{font-size:9.5px;letter-spacing:.08em;color:var(--faint);font-weight:500;text-align:right;line-height:1.8;text-transform:uppercase;white-space:nowrap}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:22px}
.wide{grid-column:1/-1}
.card{background:var(--bg);border-radius:24px;padding:28px 28px 20px}
.card.dark{background:var(--dark);color:var(--dink)}
h2{font-size:16.5px;font-weight:700;letter-spacing:-.02em;line-height:1.25}
.sub{font-size:11.5px;color:var(--muted);margin-top:3px;line-height:1.5}
.card.dark .sub{color:var(--dmuted)}
.src{font-size:9.5px;font-weight:500;letter-spacing:.08em;color:var(--faint);text-transform:uppercase;margin-top:14px}
.card.dark .src{color:var(--dfaint)}
.lt{--ink:#1C1C1A;--hair:#B0AFA9;--slot:#F0EFEB;color:var(--ink)}
.dk{--ink:#F0EFEB;--hair:#6A6963;--slot:#1C1C1A;color:var(--ink)}
.icons{display:grid;gap:4px 0;margin-top:20px}
.c5{grid-template-columns:repeat(5,1fr)}
.c6{grid-template-columns:repeat(6,1fr)}
.c10{grid-template-columns:repeat(5,1fr);row-gap:18px}
.tile{display:flex;flex-direction:column;align-items:center;text-align:center}
.icbox{width:60px;height:60px;display:flex;align-items:center;justify-content:center}
.icbox svg{width:44px;height:44px;display:block;overflow:visible}
.tile .cap{font-size:11.5px;font-weight:600;margin-top:6px;line-height:1.2}
.tile .en{font-size:8px;font-weight:500;letter-spacing:.09em;color:var(--muted);margin-top:3px;text-transform:uppercase}
.card.dark .tile .en{color:var(--dmuted)}
.specrow{display:grid;grid-template-columns:repeat(3,1fr);gap:24px;margin-top:18px;align-items:start}
.spec h3{font-size:11px;font-weight:700;letter-spacing:.02em;margin-bottom:8px}
.spec p{font-size:10px;color:var(--muted);line-height:1.6;margin-top:8px}
.griddemo{width:120px;height:120px;border-radius:14px;background-image:linear-gradient(to right,var(--grid) 1px,transparent 1px),linear-gradient(to bottom,var(--grid) 1px,transparent 1px);background-size:12px 12px;display:flex;align-items:center;justify-content:center;border:1px solid var(--grid)}
.griddemo svg{width:96px;height:96px;color:var(--ink)}
.strokes{display:flex;flex-direction:column;gap:12px;padding-top:6px}
.strokes .row{display:flex;align-items:center;gap:10px;font-size:9.5px;color:var(--muted);letter-spacing:.04em}
.ladder{display:flex;gap:6px;align-items:flex-end;padding-top:4px}
.ladder .chip{flex:1;height:44px;border-radius:8px}
.hex{display:flex;justify-content:space-between;font-size:8px;color:var(--muted);letter-spacing:.02em;margin-top:6px;text-transform:uppercase}
.hex span{flex:1;text-align:center;font-variant-numeric:tabular-nums}
`;

const icon = (set, name) => set[name];
const page = (title, body, extraCss = '') => `<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1"/>
<title>${title}</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<style>${BASE_CSS}${extraCss}</style>
</head>
<body><div class="page">${body}</div></body></html>`;

const tiles = (set, keys, cls = 'c5', dark = false) => `
<div class="icons ${cls}">
${keys.map(k => `<div class="tile"><div class="icbox ${dark ? 'dk' : 'lt'}">${set[k]}</div><div class="cap">${LABELS[k][0]}</div><div class="en">${LABELS[k][1]}</div></div>`).join('\n')}
</div>`;

/* ── 1 · Direction comparison ─────────────────────────────────── */
const tabs = ['home', 'records', 'aa', 'stats', 'me'];
const cats = ['food', 'transport', 'shopping', 'housing', 'fun', 'medical', 'edu', 'salary', 'transfer', 'other'];

const stylesBody = `
<div class="top">
  <div>
    <h1>CoinFlow 图标方向 · Lieflat Mono</h1>
    <div class="lede">两套同源方向，共用 mono-tokens.js 的纸灰 / 炭黑两极与灰阶 ladder：无渐变、无阴影、无彩色。A 偏 Glance 系（实心墨块、粗线、24px 下最清晰）；B 偏 Lupi 系（发丝线、点与刻度、更像编辑部图表）。</div>
  </div>
  <div class="meta">LIEFLAT MONO<br>ICON STUDY · 24×24<br>2026.05</div>
</div>
<div class="grid">
  <div class="card lt">
    <h2>A · 墨块实心</h2>
    <div class="sub">实心几何 + 2px 圆头线 · 层级靠填充与留白</div>
    ${tiles(A, tabs, 'c5')}
    ${tiles(A, cats.slice(0, 5), 'c5')}
    <div class="src">Direction A · Glance × Editorial · 24 Grid</div>
  </div>
  <div class="card lt">
    <h2>B · 发丝刻度</h2>
    <div class="sub">1.2–1.6px 细线 + 实心点 · 点与刻度是图表本体</div>
    ${tiles(B, tabs, 'c5')}
    ${tiles(B, cats.slice(0, 5), 'c5')}
    <div class="src">Direction B · Lupi Editorial · 24 Grid</div>
  </div>
  <div class="card dark wide">
    <h2>暗卡反转 · 纸色为墨</h2>
    <div class="sub">暗底 #1C1C1A 上，图标翻转为纸色 #F0EFEB · 灰阶 ladder 由暗向亮</div>
    ${tiles(A, tabs, 'c6')}
    ${tiles(A, ['add', 'search', 'camera', 'mic', 'filter', 'export'], 'c6', true)}
    <div class="src">Dark Card · Inverted Mono · One Dark Card Per Screen</div>
  </div>
  <div class="card wide lt">
    <h2>网格与笔画</h2>
    <div class="sub">全部落在 24×24 网格 · 主笔画 2px 圆头 · 次级细节用 ladder 4 级灰 #B0AFA9 发丝</div>
    <div class="specrow">
      <div class="spec">
        <h3>24 × 24 网格</h3>
        <div class="griddemo">${A.home}</div>
        <p>单位 1 = 1/24 画布；图形沿 2 单位网格对齐，四角留 3 单位安全区。</p>
      </div>
      <div class="spec">
        <h3>笔画层级</h3>
        <div class="strokes">
          <div class="row"><svg width="120" height="4" viewBox="0 0 120 4"><line x1="2" y1="2" x2="118" y2="2" stroke="#1C1C1A" stroke-width="4" stroke-linecap="round"/></svg><span>主笔画 2–2.5px</span></div>
          <div class="row"><svg width="120" height="4" viewBox="0 0 120 4"><line x1="2" y1="2" x2="118" y2="2" stroke="#1C1C1A" stroke-width="1.7" stroke-linecap="round"/></svg><span>轮廓 1.6–1.7px</span></div>
          <div class="row"><svg width="120" height="4" viewBox="0 0 120 4"><line x1="2" y1="2" x2="118" y2="2" stroke="#B0AFA9" stroke-width="1.2" stroke-linecap="round"/></svg><span>发丝细节 1.2px · #B0AFA9</span></div>
        </div>
        <p>圆头圆角（stroke-linecap: round）；无描边卡片、无投影、无渐变。</p>
      </div>
      <div class="spec">
        <h3>灰阶 ladder</h3>
        <div class="ladder">
          ${['#1C1C1A', '#4A4944', '#6A6963', '#8F8E88', '#B0AFA9', '#C6C5BF', '#DEDDD6'].map(c => `<div class="chip" style="background:${c}"></div>`).join('')}
        </div>
        <div class="hex">${['#1C1C1A', '#4A4944', '#6A6963', '#8F8E88', '#B0AFA9', '#C6C5BF', '#DEDDD6'].map(c => `<span>${c.replace('#', '')}</span>`).join('')}</div>
        <p>最重要 = 最黑；图标实体只用 1 级墨色，次级细节最多退到 4 级灰。</p>
      </div>
    </div>
    <div class="src">MONO GRID · STROKE SCALE · GRAY LADDER</div>
  </div>
</div>`;

/* ── 2 · Full library in Direction A ──────────────────────────── */
const actions = ['add', 'search', 'camera', 'mic', 'filter', 'export'];
const libraryBody = `
<div class="top">
  <div>
    <h1>CoinFlow 图标库 · 方向 A 全量示意</h1>
    <div class="lede">导航 5 枚沿用 AppTab（首页 / 账单 / AA / 统计 / 我的），分类 10 枚覆盖默认支出与收入分类，操作 6 枚覆盖记账核心动作，外加 CoinFlow 品牌标。全部 24×24 网格、无底色。</div>
  </div>
  <div class="meta">COINFLOW ICON LIBRARY<br>DIRECTION A · 22 ICONS<br>24×24 · MONO</div>
</div>
<div class="grid">
  <div class="card lt">
    <h2>导航 · 5 枚</h2>
    <div class="sub">底栏 24px · 选中态反转墨色胶囊</div>
    ${tiles(A, tabs, 'c5')}
    <div class="src">TAB BAR · HOME / RECORDS / SPLIT / STATS / ME</div>
  </div>
  <div class="card lt">
    <h2>操作 · 6 枚</h2>
    <div class="sub">主操作 28px · 行内操作 20px</div>
    ${tiles(A, actions, 'c5')}
    <div class="src">ACTIONS · ADD / SEARCH / OCR / VOICE / FILTER / EXPORT</div>
  </div>
  <div class="card lt wide">
    <h2>分类 · 10 枚</h2>
    <div class="sub">默认支出（餐饮 / 交通 / 购物 / 住房 / 娱乐 / 医疗 / 教育）与收入（工资 / 转账 / 其他）</div>
    ${tiles(A, cats, 'c10')}
    <div class="src">CATEGORIES · DEFAULT EXPENSE &amp; INCOME PRESETS</div>
  </div>
  <div class="card lt">
    <h2>品牌标</h2>
    <div class="sub">C = Coin + Flow，实心圆点作硬币，开口圆环作流向</div>
    <div style="display:flex;align-items:center;gap:24px;margin-top:26px">
      <div class="icbox lt" style="width:96px;height:96px">${A.brand}</div>
      <div style="display:flex;align-items:center;gap:10px">
        <div class="icbox lt" style="width:40px;height:40px">${A.brand}</div>
        <span style="font-size:20px;font-weight:800;letter-spacing:-.02em">CoinFlow</span>
      </div>
    </div>
    <div class="src">BRAND MARK · APP ICON &amp; HEADER</div>
  </div>
  <div class="card lt">
    <h2>尺寸阶梯</h2>
    <div class="sub">56 / 36 / 24 / 16px 下的辨识度</div>
    <div style="display:flex;align-items:flex-end;gap:26px;margin-top:26px">
      ${[[56, 'stats'], [36, 'camera'], [24, 'salary'], [16, 'food']].map(([s, k]) => `<div style="display:flex;flex-direction:column;align-items:center;gap:8px"><div class="icbox lt" style="width:${s}px;height:${s}px"><svg viewBox="0 0 24 24" style="width:${s}px;height:${s}px">${A[k].replace(/^<svg[^>]*>|<\/svg>$/g, '')}</svg></div><div class="en" style="margin:0">${s}PX</div></div>`).join('')}
    </div>
    <div class="src">OPTICAL SIZES · 16PX FLOOR</div>
  </div>
  <div class="card dark wide">
    <h2>暗卡 · 底栏与操作</h2>
    <div class="sub">暗底 #1C1C1A · 纸色墨 #F0EFEB · 发丝 #6A6963</div>
    ${tiles(A, tabs, 'c5', true)}
    ${tiles(A, actions, 'c6', true)}
    <div class="src">DARK SURFACE · INVERTED LADDER</div>
  </div>
</div>`;

/* ── 3 · UI context ───────────────────────────────────────────── */
const phoneCss = `
.ctx{display:flex;gap:52px;align-items:flex-start;margin-top:8px}
.phonewrap{background:#1C1C1A;border-radius:56px;padding:12px;flex:0 0 auto}
.screen{width:372px;height:806px;background:var(--bg);border-radius:44px;overflow:hidden;display:flex;flex-direction:column;position:relative}
.status{display:flex;justify-content:space-between;align-items:center;padding:16px 28px 0;font-size:12px;font-weight:700}
.sig{display:flex;gap:4px;align-items:center}
.sig i{display:block;width:4px;height:4px;border-radius:99px;background:var(--ink)}
.sig i:nth-child(2){opacity:.65}.sig i:nth-child(3){opacity:.35}
.content{padding:12px 26px 0;flex:1;display:flex;flex-direction:column}
.appbar{display:flex;align-items:center;gap:9px}
.appbar .mark{width:24px;height:24px;color:var(--ink)}
.appbar .name{font-size:18px;font-weight:800;letter-spacing:-.02em}
.appbar .act{margin-left:auto;width:20px;height:20px;color:var(--ink)}
.kicker{font-size:8.5px;font-weight:600;letter-spacing:.09em;color:var(--muted);text-transform:uppercase;margin-top:18px}
.balance{margin-top:5px}
.balance .lab{font-size:10.5px;color:var(--muted)}
.balance .num{font-size:46px;font-weight:800;letter-spacing:-.035em;line-height:1.12;font-variant-numeric:tabular-nums;display:flex;align-items:baseline;gap:3px}
.balance .num .sign{font-size:22px;font-weight:700;color:var(--muted);letter-spacing:0}
.balance .num .cur{font-size:22px;font-weight:700;color:var(--muted);letter-spacing:0}
.kpis{display:grid;grid-template-columns:1fr 1fr 1fr;border-top:1px solid var(--grid);border-bottom:1px solid var(--grid);margin-top:16px;padding:11px 0}
.kpi{padding-left:12px;border-left:1px solid var(--grid)}
.kpi:first-child{border-left:0;padding-left:0}
.kpi .k{font-size:8.5px;font-weight:600;letter-spacing:.08em;color:var(--muted);text-transform:uppercase}
.kpi .v{font-size:15px;font-weight:800;margin-top:2px;font-variant-numeric:tabular-nums;letter-spacing:-.01em}
.quick{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:18px}
.qcard{border:1px solid var(--grid);border-radius:22px;padding:14px 15px 12px;display:flex;flex-direction:column}
.qcard .qi{width:28px;height:28px;color:var(--ink)}
.qcard .qt{font-size:13.5px;font-weight:700;margin-top:10px;letter-spacing:-.01em}
.qcard .qs{font-size:10px;color:var(--muted);margin-top:2px}
.qcard .qf{font-size:8.5px;color:var(--faint);margin-top:14px;letter-spacing:.02em}
.recent{margin-top:18px;display:flex;flex-direction:column;flex:1}
.recent .rh{display:flex;justify-content:space-between;align-items:baseline;padding-bottom:8px}
.recent .rt{font-size:13.5px;font-weight:700;letter-spacing:-.01em}
.recent .ra{font-size:9px;color:var(--muted);letter-spacing:.08em;text-transform:uppercase}
.row{display:flex;align-items:center;gap:11px;padding:11px 0;border-top:1px solid var(--grid)}
.row .ri{width:22px;height:22px;color:var(--ink);flex:0 0 auto}
.row .rm{flex:1;min-width:0}
.row .rn{font-size:13px;font-weight:600;letter-spacing:-.01em}
.row .rs{font-size:9.5px;color:var(--muted);margin-top:2px}
.row .rv{font-size:13px;font-weight:700;font-variant-numeric:tabular-nums;letter-spacing:-.01em}
.tabbar{border-top:1px solid var(--grid);padding:9px 12px 8px;display:flex;align-items:flex-end}
.tab{flex:1;display:flex;flex-direction:column;align-items:center;gap:3px}
.tab .pill{width:50px;height:28px;border-radius:99px;display:flex;align-items:center;justify-content:center;color:var(--muted)}
.tab .pill svg{width:20px;height:20px}
.tab.sel .pill{background:var(--ink);color:var(--bg)}
.tab .tl{font-size:8.5px;font-weight:600;color:var(--muted);letter-spacing:.02em}
.tab.sel .tl{color:var(--ink);font-weight:700}
.homebar{width:112px;height:4px;border-radius:99px;background:var(--ink);margin:8px auto 8px}
.notes{flex:1;padding-top:6px}
.notes h2{font-size:17px;font-weight:800;letter-spacing:-.02em}
.notes .nsub{font-size:11.5px;color:var(--muted);line-height:1.65;margin-top:6px}
.note{border-top:1px solid var(--grid);padding:16px 0;display:flex;gap:14px}
.note .no{font-size:9px;font-weight:600;letter-spacing:.08em;color:var(--faint);padding-top:2px;flex:0 0 22px}
.note h3{font-size:12.5px;font-weight:700;letter-spacing:-.01em}
.note p{font-size:10.5px;color:var(--muted);line-height:1.65;margin-top:4px}
.note code{font-family:'Inter',sans-serif;font-size:9.5px;color:var(--ink);background:var(--grid);border-radius:4px;padding:1px 4px}
.notechips{display:flex;gap:6px;margin-top:10px}
.notechips i{width:26px;height:26px;border-radius:7px;display:block}
`;

const phoneBody = `
<div class="top">
  <div>
    <h1>CoinFlow × Lieflat Mono · 界面语境示意</h1>
    <div class="lede">把 lieflat-charts 的 Mono 语法整页移植进 App：纸灰底、炭黑墨、发丝分隔线、Inter 800 数字。图标使用方向 A，选中态反转墨色胶囊；收支不再用红绿，靠正负号与字重区分。</div>
  </div>
  <div class="meta">CONTEXT MOCK<br>HOME · 2026.05<br>MONO ONLY</div>
</div>
<div class="ctx">
  <div class="phonewrap">
    <div class="screen lt">
      <div class="status"><span>9:41</span><span class="sig"><i></i><i></i><i></i></span></div>
      <div class="content">
        <div class="appbar">
          <div class="mark">${A.brand}</div>
          <span class="name">CoinFlow</span>
          <div class="act">${A.filter}</div>
        </div>
        <div class="kicker">一句话，一张图，一笔账 · 2026.05</div>
        <div class="balance">
          <div class="lab">本月净增</div>
          <div class="num"><span class="sign">+</span><span class="cur">¥</span>3,476</div>
        </div>
        <div class="kpis">
          <div class="kpi"><div class="k">收入</div><div class="v">¥8,100</div></div>
          <div class="kpi"><div class="k">支出</div><div class="v">-¥4,624</div></div>
          <div class="kpi"><div class="k">今日</div><div class="v">3 笔</div></div>
        </div>
        <div class="quick">
          <div class="qcard">
            <div class="qi">${A.camera}</div>
            <div class="qt">截图记账</div>
            <div class="qs">OCR 自动识别</div>
            <div class="qf">敲背两次 / 选相册</div>
          </div>
          <div class="qcard">
            <div class="qi">${A.mic}</div>
            <div class="qt">语音记账</div>
            <div class="qs">一句话多笔</div>
            <div class="qf">长按 / 说一句</div>
          </div>
        </div>
        <div class="recent">
          <div class="rh"><span class="rt">最近记录</span><span class="ra">全部</span></div>
          <div class="row">
            <div class="ri">${A.food}</div>
            <div class="rm"><div class="rn">公司食堂</div><div class="rs">12:38 · 语音</div></div>
            <div class="rv">-¥38</div>
          </div>
          <div class="row">
            <div class="ri">${A.transport}</div>
            <div class="rm"><div class="rn">打车上班</div><div class="rs">08:15 · 语音</div></div>
            <div class="rv">-¥26</div>
          </div>
          <div class="row">
            <div class="ri">${A.shopping}</div>
            <div class="rm"><div class="rn">便利店</div><div class="rs">07:42 · 手动</div></div>
            <div class="rv">-¥18</div>
          </div>
        </div>
      </div>
      <div class="tabbar">
        <div class="tab sel"><div class="pill">${A.home}</div><div class="tl">首页</div></div>
        <div class="tab"><div class="pill">${A.records}</div><div class="tl">账单</div></div>
        <div class="tab"><div class="pill">${A.aa}</div><div class="tl">AA</div></div>
        <div class="tab"><div class="pill">${A.stats}</div><div class="tl">统计</div></div>
        <div class="tab"><div class="pill">${A.me}</div><div class="tl">我的</div></div>
      </div>
      <div class="homebar"></div>
    </div>
  </div>
  <div class="notes">
    <h2>界面语言转译</h2>
    <div class="nsub">lieflat-charts 的 Mono 语法是「纸灰 + 炭黑 + 7 级灰阶」。移到 App 里以后，颜色褪去，信息层级只由字重、明度、留白和发丝线承担。</div>
    <div class="note"><div class="no">01</div><div><h3>图标</h3><p>24×24 网格，实心墨块为主、发丝只作次级细节。底部 Tab 选中态反转成 <code>#1C1C1A</code> 胶囊、图标变纸色；未选中退到 <code>#8F8E88</code>。</p></div></div>
    <div class="note"><div class="no">02</div><div><h3>数字</h3><p>Inter 800、等宽数字、负字距。货币符号与正负号缩到 0.45× 并退成 <code>#8F8E88</code>，数字本体保持最黑。收支不用红绿，只看符号和字重。</p></div></div>
    <div class="note"><div class="no">03</div><div><h3>卡片与分隔</h3><p>圆角 24、无阴影、无渐变。只靠留白和 1px <code>#DEDDD6</code> 发丝线分区；卡片底色与页面同为纸灰，不叠第二层底色。</p></div></div>
    <div class="note"><div class="no">04</div><div><h3>动效</h3><p>沿用 token 的 <code>quarticOut</code> 快进快停，不弹跳；<code>prefers-reduced-motion</code> 下全部降级为静态。</p></div></div>
    <div class="note"><div class="no">05</div><div><h3>灰阶 ladder</h3><div class="notechips">${['#1C1C1A', '#4A4944', '#6A6963', '#8F8E88', '#B0AFA9', '#C6C5BF', '#DEDDD6'].map(c => `<i style="background:${c}"></i>`).join('')}</div></div></div>
  </div>
</div>`;

writeFileSync(join(here, 'icon-styles.html'), page('CoinFlow 图标方向 · Lieflat Mono', stylesBody));
writeFileSync(join(here, 'icon-library.html'), page('CoinFlow 图标库 · Lieflat Mono', libraryBody));
writeFileSync(join(here, 'ui-context.html'), page('CoinFlow 界面语境 · Lieflat Mono', phoneBody, phoneCss));
console.log('written: icon-styles.html, icon-library.html, ui-context.html');
