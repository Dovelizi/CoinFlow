// CoinFlow × Lieflat Mono — color mode & presentation mode icon studies
// Generates color-icons.html + presentation-icons.html (then Chrome screenshots).
import fs from 'node:fs';
import { A, LABELS } from './icons.mjs';

const THEMES = {
  porcelain: {
    zh: '青瓷蓝', en: 'PORCELAIN', slug: 'porcelain',
    logic: '单色相蓝阶 · 明度 = 数值（唯一序数维度）',
    note: '加墨执行：主色 #334EAC 承担数据 · 深蓝 #081F5C 做文字与重点 · 发丝 #7096D1（线宽 ×1.8） · 第四段淡蓝 #BAD6EB。只有蓝一个色相，明度就是数值。',
    bg: '#F7F2EB', txt: '#081F5C', mut: 'rgba(8,31,92,.60)', line: 'rgba(8,31,92,.16)',
    data: '#334EAC', data2: '#7096D1', faintdata: '#BAD6EB', hero: '#081F5C',
    cat4: ['#081F5C', '#334EAC', '#7096D1', '#BAD6EB'],
    iconMain: '#081F5C', iconHair: '#7096D1', heroIcon: '#081F5C',
    swatches: [
      ['BG', 'F7F2EB', '#F7F2EB'], ['TXT', '081F5C', '#081F5C'], ['DATA', '334EAC', '#334EAC'],
      ['DATA2', '7096D1', '#7096D1'], ['FAINT', 'BAD6EB', '#BAD6EB'], ['HERO', '081F5C', '#081F5C'],
    ],
    heroNote: 'HERO = 深蓝，重点不另开色相',
  },
  palm: {
    zh: '椰林绿', en: 'PALM', slug: 'palm',
    logic: '类目绿阶 · 色相 = 类目 · 琥珀只给唯一主角',
    note: '加墨执行：类目用绿阶 CAT4（#43593B / #77835A / #ACAD79 / #F2D17E）· 文字深棕 #58402E · 琥珀 #D4A017 只出现在唯一主角图标（记一笔），不充当普通类目色。',
    bg: '#F0EFEB', txt: '#58402E', mut: 'rgba(88,64,46,.60)', line: 'rgba(88,64,46,.16)',
    data: '#43593B', data2: '#77835A', faintdata: '#ACAD79', hero: '#D4A017',
    cat4: ['#43593B', '#77835A', '#ACAD79', '#F2D17E'],
    iconMain: '#43593B', iconHair: '#77835A', heroIcon: '#D4A017',
    swatches: [
      ['BG', 'F0EFEB', '#F0EFEB'], ['TXT', '58402E', '#58402E'], ['DATA', '43593B', '#43593B'],
      ['DATA2', '77835A', '#77835A'], ['FAINT', 'ACAD79', '#ACAD79'], ['HERO', 'D4A017', '#D4A017'],
    ],
    heroNote: 'HERO = 琥珀，唯一强调（记一笔）',
  },
  wire: {
    zh: '编辑部红', en: 'WIRE', slug: 'wire',
    logic: '灰阶 + 单一荧光橙 · 每图一个主角',
    note: '加墨执行：所有结构用墨与灰阶（#22211F / #8F8E86 / #C0BFB7，线宽 ×1.8）· 荧光橙 #F5572F 每个视图只给一个主角（记一笔 / 环图第一段）；其余全部退回灰阶。',
    bg: '#F0F0EE', txt: '#1F1E1C', mut: 'rgba(31,30,28,.60)', line: 'rgba(31,30,28,.16)',
    data: '#22211F', data2: '#8F8E86', faintdata: '#C0BFB7', hero: '#F5572F',
    cat4: ['#F5572F', '#22211F', '#8F8E86', '#C0BFB7'],
    iconMain: '#22211F', iconHair: '#8F8E86', heroIcon: '#F5572F',
    swatches: [
      ['BG', 'F0F0EE', '#F0F0EE'], ['TXT', '1F1E1C', '#1F1E1C'], ['DATA', '22211F', '#22211F'],
      ['DATA2', '8F8E86', '#8F8E86'], ['FAINT', 'C0BFB7', '#C0BFB7'], ['HERO', 'F5572F', '#F5572F'],
    ],
    heroNote: 'HERO = 荧光橙，唯一主角（记一笔）',
  },
};

const ICON_KEYS = ['home', 'records', 'aa', 'stats', 'me', 'food', 'transport', 'shopping', 'fun', 'add'];

const iconCell = (key, { hero = false } = {}) => `
  <div class="ic${hero ? ' hero' : ''}">
    <div class="glyph">${A[key]}</div>
    <div class="cn">${LABELS[key][0]}</div>
    <div class="en">${LABELS[key][1]}</div>
  </div>`;

