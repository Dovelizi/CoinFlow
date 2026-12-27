// Generates stats-icons.html and motion.html (lieflat mono stats glyphs + motion spec).
// Usage: node design/lieflat/stats-build.mjs
import { writeFileSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));
const client = readFileSync(join(here, 'stats-client.js'), 'utf8');

const svg24 = inner => `<svg viewBox="0 0 24 24" fill="none" aria-hidden="true" width="100%" height="100%">${inner}</svg>`;
const polar = (cx, cy, r, deg) => {
  const a = (deg - 90) * Math.PI / 180;
  return [cx + r * Math.cos(a), cy + r * Math.sin(a)];
};
const arc = (cx, cy, r, a0, a1) => {
  const [x0, y0] = polar(cx, cy, r, a0);
  const [x1, y1] = polar(cx, cy, r, a1);
  const large = (a1 - a0) > 180 ? 1 : 0;
  return `M${x0.toFixed(2)} ${y0.toFixed(2)} A${r} ${r} 0 ${large} 1 ${x1.toFixed(2)} ${y1.toFixed(2)}`;
};

const STAT = {
  trend:   { cn: '趋势', en: 'TREND', use: '趋势页 / 涨跌', inner: '<path d="M3 17.5 8.5 11l4 3L19 6.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><circle cx="19" cy="6.5" r="2.1" fill="currentColor"/><path d="M3 20.5h18" stroke="var(--faint)" stroke-width="0.9" stroke-linecap="round"/>' },
  donut:   { cn: '分类占比', en: 'SPLIT', use: '分类环 / 占比', inner: `<path d="${arc(12, 12, 7, 0, 110)}" stroke="currentColor" stroke-width="3"/><path d="${arc(12, 12, 7, 116, 186)}" stroke="var(--muted)" stroke-width="3"/><path d="${arc(12, 12, 7, 192, 238)}" stroke="var(--faint)" stroke-width="3"/><circle cx="12" cy="12" r="1.8" fill="currentColor"/>` },
  calendar:{ cn: '日历热力', en: 'HEAT', use: '日历 / 每日支出', inner: ['<rect x="3.4" y="3.4" width="4.4" height="4.4" rx="1.3" fill="currentColor"/>','<rect x="9.8" y="3.4" width="4.4" height="4.4" rx="1.3" fill="var(--faint)"/>','<rect x="16.2" y="3.4" width="4.4" height="4.4" rx="1.3" fill="var(--muted)"/>','<rect x="3.4" y="9.8" width="4.4" height="4.4" rx="1.3" fill="var(--muted)"/>','<rect x="9.8" y="9.8" width="4.4" height="4.4" rx="1.3" fill="currentColor"/>','<rect x="16.2" y="9.8" width="4.4" height="4.4" rx="1.3" fill="var(--faint)"/>','<rect x="3.4" y="16.2" width="4.4" height="4.4" rx="1.3" fill="var(--faint)"/>','<rect x="9.8" y="16.2" width="4.4" height="4.4" rx="1.3" fill="var(--faint)"/>','<rect x="16.2" y="16.2" width="4.4" height="4.4" rx="1.3" fill="currentColor"/>'].join('') },
  rank:    { cn: '支出排行', en: 'RANK', use: '排行 / 榜单', inner: '<path d="M4 6h16" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/><path d="M4 12h11" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/><path d="M4 18h7" stroke="var(--muted)" stroke-width="2.4" stroke-linecap="round"/><circle cx="20" cy="12" r="1.9" fill="currentColor"/><circle cx="20" cy="18" r="1.9" fill="var(--muted)"/>' },
  hourly:  { cn: '时段分布', en: 'HOURS', use: '时段 / 24 小时', inner: [[5.2,6,1.5],[9.8,6,2.4],[14.4,6,1.9],[19,6,1.1],[5.2,12,1.2],[9.8,12,3],[14.4,12,2.5],[19,12,1.4],[5.2,18,1.0],[9.8,18,1.8],[14.4,18,1.5],[19,18,1.1]].map(([x,y,r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="currentColor"/>`).join('') },
  budget:  { cn: '预算进度', en: 'BUDGET', use: '预算 / 仪表', inner: `<path d="${arc(12, 14, 8, 270, 450)}" stroke="var(--faint)" stroke-width="2.2" stroke-linecap="round"/><path d="${arc(12, 14, 8, 270, 400)}" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"/><path d="M12 14 15.6 9.4" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/><circle cx="12" cy="14" r="2" fill="currentColor"/>` },
  sankey:  { cn: '资金流向', en: 'FLOW', use: '桑基 / 流向', inner: '<path d="M4 6.5C10 6.5 12.5 10.5 20 10.5" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/><path d="M4 12h16" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/><path d="M4 17.5C10 17.5 12.5 17.5 20 17.5" stroke="var(--muted)" stroke-width="1.7" stroke-linecap="round"/><circle cx="4" cy="6.5" r="1.5" fill="currentColor"/><circle cx="4" cy="12" r="1.5" fill="currentColor"/><circle cx="4" cy="17.5" r="1.5" fill="var(--muted)"/><path d="M20 9.5v9" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>' },
  words:   { cn: '词云分析', en: 'WORDS', use: '词云 / 描述词', inner: '<text x="1.5" y="17" font-family="Inter, \'PingFang SC\', sans-serif" font-size="13" font-weight="800" fill="currentColor">Aa</text><circle cx="20" cy="16.5" r="2" fill="currentColor"/><circle cx="18.5" cy="6" r="1.4" fill="var(--muted)"/><path d="M4 20.5h10" stroke="var(--faint)" stroke-width="1.5" stroke-linecap="round"/>' },
  average: { cn: '均值线', en: 'AVERAGE', use: '均值 / 基准', inner: '<path d="M3 12h18" stroke="var(--muted)" stroke-width="1.2" stroke-linecap="round"/><circle cx="12" cy="12" r="2.4" fill="currentColor"/><path d="M6.5 8.5v7M17.5 8.5v7" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"/>' },
  peak:    { cn: '峰值', en: 'PEAK', use: '峰值 / 最高项', inner: '<rect x="3.6" y="14" width="3.4" height="6" rx="1" fill="var(--muted)"/><rect x="9" y="9" width="3.4" height="11" rx="1" fill="currentColor"/><rect x="14.4" y="5.8" width="3.4" height="14.2" rx="1" fill="currentColor"/><circle cx="16.1" cy="3" r="1.4" fill="currentColor"/>' },
  compare: { cn: '对比', en: 'COMPARE', use: '环比 / 同比', inner: '<path d="M4 20.5h16" stroke="var(--faint)" stroke-width="1" stroke-linecap="round"/><rect x="6" y="8" width="5" height="12.5" rx="1.5" fill="currentColor"/><rect x="13" y="13" width="5" height="7.5" rx="1.5" fill="var(--muted)"/>' },
  percent: { cn: '占比', en: 'PERCENT', use: '占比 / 比率', inner: '<circle cx="7.5" cy="7.5" r="2.1" fill="currentColor"/><circle cx="16.5" cy="16.5" r="2.1" fill="currentColor"/><path d="M18.5 5 5.5 19" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>' },
  tally:   { cn: '笔数', en: 'TALLY', use: '笔数 / 计数', inner: '<path d="M5 5v14M9.2 5v14M13.4 5v14M17.6 5v14" stroke="currentColor" stroke-width="2" stroke-linecap="round"/><path d="M3.5 16.5 19 7.5" stroke="var(--muted)" stroke-width="1.8" stroke-linecap="round"/>' },
};
const icon = k => svg24(STAT[k].inner);
const arrow = up => `<svg viewBox="0 0 10 10" width="9" height="9" fill="none"><path d="${up ? 'M5 8.2V2M2.2 4.6 5 1.8l2.8 2.8' : 'M5 1.8V8M2.2 5.4 5 8.2l2.8-2.8'}" stroke="currentColor" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

function sparkSvg(seed = 1) {
  const n = 22;
  const pts = [];
  for (let i = 0; i < n; i++) {
    const v = 0.3 + (i / (n - 1)) * 0.35 + 0.16 * Math.sin(i * 0.8 + seed) + 0.07 * Math.sin(i * 2.1 + seed * 2);
    pts.push([4 + (i / (n - 1)) * 152, 30 - Math.max(0.08, Math.min(0.95, v)) * 26]);
  }
  const d = pts.map((p, i) => `${i ? 'L' : 'M'}${p[0].toFixed(1)} ${p[1].toFixed(1)}`).join(' ');
  const last = pts[pts.length - 1];
  return `<svg viewBox="0 0 160 34" style="width:100%;height:32px"><path d="${d}" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/><circle cx="${last[0].toFixed(1)}" cy="${last[1].toFixed(1)}" r="2.4" fill="currentColor"/></svg>`;
}

const BASE_CSS = `
:root{
  --bg:#F0EFEB; --ink:#1C1C1A; --muted:#8F8E88; --faint:#C6C5BF; --grid:#DEDDD6;
  --L1:#1C1C1A; --L2:#4A4944; --L3:#6A6963; --L4:#8F8E88; --L5:#B0AFA9; --L6:#C6C5BF; --L7:#D8D7D1;
}
*{margin:0;padding:0;box-sizing:border-box}
html{-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility}
body{background:var(--bg);color:var(--ink);font-family:'Inter','PingFang SC','Hiragino Sans GB',sans-serif;padding:40px 48px 46px}
.page{max-width:1340px;margin:0 auto}
.top{display:flex;justify-content:space-between;align-items:flex-end;margin-bottom:22px}
h1{font-size:27px;font-weight:800;letter-spacing:-.02em;line-height:1.15}
.lede{font-size:12px;color:var(--muted);line-height:1.65;margin-top:8px;max-width:840px}
.meta{font-size:8.5px;color:var(--muted);letter-spacing:.12em;text-align:right;line-height:1.8;text-transform:uppercase;white-space:nowrap}
h2{font-size:15px;font-weight:700;letter-spacing:-.01em;margin:26px 0 3px}
.sub{font-size:10.5px;color:var(--muted);line-height:1.5;margin-bottom:14px}
.icongrid{display:grid;grid-template-columns:repeat(6,1fr);gap:0}
.ic{display:flex;flex-direction:column;align-items:center;padding:18px 6px 16px;border-top:1px solid var(--grid)}
.ic .glyph{width:34px;height:34px;color:var(--ink)}
.ic .nm{font-size:11px;font-weight:700;margin-top:10px}
.ic .en{font-size:7.5px;color:var(--muted);letter-spacing:.12em;margin-top:3px}
.ic .use{font-size:8.5px;color:var(--muted);margin-top:4px}
.sizerow{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin-top:14px}
.sizebox{border:1px solid var(--grid);border-radius:16px;padding:14px 18px;display:flex;align-items:center;gap:22px}
.sizebox .lbl{font-size:9px;color:var(--muted);letter-spacing:.08em;text-transform:uppercase;min-width:74px}
.sizebox .sz{display:flex;align-items:flex-end;gap:18px}
.sizebox .s{display:flex;flex-direction:column;align-items:center;gap:6px;font-size:7.5px;color:var(--muted)}
.chartgrid{display:grid;grid-template-columns:repeat(3,1fr);gap:16px}
.card{border:1px solid var(--grid);border-radius:22px;padding:20px 22px 14px;display:flex;flex-direction:column}
.chead{display:flex;justify-content:space-between;font-size:7.5px;color:var(--muted);letter-spacing:.12em;text-transform:uppercase;margin-bottom:8px}
.card h3{font-size:15px;font-weight:700;letter-spacing:-.01em}
.card .csub{font-size:9.5px;color:var(--muted);line-height:1.5;margin-top:4px;min-height:28px}
.card .chart{flex:1;display:flex;align-items:center;justify-content:center;padding:4px 0 2px}
.card .chart svg{width:100%;height:auto;max-height:230px}
.source{font-size:7.5px;color:var(--muted);letter-spacing:.1em;text-transform:uppercase;border-top:1px solid var(--grid);padding-top:9px;margin-top:6px;display:flex;justify-content:space-between}
.tiles{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}
.tile{border:1px solid var(--grid);border-radius:20px;padding:16px 18px 14px;position:relative;overflow:hidden}
.tile-h{display:flex;align-items:center;gap:7px;font-size:9px;color:var(--muted);letter-spacing:.06em}
.tile-h .ti{width:16px;height:16px;color:var(--ink);flex:none}
.tile-v{font-size:24px;font-weight:800;letter-spacing:-.02em;margin-top:9px;font-variant-numeric:tabular-nums}
.tile-d{font-size:9px;color:var(--muted);margin-top:6px;display:flex;align-items:center;gap:4px}
.tile-d .arr{color:var(--ink);display:inline-flex}
.spark{color:var(--ink);margin-top:6px;opacity:.9}
.darkcard{--ink:#F0EFEB;--muted:#8F8E88;--faint:#55554F;--grid:#2E2D29;
  --L1:#F0EFEB;--L2:#C6C5BF;--L3:#8F8E88;--L4:#6A6963;--L5:#55554F;--L6:#3A3936;--L7:#2E2D29;
  background:#1C1C1A;color:#F0EFEB;border-radius:24px;padding:26px 28px 18px;margin-top:26px}
.darkcard .dh{display:flex;justify-content:space-between;align-items:baseline;margin-bottom:6px}
.darkcard h3{font-size:15px;font-weight:700}
.darkcard .dsub{font-size:10px;color:var(--muted);margin-bottom:12px}
.darkgrid{display:grid;grid-template-columns:1fr 1fr;gap:22px}
.darkgrid .card{border-color:var(--grid)}
.foot{display:flex;justify-content:space-between;font-size:7.5px;color:var(--muted);letter-spacing:.12em;text-transform:uppercase;margin-top:22px}
.tabbar{position:relative;display:flex;padding:6px;border:1px solid var(--grid);border-radius:24px;margin-top:4px}
.tabitem{flex:1;height:54px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px;color:var(--ink);position:relative;z-index:1;font-size:8px}
.tabitem svg{width:22px;height:22px}
.tabpill{position:absolute;left:0;top:0;border-radius:18px;background:#1C1C1A;z-index:0;will-change:transform}
.actionrow{display:grid;grid-template-columns:repeat(6,1fr);gap:6px;margin-top:16px}
.press-item{display:flex;flex-direction:column;align-items:center;gap:6px;font-size:8px;color:var(--muted);padding:8px 0}
.press-item svg{width:26px;height:26px;color:var(--ink)}
.popgrid .ic{border-top:none;padding:10px 4px}
.pop-item{opacity:0;transform-origin:center}
.motiongrid{grid-template-columns:repeat(2,1fr)}
.motiongrid .card .chart svg{max-height:250px}
.specstrip{display:flex;flex-wrap:wrap;gap:8px;margin-top:22px}
.chip{font-size:8.5px;letter-spacing:.04em;color:var(--muted);border:1px solid var(--grid);border-radius:99px;padding:6px 11px}
.chip b{color:var(--ink);font-weight:700}
.mtiles .tile-v{font-size:26px}
.mrow{display:flex;align-items:baseline;gap:6px}
`;

function pageShell(title, body, mode) {
  return `<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<title>${title}</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<style>${BASE_CSS}</style>
</head><body data-mode="${mode}">
${body}
<script>
${client}
</script>
</body></html>`;
}

/* ───────────────────────── stats icons page ───────────────────────── */
const card = (no, kind, title, sub, chart) => `
  <div class="card">
    <div class="chead"><span>${no}</span><span>${kind}</span></div>
    <h3>${title}</h3>
    <div class="csub">${sub}</div>
    <div class="chart" data-chart="${chart}"></div>
    <div class="source"><span>MONO · ${chart.toUpperCase()}</span><span>COINFLOW</span></div>
  </div>`;

const iconItems = Object.entries(STAT).filter(([k]) => k !== 'tally').map(([k, v]) => `
  <div class="ic">
    <div class="glyph">${icon(k)}</div>
    <div class="nm">${v.cn}</div>
    <div class="en">${v.en}</div>
    <div class="use">${v.use}</div>
  </div>`).join('');

const sizes = [40, 28, 18];
const sizeBoxes = ['trend', 'donut', 'calendar'].map((k, bi) => `
  <div class="sizebox">
    <div class="lbl">${STAT[k].cn} · ${STAT[k].en}</div>
    <div class="sz">${sizes.map((s, si) => `<div class="s"><div style="width:${s}px;height:${s}px">${icon(k)}</div>${s}px</div>`).join('')}</div>
  </div>`).join('');

const tileData = [
  { ic: 'trend', label: '本月净增', value: '+¥3,476', delta: '12.4%', dir: 'up', note: 'vs 4 月', spark: true },
  { ic: 'average', label: '收入', value: '¥8,100', delta: '8.1%', dir: 'up', note: 'vs 4 月' },
  { ic: 'compare', label: '支出', value: '¥4,624', delta: '3.2%', dir: 'down', note: 'vs 4 月' },
  { ic: 'tally', label: '笔数', value: '86', delta: '日均 2.8 笔', dir: null, note: '' },
];
const tilesHtml = tileData.map(t => `
  <div class="tile">
    <div class="tile-h"><span class="ti">${icon(t.ic)}</span><span>${t.label}</span></div>
    <div class="tile-v">${t.value}</div>
    <div class="tile-d">${t.dir ? `<span class="arr">${arrow(t.dir === 'up')}</span>${t.delta}` : t.delta}${t.note ? ` <span>${t.note}</span>` : ''}</div>
    ${t.spark ? `<div class="spark">${sparkSvg(1)}</div>` : ''}
  </div>`).join('');

const statsBody = `
<div class="page">
  <div class="top">
    <div>
      <h1>CoinFlow 统计图标与数据图形</h1>
      <div class="lede">统计页的图标分两层：<b>功能图标</b>沿用 24×24 墨块实心语法（趋势、分类、日历、排行、时段、预算、流向、词云、均值、峰值、对比、占比），<b>数据图形</b>把整张图表本身做成图标级图形——刻度环、发丝折线、刻度柱、弧线仪表、日历热力、排行刻度。无渐变、无阴影、无彩色，靠灰阶 ladder 与留白区分层级。</div>
    </div>
    <div class="meta">STATS GLYPHS<br>LIEFLAT MONO · 24×24<br>2026.05</div>
  </div>

  <h2>统计功能图标 · 12 枚</h2>
  <div class="sub">墨块实心 + 发丝细节 · 与首页/分类图标同一笔触，可直接替换 AppTab 与统计子模块入口</div>
  <div class="icongrid">${iconItems}</div>

  <div class="sizerow">${sizeBoxes}</div>

  <h2>数据图形 · 图表即图标</h2>
  <div class="sub">每个图形都是 24 网格思路的放大版：刻度、点、发丝与实心墨块构成，数值用 Inter 800 等宽数字</div>
  <div class="chartgrid">
    ${card('01', '刻度环 · TICK DONUT', '分类占比', '一个刻度 = 1%，四段灰阶拼出分布', 'donut')}
    ${card('02', '发丝折线 · HAIRLINE TREND', '日支出趋势', '0.7px 发丝线 + 实心圆点，面积留白', 'trend')}
    ${card('03', '刻度柱 · RUNG BARS', '分类支出', '一格 = ¥4，柱体由横向刻度叠成', 'bars')}
    ${card('04', '弧线仪表 · GAUGE ARC', '预算进度', '240° 刻度弧 + 实心游标点', 'gauge')}
    ${card('05', '日历热力 · CALENDAR HEAT', '每日支出', '六周日历格，灰阶 ladder 表示强度', 'heat')}
    ${card('06', '排行刻度 · RANK TICKS', '分类排行', '一行一分类，刻度从左填到右', 'rank')}
  </div>

  <h2>指标卡 · METRIC TILES</h2>
  <div class="sub">图标进入指标卡：16px 功能图标 + 数值 + 涨跌箭头；净增卡带一条发丝 sparkline</div>
  <div class="tiles">${tilesHtml}</div>

  <div class="darkcard">
    <div class="dh"><h3>暗卡反转 · 纸色为墨</h3><span class="meta" style="color:var(--muted)">DARK CARD · ONE PER SCREEN</span></div>
    <div class="dsub">暗底 #1C1C1A 上，刻度与数字翻转为纸色 #F0EFEB，灰阶 ladder 由暗向亮</div>
    <div class="darkgrid">
      ${card('A', 'TICK DONUT · DARK', '分类占比', '同一份图形，仅替换 CSS 变量', 'donut')}
      ${card('B', 'GAUGE ARC · DARK', '预算进度', '同一份图形，仅替换 CSS 变量', 'gauge')}
    </div>
  </div>

  <div class="foot"><span>COINFLOW × LIEFLAT MONO · STATS GLYPHS</span><span>2026.05</span></div>
</div>`;

writeFileSync(join(here, 'stats-icons.html'), pageShell('CoinFlow 统计图标与数据图形', statsBody, 'static'));

/* ───────────────────────── motion page ───────────────────────── */
const motionIcons = Object.entries(STAT).filter(([k]) => k !== 'tally').map(([k, v], i) => `
  <div class="ic pop-item" data-start="${80 + i * 45}">
    <div class="glyph">${icon(k)}</div>
    <div class="nm">${v.cn}</div>
  </div>`).join('');

const TAB_ICONS = [
  ['首页', STAT.trend.inner], // placeholder replaced below
];
const tabIcons = {
  home: '<path d="M3.9 10.7 12 3.7l8.1 7" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><rect x="5.9" y="15.2" width="2.8" height="5" rx="1.4" fill="currentColor"/><rect x="10.6" y="12.2" width="2.8" height="8" rx="1.4" fill="currentColor"/><rect x="15.3" y="16.6" width="2.8" height="3.6" rx="1.4" fill="currentColor"/>',
  records: '<rect x="4" y="3.4" width="16" height="17.2" rx="2.6" fill="none" stroke="currentColor" stroke-width="1.7"/><path d="M7.3 8.2h4.2M7.3 12h3.4M7.3 15.8h4.8" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"/><circle cx="16.3" cy="8.2" r="1.15" fill="currentColor"/>',
  aa: '<circle cx="8.3" cy="7.6" r="2.6" fill="currentColor"/><circle cx="16.4" cy="7.6" r="2.6" fill="currentColor"/><path d="M3.6 19.5c0-2.9 2.1-4.9 4.7-4.9s4.7 2 4.7 4.9M11.6 19.5c0-2.9 2.1-4.9 4.7-4.9 1.8 0 3.2.8 3.9 2.2" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>',
  stats: '<rect x="4" y="12.6" width="3.2" height="7.4" rx="1.4" fill="currentColor"/><rect x="10.4" y="8.4" width="3.2" height="11.6" rx="1.4" fill="currentColor"/><rect x="16.8" y="4" width="3.2" height="16" rx="1.4" fill="currentColor"/>',
  me: '<circle cx="12" cy="7.6" r="3.8" fill="currentColor"/><path d="M4.6 20c.7-4.4 3.6-6.6 7.4-6.6s6.7 2.2 7.4 6.6" fill="currentColor"/>',
};
const tabsHtml = ['home', 'records', 'aa', 'stats', 'me'].map((k, i) => `
  <div class="tabitem" data-i="${i}"><span style="width:22px;height:22px">${svg24(tabIcons[k])}</span><span>${{home:'首页',records:'账单',aa:'AA',stats:'统计',me:'我的'}[k]}</span></div>`).join('');

const actionKeys = [
  ['add', '记一笔'], ['search', '搜索'], ['camera', '截图记账'], ['mic', '语音记账'], ['filter', '筛选'], ['export', '导出'],
];
const actionIcon = {
  add: '<path d="M12 5v14M5 12h14" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>',
  search: '<circle cx="10.5" cy="10.5" r="5.7" stroke="currentColor" stroke-width="2"/><path d="m15 15 4.6 4.6" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>',
  camera: '<path d="M4 8.6c0-1.2 1-2.2 2.2-2.2h1.5l1.1-1.7h6.4l1.1 1.7h1.5c1.2 0 2.2 1 2.2 2.2v9c0 1.2-1 2.2-2.2 2.2H6.2C5 19.8 4 18.8 4 17.6v-9Z" stroke="currentColor" stroke-width="1.7"/><circle cx="12" cy="13" r="3.4" stroke="currentColor" stroke-width="1.8"/>',
  mic: '<rect x="9.4" y="3.4" width="5.2" height="10.2" rx="2.6" fill="currentColor"/><path d="M6 11.6a6 6 0 0 0 12 0M12 17.6v3" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>',
  filter: '<path d="M4 7h16M7 12h10M10 17h4" stroke="currentColor" stroke-width="2" stroke-linecap="round"/><circle cx="8" cy="7" r="2" fill="currentColor"/><circle cx="14.5" cy="12" r="2" fill="currentColor"/>',
  export: '<path d="M12 15V3.6M8.2 7.4 12 3.6l3.8 3.8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><path d="M4.5 13.5v4.2c0 1.3 1 2.3 2.3 2.3h10.4c1.3 0 2.3-1 2.3-2.3v-4.2" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"/>',
};
const actionsHtml = actionKeys.map(([k, label], i) => `
  <div class="press-item" data-start="${1300 + i * 110}">
    <span style="width:26px;height:26px;display:inline-flex">${svg24(actionIcon[k])}</span>
    <span>${label}</span>
  </div>`).join('');

const countTiles = [
  { ic: 'trend', label: '本月净增', val: '+¥3,476', target: 3476, prefix: '+¥', delta: '12.4%', up: true, start: 200 },
  { ic: 'average', label: '收入', val: '¥8,100', target: 8100, prefix: '¥', delta: '8.1%', up: true, start: 320 },
  { ic: 'compare', label: '支出', val: '¥4,624', target: 4624, prefix: '¥', delta: '3.2%', up: false, start: 440 },
  { ic: 'tally', label: '笔数', val: '86', target: 86, prefix: '', delta: '日均 2.8 笔', up: null, start: 560 },
];
const countTilesHtml = countTiles.map(t => `
  <div class="tile">
    <div class="tile-h"><span class="ti">${icon(t.ic)}</span><span>${t.label}</span></div>
    <div class="tile-v" data-count data-target="${t.target}" data-prefix="${t.prefix}" data-start="${t.start}" data-dur="900">${t.val}</div>
    <div class="tile-d">${t.up !== null ? `<span class="arr">${arrow(t.up)}</span>` : ''}${t.delta}</div>
  </div>`).join('');

const motionBody = `
<div class="page">
  <div class="top">
    <div>
      <h1>CoinFlow 动效与图标交互 · Lieflat Mono</h1>
      <div class="lede">主题性格：<b>快进快停、不弹跳</b>。全部缓动 quarticOut；点阵逐个延迟 12–15ms，条形逐根 100ms；图标按下缩到 0.89 再回弹；选中态用墨色胶囊滑动，图标随覆盖由墨翻纸。静态图看不清请打开 motion.html 实时预览。</div>
    </div>
    <div class="meta">MOTION · MOTION STUDY<br>LIEFLAT MONO<br>2026.05</div>
  </div>

  <div class="chartgrid motiongrid" style="grid-template-columns:1.15fr 1fr;gap:16px;align-items:stretch">
    <div class="card">
      <div class="chead"><span>01</span><span>ICON ENTER · STAGGER</span></div>
      <h3>统计图标 · 依次 pop</h3>
      <div class="csub">每枚延迟 45ms · 500ms 缩放入场 · 曲线上微过冲后收住</div>
      <div class="icongrid popgrid" style="grid-template-columns:repeat(6,1fr)">${motionIcons}</div>
      <div class="source"><span>POP · 500ms</span><span>12 ICONS</span></div>
    </div>
    <div class="card">
      <div class="chead"><span>02</span><span>SELECT &amp; PRESS</span></div>
      <h3>选中态胶囊滑动 · 按压缩放</h3>
      <div class="csub">胶囊从 首页 滑到 统计 · 560ms quarticOut；动作图标按下 scale 0.89</div>
      <div class="tabbar"><div class="tabpill" data-target="3"></div>${tabsHtml}</div>
      <div class="actionrow">${actionsHtml}</div>
      <div class="source"><span>PILL 560ms · PRESS 260ms</span><span>TAB + ACTIONS</span></div>
    </div>
  </div>

  <h2>03 / 图表入场 · CHART ENTER</h2>
  <div class="sub">刻度环逐格点亮、折线描画、刻度柱逐根升起、仪表弧跟随游标</div>
  <div class="chartgrid motiongrid">
    ${card('A', 'TICK DONUT · 64 TICKS', '分类占比', '刻度逐个延迟 9ms 点亮', 'donut')}
    ${card('B', 'HAIRLINE TREND · 31 DAYS', '日支出趋势', '0.7px 发丝线 900ms 描画，圆点随后弹出', 'trend')}
    ${card('C', 'RUNG BARS · 4 CATEGORIES', '分类支出', '柱体逐根延迟 100ms，每根刻度自下而上', 'bars')}
    ${card('D', 'GAUGE ARC · 48 TICKS', '预算进度', '刻度与游标点同步扫过 240°，数字同步滚动', 'gauge')}
  </div>

  <h2>04 / 数字滚动 · COUNT UP</h2>
  <div class="sub">900ms quarticOut · 等宽数字不抖动 · 与图标入场同步</div>
  <div class="tiles mtiles">${countTilesHtml}</div>

  <div class="specstrip">
    <span class="chip"><b>入场</b> 900ms</span>
    <span class="chip"><b>大元素</b> 1200ms</span>
    <span class="chip"><b>缓动</b> quarticOut</span>
    <span class="chip"><b>点阵 stagger</b> 12–15ms</span>
    <span class="chip"><b>条形 stagger</b> 100ms</span>
    <span class="chip"><b>图标 pop</b> 500ms</span>
    <span class="chip"><b>按压</b> scale 0.89</span>
    <span class="chip"><b>reduced-motion</b> 全部降级为静态</span>
  </div>
  <div class="foot"><span>COINFLOW × LIEFLAT MONO · MOTION STUDY</span><span>2026.05</span></div>
</div>`;

writeFileSync(join(here, 'motion.html'), pageShell('CoinFlow 动效与图标交互', motionBody, 'motion'));
console.log('written: stats-icons.html, motion.html');