/* ───────────────────────── color-icons.html ───────────────────────── */

const COLOR_CSS = `
:root{
  --bg:#F0EFEB; --ink:#1C1C1A; --muted:#8F8E88; --faint:#C6C5BF; --grid:#DEDDD6;
}
*{margin:0;padding:0;box-sizing:border-box}
html{-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility}
body{background:var(--bg);color:var(--ink);font-family:'Inter','PingFang SC','Hiragino Sans GB',sans-serif;padding:40px 48px 46px}
.page{max-width:1340px;margin:0 auto}
.top{display:flex;justify-content:space-between;align-items:flex-start;gap:24px;margin-bottom:22px}
h1{font-size:30px;font-weight:800;letter-spacing:-.01em}
.lede{font-size:13px;line-height:1.78;color:var(--muted);max-width:900px;margin-top:10px}
.meta{font-size:9px;line-height:1.9;letter-spacing:.16em;color:var(--faint);text-align:right;white-space:nowrap;padding-top:4px}
.rulebar{display:flex;flex-wrap:wrap;border:1px solid var(--grid);border-radius:16px;background:#F7F7F4;margin-bottom:20px;overflow:hidden}
.rulebar .r{flex:1 1 0;min-width:190px;padding:12px 16px;border-right:1px solid var(--grid);display:flex;gap:10px;align-items:baseline}
.rulebar .r:last-child{border-right:none}
.rulebar .no{font-size:9px;letter-spacing:.12em;color:var(--faint)}
.rulebar b{font-size:11px;font-weight:700;letter-spacing:.02em}
.rulebar span.t{font-size:10px;color:var(--muted);line-height:1.5}
.theme{
  position:relative;border-radius:24px;padding:26px 28px 24px;margin-bottom:18px;
  background:var(--tbg);color:var(--ttxt);border:1px solid var(--tline);
  --ink:var(--tdata); --muted:var(--tmut); --faint:var(--tfaint); --grid:var(--tline);
  --L1:var(--tcat1); --L3:var(--tcat2); --L4:var(--tcat3); --L7:var(--tcat4);
}
.theme.porcelain{--tbg:#F7F2EB;--ttxt:#081F5C;--tmut:rgba(8,31,92,.60);--tline:rgba(8,31,92,.16);--tdata:#334EAC;--tdata2:#7096D1;--tfaint:#BAD6EB;--thero:#081F5C;--tcat1:#081F5C;--tcat2:#334EAC;--tcat3:#7096D1;--tcat4:#BAD6EB;--ticon:#081F5C;--ticonhair:#7096D1;--theroicon:#081F5C}
.theme.palm{--tbg:#F0EFEB;--ttxt:#58402E;--tmut:rgba(88,64,46,.60);--tline:rgba(88,64,46,.16);--tdata:#43593B;--tdata2:#77835A;--tfaint:#ACAD79;--thero:#D4A017;--tcat1:#43593B;--tcat2:#77835A;--tcat3:#ACAD79;--tcat4:#F2D17E;--ticon:#43593B;--ticonhair:#77835A;--theroicon:#D4A017}
.theme.wire{--tbg:#F0F0EE;--ttxt:#1F1E1C;--tmut:rgba(31,30,28,.60);--tline:rgba(31,30,28,.16);--tdata:#22211F;--tdata2:#8F8E86;--tfaint:#C0BFB7;--thero:#F5572F;--tcat1:#F5572F;--tcat2:#22211F;--tcat3:#8F8E86;--tcat4:#C0BFB7;--ticon:#22211F;--ticonhair:#8F8E86;--theroicon:#F5572F}
.thead{display:flex;align-items:flex-start;gap:20px;flex-wrap:wrap}
.brandmark{display:flex;align-items:center;gap:8px;color:var(--ttxt);padding-top:2px}
.brandmark svg{width:30px;height:30px}
.brandmark span{font-size:13px;font-weight:700;letter-spacing:-.01em}
.tname h2{font-family:'Songti SC','Noto Serif SC','Source Han Serif SC',serif;font-size:24px;font-weight:700;letter-spacing:.01em;display:flex;align-items:baseline;gap:10px}
.tname h2 em{font-style:normal;font-family:'Inter',sans-serif;font-size:10px;font-weight:600;letter-spacing:.16em;color:var(--tmut)}
.tname p{font-size:11px;line-height:1.7;color:var(--tmut);margin-top:5px;max-width:470px}
.swatches{margin-left:auto;display:flex;gap:6px;padding-top:2px}
.sw{width:58px}
.sw i{display:block;height:26px;border-radius:7px;border:1px solid rgba(0,0,0,.08)}
.sw b{display:block;font-size:7px;font-weight:700;letter-spacing:.1em;color:var(--tmut);margin-top:4px}
.sw span{display:block;font-size:7.5px;letter-spacing:.02em;color:var(--tmut);font-variant-numeric:tabular-nums;margin-top:1px}
.tbody{display:grid;grid-template-columns:1.22fr 1fr 1fr;gap:22px;align-items:center;margin-top:18px;padding-top:18px;border-top:1px solid var(--tline)}
.iconset{--muted:var(--tmut);--faint:var(--ticonhair);--hair:var(--ticonhair);--slot:var(--tbg);display:grid;grid-template-columns:repeat(5,1fr);gap:10px 6px}
.ic{display:flex;flex-direction:column;align-items:center;text-align:center}
.ic .glyph{width:30px;height:30px;color:var(--ticon);display:flex;align-items:center;justify-content:center}
.ic .glyph svg{width:30px;height:30px}
.ic.hero .glyph{color:var(--theroicon)}
.ic .cn{font-size:10px;font-weight:600;margin-top:5px;color:var(--ttxt);letter-spacing:.02em}
.ic .en{font-size:7px;color:var(--tmut);letter-spacing:.1em;margin-top:2px}
.ic.hero .cn::after{content:'';display:inline-block;width:5px;height:5px;border-radius:50%;background:var(--theroicon);margin-left:4px;vertical-align:1px}
/* color-mode ink rule: hairline detail strokes get ×1.8 boost */
.iconset svg [stroke="var(--hair)"]{stroke-width:2}
.chartbox{border-left:1px solid var(--tline);padding-left:18px;min-width:0}
.chartbox .ch{display:flex;justify-content:space-between;align-items:baseline;font-size:10px;font-weight:600;margin-bottom:4px}
.chartbox .ch em{font-style:normal;font-size:7px;letter-spacing:.12em;color:var(--tmut);font-weight:500}
.chartbox .chart{max-width:290px}
.chartbox .cv{width:100%;display:block}
.theme .chart text{fill:var(--tmut)}
.theme .chart text[font-weight="800"]{fill:var(--ttxt)}
.tnote{font-size:10px;line-height:1.65;color:var(--tmut);margin-top:16px;padding-top:12px;border-top:1px solid var(--tline);display:flex;justify-content:space-between;gap:20px}
.tnote b{color:var(--ttxt);font-weight:600}
.foot{display:flex;justify-content:space-between;gap:20px;font-size:9.5px;color:var(--faint);letter-spacing:.06em;margin-top:22px}
@media (max-width:900px){.tbody{grid-template-columns:1fr}.chartbox{border-left:none;padding-left:0;border-top:1px solid var(--tline);padding-top:14px}.swatches{margin-left:0}}
`;

const colorHtml = `<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<title>CoinFlow × Lieflat Mono · 多色模式图标</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<style>${COLOR_CSS}</style>
</head>
<body>
<div class="page">
  <header class="top">
    <div>
      <h1>CoinFlow × Lieflat Mono · 多色模式图标</h1>
      <div class="lede">按 color-presets.js 的三套预设（青瓷蓝 / 椰林绿 / 编辑部红）重绘同一套 24×24 图标与数据图形。几何与 Mono 稿完全一致，只替换颜色变量，并执行彩色规则：发丝线宽 ×1.8、透明度地板 .85、每图至少 3 个色阶、颜色必须连接真实维度、强调色每图只给一个主角。</div>
    </div>
    <div class="meta">COLOR MODE<br>ICON STUDY · 24×24<br>2026.05</div>
  </header>

  <div class="rulebar">
    <div class="r"><span class="no">01</span><div><b>线宽 ×1.8</b><br><span class="t">发丝细节加粗，放大后不吃掉层级</span></div></div>
    <div class="r"><span class="no">02</span><div><b>透明度地板 .85</b><br><span class="t">彩色下不靠透明度省墨，先变实</span></div></div>
    <div class="r"><span class="no">03</span><div><b>每图 ≥ 3 色阶</b><br><span class="t">只用 1–2 色就退回灰阶 / Mono</span></div></div>
    <div class="r"><span class="no">04</span><div><b>一图一主角</b><br><span class="t">HERO 只出现一次，其余让位</span></div></div>
    <div class="r"><span class="no">05</span><div><b>颜色 = 真实维度</b><br><span class="t">明度接数值；色相接类目；>6 类目退回 Mono</span></div></div>
  </div>

  ${Object.values(THEMES).map(t => `
  <section class="theme ${t.slug}">
    <div class="thead">
      <div class="brandmark">${A.brand}<span>CoinFlow</span></div>
      <div class="tname">
        <h2>${t.zh}<em>${t.en} · ${t.slug}</em></h2>
        <p>${t.logic}</p>
      </div>
      <div class="swatches">
        ${t.swatches.map(([role, hex, color]) => `<div class="sw"><i style="background:${color}"></i><b>${role}</b><span>#${hex}</span></div>`).join('')}
      </div>
    </div>
    <div class="tbody">
      <div class="iconset">
        ${ICON_KEYS.map(k => iconCell(k, { hero: k === 'add' })).join('')}
      </div>
      <div class="chartbox">
        <div class="ch"><span>分类占比 · 刻度环</span><em>TICK DONUT</em></div>
        <div class="chart" data-chart="donut"></div>
      </div>
      <div class="chartbox">
        <div class="ch"><span>日支出趋势 · 发丝折线</span><em>HAIRLINE TREND</em></div>
        <div class="chart" data-chart="trend"></div>
      </div>
    </div>
    <div class="tnote"><span>${t.note}</span><span><b>${t.heroNote}</b></span></div>
  </section>`).join('')}

  <div class="foot">
    <span>COLOR PRESETS · PORCELAIN / PALM / WIRE · INK BOOST (STROKE ×1.8, OPACITY FLOOR .85)</span>
    <span>2026.05 · COINFLOW</span>
  </div>
</div>
<script src="stats-client.js"></script>
</body>
</html>`;

/* ───────────────────────── presentation-icons.html ───────────────────────── */

const ringTicks = () => {
  const lines = [];
  const cx = 180, cy = 180;
  for (let i = 0; i < 72; i++) {
    const deg = i * 5;
    const len = i === 0 ? 24 : i % 6 === 0 ? 17 : 9;
    const r1 = 164, r2 = 164 + len;
    const a = (deg - 90) * Math.PI / 180;
    const x1 = cx + r1 * Math.cos(a), y1 = cy + r1 * Math.sin(a);
    const x2 = cx + r2 * Math.cos(a), y2 = cy + r2 * Math.sin(a);
    const stroke = i === 0 ? 'var(--c-hero)' : i % 6 === 0 ? 'var(--c-data2)' : 'var(--c-faint)';
    const sw = i === 0 ? 4 : i % 6 === 0 ? 2.6 : 1.9;
    lines.push(`<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="${stroke}" stroke-width="${sw}" stroke-linecap="round" style="animation-delay:${(i * 6)}ms"/>`);
  }
  return `<svg class="tickring" viewBox="0 0 360 360" aria-hidden="true">${lines.join('')}</svg>`;
};

const spark = (d) => `<svg class="spark" viewBox="0 0 160 34" preserveAspectRatio="none" aria-hidden="true"><path d="${d}" pathLength="1" fill="none" stroke="var(--c-data2)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

const SPARKS = [
  'M2 26 L22 22 L42 24 L62 16 L82 18 L102 11 L122 13 L142 7 L158 6',
  'M2 24 L22 20 L42 22 L62 15 L82 17 L102 12 L122 13 L142 9 L158 8',
  'M2 10 L22 14 L42 12 L62 19 L82 17 L102 22 L122 20 L142 25 L158 24',
  'M2 22 L22 18 L42 20 L62 14 L82 16 L102 17 L122 12 L142 14 L158 10',
];

const METRICS = [
  ['stats', '本月净增', '+¥', 3476, '↑ 12.4% 较上月', true],
  ['salary', '收入', '¥', 8100, '↑ 8.1% 较上月', false],
  ['shopping', '支出', '¥', 4624, '↓ 3.2% 较上月', false],
  ['records', '笔数', '', 86, '日均 2.8 笔', false],
];

const slideCover = (slug) => `
<div class="canvas ${slug}">
  <div class="cover-top">
    <span class="eyebrow">COINFLOW · 月度账本</span>
    <span class="pno">P01 · 2026.05</span>
  </div>
  <div class="cover-body">
    <div class="cover-copy">
      <div class="serif cover-title">钱的去向，<br>一目了然。</div>
      <div class="cover-sub">五月净增 <b>+¥3,476</b>，每一笔都可回溯。</div>
    </div>
    <div class="cover-mark ppop">
      ${ringTicks()}
      <div class="brandbig">${A.brand}</div>
    </div>
  </div>
  <div class="foot"><span>示例数据 · CoinFlow 2026 年 5 月</span><span>01</span></div>
</div>`;

const slideBig = (slug) => `
<div class="canvas ${slug}">
  <div class="cover-top">
    <span class="eyebrow">P05 · 大数字结论</span>
    <span class="pno">2026.05</span>
  </div>
  <div class="bigbody">
    <div class="big-copy">
      <div class="serif big-title">五月，<br>净增。</div>
      <div class="big-note">收入 ¥8,100，支出 ¥4,624。<br>最近三个月中最高的一次。</div>
    </div>
    <div class="big-side">
      <div class="big-ic ppop">${A.stats}</div>
      <div class="bignum" data-count data-target="3476" data-prefix="+¥" data-dur="900">+¥3,476</div>
      <div class="bigdelta">↑ 12.4% · 较上月 +¥382</div>
    </div>
  </div>
  <div class="foot"><span>示例数据 · CoinFlow 2026 年 5 月</span><span>05</span></div>
</div>`;

const slideMetrics = (slug) => {
  let n = 0;
  return `
<div class="canvas ${slug}">
  <div class="metrics-head">
    <div class="serif metrics-title">五月概览</div>
    <div class="eyebrow">MONTHLY PULSE / 2026.05</div>
  </div>
  <div class="metrics">
    ${METRICS.map(([icon, label, prefix, target, delta, hero], i) => {
      const d = SPARKS[i];
      n++;
      return `
      <div class="metric${hero ? ' hero' : ''}">
        <div class="m-ic ppop" style="animation-delay:${80 + i * 45}ms">${A[icon]}</div>
        <div class="m-label">${label}</div>
        <div class="m-val" data-count data-target="${target}" data-prefix="${prefix}" data-dur="900">${prefix}${target.toLocaleString('en-US')}</div>
        <div class="m-delta">${delta}</div>
        <div class="m-spark">${spark(d)}</div>
      </div>`;
    }).join('')}
  </div>
  <div class="foot"><span>示例数据 · CoinFlow 2026 年 5 月</span><span>06</span></div>
</div>`;
};

const PRES_CSS = `
:root{--bg:#F0EFEB;--ink:#1C1C1A;--muted:#8F8E88;--faint:#C6C5BF;--grid:#DEDDD6}
*{margin:0;padding:0;box-sizing:border-box}
html{-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility}
body{background:var(--bg);color:var(--ink);font-family:'Inter','PingFang SC','Hiragino Sans GB',sans-serif;padding:40px 48px 46px}
.page{max-width:1340px;margin:0 auto}
.top{display:flex;justify-content:space-between;align-items:flex-start;gap:24px;margin-bottom:22px}
h1{font-size:30px;font-weight:800;letter-spacing:-.01em}
.lede{font-size:13px;line-height:1.78;color:var(--muted);max-width:920px;margin-top:10px}
.meta{font-size:9px;line-height:1.9;letter-spacing:.16em;color:var(--faint);text-align:right;white-space:nowrap;padding-top:4px}
.spec{border:1px solid var(--grid);background:#F7F7F4;border-radius:24px;padding:24px 28px;display:grid;grid-template-columns:520px 1fr;gap:36px;margin-bottom:24px}
.spec h3,.sechead h3{font-size:15px;font-weight:700;letter-spacing:-.01em}
.spec .sub{font-size:10px;color:var(--muted);line-height:1.6;margin-top:4px}
.ladder{display:flex;align-items:flex-end;gap:26px;margin-top:20px;padding-bottom:14px;border-bottom:1px solid var(--grid)}
.ladder .li{display:flex;flex-direction:column;align-items:flex-start;gap:0}
.ladder .lb{display:flex;align-items:center;justify-content:flex-start;color:var(--ink)}
.ladder .lb svg{display:block}
.ladder .l1{font-size:7px;letter-spacing:.08em;color:var(--muted);margin-top:10px}
.ladder .l2{font-size:10px;font-weight:600;margin-top:3px}
.ladder .sz{font-size:22px;font-weight:800;letter-spacing:-.02em;line-height:1}
.ladder .sz small{font-size:11px;font-weight:600;color:var(--muted);margin-left:2px}
.ladder .ltext{font-size:9px;color:var(--muted);margin-top:4px;line-height:1.5}
.ladder .sep{align-self:flex-end;font-size:8px;color:var(--faint);letter-spacing:.1em;padding-bottom:6px}
.specgrid{display:grid;grid-template-columns:1fr 1fr;column-gap:28px;margin-top:14px}
.srow{display:flex;justify-content:space-between;align-items:baseline;gap:14px;border-top:1px solid var(--grid);padding:8px 0;font-size:10px}
.srow span{color:var(--muted);letter-spacing:.04em;white-space:nowrap}
.srow b{font-weight:600;text-align:right;letter-spacing:.01em}
.specfoot{grid-column:1/-1;font-size:10px;line-height:1.65;color:var(--muted);border-top:1px solid var(--grid);padding-top:12px;margin-top:10px;display:flex;justify-content:space-between;gap:18px;flex-wrap:wrap}
.sechead{display:flex;justify-content:space-between;align-items:baseline;gap:20px;margin:4px 0 12px}
.sechead p{font-size:10px;color:var(--muted);line-height:1.6}
.cols{display:grid;grid-template-columns:repeat(3,420px);justify-content:space-between;gap:16px}
.col{min-width:0}
.colhead{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin-bottom:10px}
.colhead h4{font-family:'Songti SC','Noto Serif SC','Source Han Serif SC',serif;font-size:19px;font-weight:700;letter-spacing:.01em}
.colhead em{font-style:normal;font-size:8px;letter-spacing:.14em;color:var(--muted)}
.colhead .clogic{font-size:9px;color:var(--muted);line-height:1.5;margin-top:3px}
.sblock{margin-bottom:6px}
.slabel{display:flex;justify-content:space-between;align-items:baseline;font-size:9px;color:var(--muted);letter-spacing:.04em;margin-bottom:4px}
.slabel b{color:var(--ink);font-weight:600}
.frame{width:420px;padding:6px;border:1px solid var(--grid);border-radius:13px;background:#F7F7F4}
.slide{width:406px;height:228.375px;position:relative;overflow:hidden;border-radius:8px}
.canvas{
  width:1600px;height:900px;position:absolute;inset:0;transform:scale(.25375);transform-origin:top left;
  padding:64px 72px 72px;display:flex;flex-direction:column;overflow:hidden;
  font-family:'Inter','PingFang SC','Hiragino Sans GB',sans-serif;
  background:var(--c-bg);color:var(--c-txt);
}
.canvas.porcelain{--c-bg:#F7F2EB;--c-txt:#081F5C;--c-mut:rgba(8,31,92,.60);--c-line:rgba(8,31,92,.16);--c-data:#334EAC;--c-data2:#7096D1;--c-faint:#BAD6EB;--c-hero:#081F5C}
.canvas.palm{--c-bg:#F0EFEB;--c-txt:#58402E;--c-mut:rgba(88,64,46,.60);--c-line:rgba(88,64,46,.16);--c-data:#43593B;--c-data2:#77835A;--c-faint:#ACAD79;--c-hero:#D4A017}
.canvas.wire{--c-bg:#F0F0EE;--c-txt:#1F1E1C;--c-mut:rgba(31,30,28,.60);--c-line:rgba(31,30,28,.16);--c-data:#22211F;--c-data2:#8F8E86;--c-faint:#C0BFB7;--c-hero:#F5572F}
.canvas .serif{font-family:'Songti SC','Noto Serif SC','Source Han Serif SC',serif;font-weight:700;line-height:1.08;letter-spacing:-.01em}
.canvas .eyebrow{font-size:22px;letter-spacing:.14em;color:var(--c-mut);font-weight:500}
.canvas .cover-top{display:flex;justify-content:space-between;align-items:baseline}
.canvas .pno{font-size:20px;letter-spacing:.06em;color:var(--c-mut);font-variant-numeric:tabular-nums}
.canvas .foot{margin-top:auto;border-top:1px solid var(--c-line);padding-top:20px;display:flex;justify-content:space-between;align-items:baseline;font-size:18px;color:var(--c-mut);letter-spacing:.05em}
.canvas .foot span:last-child{font-variant-numeric:tabular-nums;font-weight:600}
.cover-body{flex:1;display:flex;justify-content:space-between;align-items:center;gap:60px}
.cover-title{font-size:138px;line-height:1.14;letter-spacing:-.02em}
.cover-sub{font-size:28px;color:var(--c-mut);margin-top:42px;line-height:1.6}
.cover-sub b{font-weight:700;color:var(--c-txt);font-variant-numeric:tabular-nums}
.cover-mark{position:relative;width:360px;height:360px;flex:none;display:flex;align-items:center;justify-content:center}
.tickring{position:absolute;inset:0;width:100%;height:100%}
.tickring line{opacity:0;animation:tickin .5s cubic-bezier(.25,1,.5,1) forwards}
.brandbig{width:160px;height:160px;color:var(--c-data);position:relative;z-index:1}
.brandbig svg{width:100%;height:100%;display:block}
.bigbody{flex:1;display:flex;justify-content:space-between;align-items:center;gap:60px}
.big-title{font-size:128px;line-height:1.1;letter-spacing:-.02em}
.big-note{font-size:28px;line-height:1.65;color:var(--c-mut);margin-top:40px}
.big-side{display:flex;flex-direction:column;align-items:flex-end;text-align:right}
.big-ic{width:96px;height:96px;color:var(--c-hero);margin-bottom:26px}
.big-ic svg{width:100%;height:100%;display:block}
.bignum{font-size:188px;font-weight:800;letter-spacing:-.035em;line-height:1;color:var(--c-txt);font-variant-numeric:tabular-nums}
.bigdelta{font-size:28px;color:var(--c-mut);margin-top:26px}
.metrics-head{display:flex;justify-content:space-between;align-items:baseline;border-bottom:1px solid var(--c-line);padding-bottom:26px;margin-bottom:64px}
.metrics-title{font-size:64px}
.metrics{display:grid;grid-template-columns:repeat(4,1fr);gap:40px}
.metric{border-top:2px solid var(--c-line);padding-top:30px;min-width:0}
.metric.hero{border-top-color:var(--c-hero)}
.m-ic{width:56px;height:56px;color:var(--c-data);margin-bottom:44px}
.metric.hero .m-ic{color:var(--c-hero)}
.m-ic svg{width:100%;height:100%;display:block}
.m-label{font-size:24px;color:var(--c-mut);letter-spacing:.02em}
.m-val{font-size:78px;font-weight:800;letter-spacing:-.03em;line-height:1.15;margin-top:10px;color:var(--c-txt);font-variant-numeric:tabular-nums;white-space:nowrap}
.m-delta{font-size:20px;color:var(--c-mut);margin-top:14px}
.m-spark{margin-top:40px;height:34px}
.m-spark .spark{display:block;width:100%;height:34px}
.spark path{stroke-dasharray:1;stroke-dashoffset:1;animation:draw .9s cubic-bezier(.25,1,.5,1) forwards;animation-delay:.45s}
.ppop{animation:pop .5s cubic-bezier(.25,1,.5,1) both;animation-delay:.1s}
@keyframes tickin{from{opacity:0;transform:scale(.9)}to{opacity:1;transform:none}}
@keyframes draw{to{stroke-dashoffset:0}}
@keyframes pop{from{opacity:0;transform:scale(.82)}to{opacity:1;transform:none}}
.tickring line{transform-box:fill-box;transform-origin:center}
@media (prefers-reduced-motion:reduce){
  .tickring line,.ppop,.spark path{animation:none !important;opacity:1 !important;stroke-dashoffset:0 !important;transform:none !important}
}
.foot2{display:flex;justify-content:space-between;gap:20px;font-size:9.5px;color:var(--faint);letter-spacing:.06em;margin-top:22px}
@media (max-width:1380px){.cols{grid-template-columns:repeat(3,1fr)}.frame,.slide{width:100%}.slide{aspect-ratio:1600/900;height:auto}.spec{grid-template-columns:1fr}}
`;

const PRES_HTML = `<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<title>CoinFlow × Lieflat Mono · 演示模式图标</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<style>${PRES_CSS}</style>
</head>
<body>
<div class="page">
  <header class="top">
    <div>
      <h1>CoinFlow × Lieflat Mono · 演示模式图标</h1>
      <div class="lede">16:9 演示画布（1600×900）里，图标从界面元素升为页级主角：P01 封面品牌标 160px、P05 大数字旁 96px、P06 四指标各 56px。放大后仍守 24×24 网格与墨块层级，动效沿用 quarticOut 时间线；彩色演示每套只用单一预设，遵循左上角多色模式的同一条加墨规则。</div>
    </div>
    <div class="meta">PRESENTATION<br>ICON STUDY · 16:9<br>2026.05</div>
  </header>

  <section class="spec">
    <div>
      <h3>图标尺寸阶梯 · 演示级</h3>
      <div class="sub">同一份 24×24 实心墨块图标，随演示角色放大；尺寸越大，负形和发丝层级越要留白。</div>
      <div class="ladder">
        <div class="li">
          <div class="lb" style="width:160px;height:160px;color:#1C1C1A">${A.brand}</div>
          <div class="sz" style="margin-top:12px">160<small>px</small></div>
          <div class="l2">品牌标</div>
          <div class="ltext">P01 封面 / 章节页</div>
        </div>
        <div class="sep">→</div>
        <div class="li">
          <div class="lb" style="width:96px;height:96px;color:#1C1C1A">${A.stats}</div>
          <div class="sz" style="margin-top:12px">96<small>px</small></div>
          <div class="l2">统计</div>
          <div class="ltext">P05 大数字结论</div>
        </div>
        <div class="sep">→</div>
        <div class="li">
          <div class="lb" style="width:56px;height:56px;color:#1C1C1A">${A.shopping}</div>
          <div class="sz" style="margin-top:12px">56<small>px</small></div>
          <div class="l2">指标图标</div>
          <div class="ltext">P06 四指标总览</div>
        </div>
      </div>
      <div class="ltext" style="margin-top:14px">彩色预设下：图标主色取 DATA，HERO 只出现在每页一个主角图标上（记一笔 / 首指标 / 大数字图标）。</div>
    </div>
    <div>
      <h3>版式与动效约束</h3>
      <div class="sub">来自 SKILL.md 演示模式与 mono-tokens.js。</div>
      <div class="specgrid">
        <div class="srow"><span>画布</span><b>1600 × 900 · 16:9 等比缩放</b></div>
        <div class="srow"><span>页边距</span><b>左右 72 / 上 64 / 下 72</b></div>
        <div class="srow"><span>标题</span><b>宋体 56–96px（封面可到 138px）</b></div>
        <div class="srow"><span>正文</span><b>22–28px 无衬线</b></div>
        <div class="srow"><span>图例 / 坐标</span><b>20–24px</b></div>
        <div class="srow"><span>来源 / 页码</span><b>16–18px · 页脚发丝线</b></div>
        <div class="srow"><span>图标</span><b>56 / 96 / 160px · 24×24 网格</b></div>
        <div class="srow"><span>色彩</span><b>Mono 或单一预设；一页一主角</b></div>
        <div class="srow"><span>动效</span><b>quarticOut（.25,1,.5,1）</b></div>
        <div class="srow"><span>放映</span><b>首次激活播放 · 返回保留完成态</b></div>
      </div>
      <div class="specfoot">
        <span>入页时间线：图标 pop 500ms · stagger 45ms · 刻度环逐格 6ms · 折线 900ms · 数字 count-up 900ms</span>
        <span>reduced-motion 全部直接终态</span>
      </div>
    </div>
  </section>

  <div class="sechead">
    <h3>三套彩色预设 · 放映版式样张</h3>
    <p>每列一套预设：P01 封面（品牌标 160）· P05 大数字（图标 96）· P06 四指标（图标 56×4）。一套演示只用一列的色彩系统。</p>
  </div>

  <div class="cols">
    ${Object.values(THEMES).map(t => `
    <div class="col">
      <div class="colhead">
        <div>
          <h4>${t.zh}</h4>
          <em>${t.en} · ${t.slug}</em>
          <div class="clogic">${t.logic}</div>
        </div>
      </div>

      <div class="sblock">
        <div class="slabel"><b>P01 · 封面</b><span>品牌标 160px</span></div>
        <div class="frame"><div class="slide">${slideCover(t.slug)}</div></div>
      </div>

      <div class="sblock">
        <div class="slabel"><b>P05 · 大数字结论</b><span>图标 96px</span></div>
        <div class="frame"><div class="slide">${slideBig(t.slug)}</div></div>
      </div>

      <div class="sblock" style="margin-bottom:0">
        <div class="slabel"><b>P06 · 四指标总览</b><span>图标 56px × 4</span></div>
        <div class="frame"><div class="slide">${slideMetrics(t.slug)}</div></div>
      </div>
    </div>`).join('')}
  </div>

  <div class="foot2">
    <span>PRESENTATION MODE · 1600×900 · ICON SCALE 56 / 96 / 160 · COLOR PRESETS PORCELAIN / PALM / WIRE</span>
    <span>2026.05 · COINFLOW</span>
  </div>
</div>
<script>
(function(){
  var ease = function(t){ return 1 - Math.pow(1 - t, 4); };
  var els = Array.prototype.slice.call(document.querySelectorAll('[data-count]'));
  var reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  function fmt(n){ return Math.round(n).toLocaleString('en-US'); }
  var isStatic = new URLSearchParams(location.search).has('static');
  if (reduce || isStatic) return;
  var t0 = null;
  function frame(ts){
    if (t0 === null) t0 = ts;
    var done = true;
    els.forEach(function(el){
      var target = +el.dataset.target || 0;
      var prefix = el.dataset.prefix || '';
      var dur = +(el.dataset.dur || 900);
      var start = 420;
      var p = Math.min(1, Math.max(0, (ts - t0 - start) / dur));
      if (p < 1) done = false;
      el.textContent = prefix + fmt(target * ease(p));
    });
    if (!done) requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
})();
</script>
</body>
</html>`;

fs.writeFileSync(new URL('./color-icons.html', import.meta.url), colorHtml);
fs.writeFileSync(new URL('./presentation-icons.html', import.meta.url), PRES_HTML);
console.log('written: color-icons.html, presentation-icons.html');
