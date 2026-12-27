// More Reports layout options — static visual mockups for Lieflat Mono
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
const here = dirname(fileURLToPath(import.meta.url));

const ic = (body, size = 20) => `<svg class="ico" viewBox="0 0 24 24" fill="none" width="${size}" height="${size}" aria-hidden="true">${body}</svg>`;
const ICONS = {
  stats: ic(`<rect x="3.8" y="13.2" width="3.1" height="7" rx="1.55" fill="currentColor"/><rect x="8.5" y="9.2" width="3.1" height="11" rx="1.55" fill="currentColor"/><rect x="13.2" y="4.6" width="3.1" height="15.6" rx="1.55" fill="currentColor"/><rect x="17.9" y="11" width="3.1" height="9.2" rx="1.55" fill="currentColor"/>`),
  pulse: ic(`<path d="M3.2 12.4h3.9l2.1-5.4 4.2 10.4 2.1-5h5.3" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>`),
  folder: ic(`<path d="M3.6 7.4c0-1.1.9-2 2-2h4l2 2.2h6.8c1.1 0 2 .9 2 2v8.2c0 1.1-.9 2-2 2H5.6c-1.1 0-2-.9-2-2V7.4Z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/>`),
  clock: ic(`<circle cx="12" cy="12" r="8.4" stroke="currentColor" stroke-width="1.8"/><path d="M12 6.8v5.4l3.6 2.2" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>`),
  doc: ic(`<rect x="5" y="3.4" width="14" height="17.2" rx="2.4" stroke="currentColor" stroke-width="1.7"/><path d="M8.4 8.2h7.2M8.4 12h5.4M8.4 15.8h6.2" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>`),
  wallet: ic(`<path d="M4.2 9.2V7.4c0-1.1.9-2 2-2h11.6c1.1 0 2 .9 2 2v1.8" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/><rect x="3.4" y="9.2" width="17.2" height="10.6" rx="2.6" stroke="currentColor" stroke-width="1.8"/><circle cx="16.6" cy="14.5" r="1.3" fill="currentColor"/>`),
  records: ic(`<rect x="4" y="3.4" width="16" height="17.2" rx="2.6" stroke="currentColor" stroke-width="1.7"/><path d="M7.3 8.2h4.2M7.3 12h3.4M7.3 15.8h4.8" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"/><circle cx="16.3" cy="8.2" r="1.15" fill="currentColor"/><circle cx="16.3" cy="12" r="1.15" fill="currentColor"/><circle cx="16.3" cy="15.8" r="1.15" fill="currentColor"/>`),
  transfer: ic(`<path d="M4.6 8.8h14.2M15.6 5.6l3.2 3.2-3.2 3.2M19.4 15.2H5.2M8.4 12l-3.2 3.2 3.2 3.2" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/>`),
  chevron: (size = 12) => `<svg class="ico" viewBox="0 0 24 24" fill="none" width="${size}" height="${size}" aria-hidden="true"><path d="M9.2 5.8 15.4 12l-6.2 6.2" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  upRight: (size = 11) => `<svg class="ico" viewBox="0 0 24 24" fill="none" width="${size}" height="${size}" aria-hidden="true"><path d="M7 17 17 7M9.4 7H17v7.6" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
};

const items = [
  { cn: '本月总览', code: 'MONTHLY',  sub: '净增 · 日历热力 · 分类构成', short: '净增 · 热力 · 分类', icon: 'stats' },
  { cn: '收支趋势', code: 'TREND',    sub: '近 30 天 · 收入与支出', short: '近 30 天', icon: 'pulse' },
  { cn: '分类明细', code: 'CATEGORY', sub: '单分类下钻', short: '单分类下钻', icon: 'folder' },
  { cn: '时段分布', code: 'HOURLY',   sub: '24 小时刻度', short: '24 小时刻度', icon: 'clock' },
  { cn: '年度对比', code: 'YEAR',     sub: '12 个月并排', short: '12 个月并排', icon: 'doc' },
  { cn: '预算管理', code: 'BUDGET',   sub: '预算环与剩余', short: '预算环与剩余', icon: 'wallet' },
  { cn: '分账分析', code: 'GROUP',    sub: '按分组排行', short: '按分组排行', icon: 'transfer' },
];

function head(sub) {
  return `
    <div class="eyebrow">MORE REPORTS · 深入查看</div>
    <div class="title-row">
      <h2>更多分析</h2>
      <span class="count">7 份报告</span>
    </div>
    <p class="sub">${sub}</p>`;
}

/* ── A · 索引目录 ─────────────────────────────── */
function optionA() {
  const rows = items.map((it, i) => `
    <div class="idx-row${i === 0 ? ' is-first' : ''}">
      <span class="idx-num">${String(i + 1).padStart(2, '0')}</span>
      <div class="idx-main">
        <div class="idx-title-line">
          <span class="idx-title">${it.cn}</span>
          <span class="idx-code">${it.code}</span>
        </div>
        <div class="idx-sub">${it.sub}</div>
      </div>
      <span class="idx-chev">${ICONS.chevron(12)}</span>
    </div>`).join('');
  return `<section class="option" data-opt="A">
    <header class="opt-head"><span class="opt-letter">A</span><div><div class="opt-name">索引目录</div><div class="opt-desc">整行可点 · 发丝分隔 · 编辑部目录感，最安静、最好扫读</div></div></header>
    <div class="card card-a">
      ${head('点按任一行进入 · 沿用同一套数据与统计口径')}
      <div class="idx-list">${rows}</div>
    </div>
  </section>`;
}

/* ── B · 反色主推 + 发丝格 ───────────────────── */
function optionB() {
  const hero = items[0];
  const cells = items.slice(1).map(it => `
    <div class="hg-cell">
      <span class="hg-icon">${ICONS[it.icon]}</span>
      <div class="hg-main">
        <div class="hg-title">${it.cn}</div>
        <div class="hg-sub">${it.short}</div>
      </div>
      <span class="hg-chev">${ICONS.chevron(11)}</span>
    </div>`).join('');
  return `<section class="option" data-opt="B">
    <header class="opt-head"><span class="opt-letter">B</span><div><div class="opt-name">反色主推 + 发丝格</div><div class="opt-desc">深色主卡建立唯一重心，其余六项合成一张不重复描边的格子表</div></div></header>
    <div class="card card-b">
      ${head('点按卡片进入 · 沿用同一套数据与统计口径')}
      <div class="hero">
        <span class="hero-icon">${ICONS[hero.icon]}</span>
        <div class="hero-main">
          <div class="hero-code">${hero.code}</div>
          <div class="hero-title">${hero.cn}</div>
          <div class="hero-sub">${hero.sub}</div>
        </div>
        <span class="hero-arrow">${ICONS.chevron(14)}</span>
      </div>
      <div class="hairgrid">${cells}</div>
    </div>
  </section>`;
}

/* ── C · 编号账簿格 ──────────────────────────── */
function optionC() {
  const hero = items[0];
  const cells = items.slice(1).map((it, i) => `
    <div class="lg-cell">
      <div class="lg-top"><span class="lg-num">${String(i + 2).padStart(2, '0')}</span><span class="lg-icon">${ICONS[it.icon]}</span></div>
      <div class="lg-body">
        <div>
          <div class="lg-title">${it.cn}</div>
          <div class="lg-sub">${it.short}</div>
        </div>
        <span class="lg-arrow">${ICONS.upRight(11)}</span>
      </div>
    </div>`).join('');
  return `<section class="option" data-opt="C">
    <header class="opt-head"><span class="opt-letter">C</span><div><div class="opt-name">编号账簿格</div><div class="opt-desc">编号 + 账簿式发丝网格 · 编辑风格最强，跳转感用 ↗ 明确表达</div></div></header>
    <div class="card card-c">
      ${head('点按编号进入 · 沿用同一套数据与统计口径')}
      <div class="ledger-top">
        <span class="lg-num">01</span>
        <span class="hero-icon">${ICONS[hero.icon]}</span>
        <div class="hero-main">
          <div class="hero-title">${hero.cn}</div>
          <div class="hero-sub">${hero.sub}</div>
        </div>
        <span class="hero-arrow">${ICONS.upRight(13)}</span>
      </div>
      <div class="ledger-grid">${cells}</div>
    </div>
  </section>`;
}

/* ── D · 紧凑三列 ────────────────────────────── */
function optionD() {
  const hero = items[0];
  const tiles = items.slice(1).map(it => `
    <div class="trio-tile">
      <div class="trio-top"><span class="trio-icon">${ICONS[it.icon]}</span><span class="trio-chev">${ICONS.chevron(10)}</span></div>
      <div class="trio-title">${it.cn}</div>
      <div class="trio-sub">${it.short}</div>
    </div>`).join('');
  return `<section class="option" data-opt="D">
    <header class="opt-head"><span class="opt-letter">D</span><div><div class="opt-name">紧凑三列</div><div class="opt-desc">高度最矮 · 键盘式入口矩阵，副标题压短，适合一屏看到更多内容</div></div></header>
    <div class="card card-d">
      ${head('点按卡片进入 · 沿用同一套数据与统计口径')}
      <div class="mr-featured">
        <span class="iconbox">${ICONS[hero.icon]}</span>
        <div class="feat-main">
          <div class="feat-title">${hero.cn}</div>
          <div class="feat-sub">${hero.sub}</div>
        </div>
        <span class="feat-arrow">${ICONS.chevron(13)}</span>
      </div>
      <div class="trio">${tiles}</div>
    </div>
  </section>`;
}

/* ── E · 分组目录 ────────────────────────────── */
function optionE() {
  const hero = items[0];
  const analyze = items.slice(1, 5).map(it => `
    <div class="mini-tile">
      <div class="mini-top"><span class="mini-icon">${ICONS[it.icon]}</span><span class="mini-chev">${ICONS.chevron(10)}</span></div>
      <div class="mini-title">${it.cn}</div>
      <div class="mini-sub">${it.short}</div>
    </div>`).join('');
  const manage = items.slice(5).map(it => `
    <div class="strip-tile">
      <span class="strip-icon">${ICONS[it.icon]}</span>
      <span class="strip-title">${it.cn}</span>
      <span class="strip-chev">${ICONS.chevron(11)}</span>
    </div>`).join('');
  return `<section class="option" data-opt="E">
    <header class="opt-head"><span class="opt-letter">E</span><div><div class="opt-name">分组目录</div><div class="opt-desc">按使用任务分成 3 组 · 层级更清楚，覆盖全部七份报告</div></div></header>
    <div class="card card-e">
      ${head('七份报告分成三组 · 点按进入')}
      <div class="grp">
        <div class="grp-label">总览 <span>OVERVIEW</span></div>
        <div class="mr-featured">
          <span class="iconbox">${ICONS[hero.icon]}</span>
          <div class="feat-main">
            <div class="feat-title">${hero.cn}</div>
            <div class="feat-sub">${hero.sub}</div>
          </div>
          <span class="feat-arrow">${ICONS.chevron(13)}</span>
        </div>
      </div>
      <div class="grp">
        <div class="grp-label">分析 <span>ANALYZE</span></div>
        <div class="mini-grid">${analyze}</div>
      </div>
      <div class="grp">
        <div class="grp-label">管理 <span>MANAGE</span></div>
        <div class="strip-row">${manage}</div>
      </div>
    </div>
  </section>`;
}

const html = `<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CoinFlow · 更多分析 · 布局方向</title>
<style>
  :root{
    --bg:#F0EFEB; --ink:#1C1C1A; --ink2:#4A4944; --ink3:#6A6963; --faint:#8F8E88;
    --hair:#DEDDD6; --hair2:#C6C5BF; --fill:#E7E5DF; --fill2:#DAD8D1;
  }
  *{margin:0;padding:0;box-sizing:border-box}
  html{-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility}
  body{background:var(--bg);color:var(--ink);font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display","PingFang SC","Helvetica Neue",sans-serif;padding:26px;}
  .sheet-title{width:366px;margin-bottom:20px}
  .sheet-title .kicker{font-size:9px;letter-spacing:1.6px;color:var(--ink3);font-weight:700;text-transform:uppercase}
  .sheet-title h1{font-size:22px;font-weight:750;letter-spacing:-.3px;margin-top:6px}
  .sheet-title p{font-size:11px;color:var(--ink3);line-height:1.55;margin-top:6px}
  .option{width:366px}
  .opt-head{display:flex;align-items:flex-start;gap:10px;margin-bottom:11px}
  .opt-letter{width:24px;height:24px;border-radius:50%;border:1.5px solid var(--ink);display:flex;align-items:center;justify-content:center;font-size:10px;font-weight:750;flex:none;margin-top:1px}
  .opt-name{font-size:14px;font-weight:700;letter-spacing:-.2px;line-height:1.25}
  .opt-desc{font-size:10px;color:var(--ink3);line-height:1.45;margin-top:2px}
  .card{width:366px;background:var(--bg);border:1px solid var(--hair);border-radius:22px;padding:18px 18px 17px}
  .eyebrow{font-size:8.5px;line-height:1;letter-spacing:1.45px;color:var(--ink3);font-weight:650;text-transform:uppercase}
  .title-row{display:flex;justify-content:space-between;align-items:baseline;margin-top:9px}
  h2{font-size:20px;font-weight:750;letter-spacing:-.4px;line-height:1.1}
  .count{font-size:8.5px;color:var(--faint);letter-spacing:.4px;font-variant-numeric:tabular-nums}
  .sub{font-size:11.5px;color:var(--ink2);margin-top:5px;line-height:1.4;letter-spacing:.1px}
  .ico{display:block;flex:none}

  /* A */
  .idx-list{margin-top:12px;border-bottom:1px solid var(--hair)}
  .idx-row{display:flex;align-items:center;gap:12px;padding:10px 0;border-top:1px solid var(--hair);min-height:54px}
  .idx-num{font-family:ui-monospace,"SF Mono",Menlo,monospace;font-size:9.5px;color:var(--faint);width:20px;letter-spacing:.02em;font-variant-numeric:tabular-nums;flex:none}
  .idx-row.is-first .idx-num{color:var(--ink);font-weight:700}
  .idx-main{flex:1;min-width:0}
  .idx-title-line{display:flex;align-items:center;gap:8px}
  .idx-title{font-size:13.5px;font-weight:650;letter-spacing:-.1px;line-height:1.2}
  .is-first .idx-title{font-size:14.5px;font-weight:700}
  .idx-code{font-size:7px;letter-spacing:1.1px;color:var(--faint);font-weight:650;margin-left:auto;padding-top:2px}
  .idx-sub{font-size:10px;color:var(--ink3);margin-top:2px;line-height:1.25}
  .idx-chev{width:26px;height:26px;border:1px solid var(--hair);border-radius:50%;display:flex;align-items:center;justify-content:center;color:var(--ink2);flex:none}
  .is-first .idx-chev{border-color:var(--ink);color:var(--ink);background:var(--ink);color:var(--bg)}

  /* B & shared hero */
  .hero{display:flex;align-items:center;gap:11px;background:var(--ink);color:var(--bg);border-radius:16px;padding:13px 13px;margin-top:13px}
  .hero-icon{width:38px;height:38px;border:1px solid #575651;border-radius:11px;display:flex;align-items:center;justify-content:center;flex:none;color:var(--bg)}
  .hero-main{flex:1;min-width:0}
  .hero-code{font-size:7.5px;letter-spacing:1.25px;color:#B9B8B2;font-weight:650;line-height:1}
  .hero-title{font-size:15.5px;font-weight:700;letter-spacing:-.2px;line-height:1.2;margin-top:3px}
  .hero-sub{font-size:10px;color:#C9C8C2;line-height:1.25;margin-top:2px;white-space:nowrap}
  .hero-arrow{width:31px;height:31px;border-radius:50%;background:var(--bg);color:var(--ink);display:flex;align-items:center;justify-content:center;flex:none}
  .hairgrid{margin-top:9px;border:1px solid var(--hair);border-radius:15px;overflow:hidden;display:grid;grid-template-columns:1fr 1fr}
  .hg-cell{display:flex;align-items:center;gap:8px;padding:10px 9px 10px 11px;min-height:57px}
  .hg-cell:nth-child(odd){border-right:1px solid var(--hair)}
  .hg-cell:nth-child(-n+4){border-bottom:1px solid var(--hair)}
  .hg-icon{color:var(--ink);display:flex}
  .hg-main{flex:1;min-width:0}
  .hg-title{font-size:12px;font-weight:650;letter-spacing:-.1px;line-height:1.2}
  .hg-sub{font-size:9px;color:var(--ink3);margin-top:2px;line-height:1.2;white-space:nowrap}
  .hg-chev{color:var(--faint);display:flex}

  /* C */
  .ledger-top{display:flex;align-items:center;gap:11px;margin-top:14px;padding:12px 0 12px 0;border-top:2px solid var(--ink);border-bottom:1px solid var(--hair)}
  .ledger-top .hero-icon{border-color:var(--hair);color:var(--ink)}
  .ledger-top .hero-title{font-size:15px;margin-top:0}
  .ledger-top .hero-sub{color:var(--ink3);font-size:10px}
  .ledger-top .hero-arrow{border:1px solid var(--hair2);color:var(--ink)}
  .lg-num{font-family:ui-monospace,"SF Mono",Menlo,monospace;font-size:9.5px;letter-spacing:.02em;font-weight:650;color:var(--ink);flex:none}
  .ledger-grid{display:grid;grid-template-columns:1fr 1fr;border-bottom:1px solid var(--hair)}
  .lg-cell{padding:11px 10px 12px 0;min-height:98px;display:flex;flex-direction:column}
  .lg-cell:nth-child(odd){border-right:1px solid var(--hair);padding-right:10px}
  .lg-cell:nth-child(even){padding-left:12px;padding-right:0}
  .lg-cell:nth-child(-n+4){border-bottom:1px solid var(--hair)}
  .lg-top{display:flex;justify-content:space-between;align-items:center}
  .lg-top .lg-num{color:var(--ink3)}
  .lg-icon{color:var(--ink2);display:flex}
  .lg-body{display:flex;justify-content:space-between;align-items:flex-end;gap:6px;margin-top:auto;padding-top:10px}
  .lg-title{font-size:13.5px;font-weight:700;letter-spacing:-.2px;line-height:1.2}
  .lg-sub{font-size:9.5px;color:var(--ink3);line-height:1.25;margin-top:2px;white-space:nowrap}
  .lg-arrow{width:24px;height:24px;border:1px solid var(--hair2);border-radius:50%;display:flex;align-items:center;justify-content:center;color:var(--ink2);flex:none;margin-bottom:1px}

  /* D */
  .mr-featured{margin-top:13px;border:1px solid var(--hair);border-radius:15px;display:flex;align-items:center;gap:10px;padding:10px 11px}
  .iconbox{width:33px;height:33px;border-radius:10px;background:var(--fill);display:flex;align-items:center;justify-content:center;color:var(--ink);flex:none}
  .feat-main{flex:1;min-width:0}
  .feat-title{font-size:13.5px;font-weight:700;letter-spacing:-.2px;line-height:1.2}
  .feat-sub{font-size:9.5px;color:var(--ink3);line-height:1.25;margin-top:2px;white-space:nowrap}
  .feat-arrow{width:28px;height:28px;border-radius:50%;border:1px solid var(--hair2);display:flex;align-items:center;justify-content:center;color:var(--ink);flex:none}
  .trio{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin-top:8px}
  .trio-tile{border:1px solid var(--hair);border-radius:14px;padding:9px 9px 10px;min-height:88px;display:flex;flex-direction:column}
  .trio-top{display:flex;justify-content:space-between;align-items:center}
  .trio-icon{display:flex;color:var(--ink)}
  .trio-chev{width:20px;height:20px;border:1px solid var(--hair);border-radius:50%;display:flex;align-items:center;justify-content:center;color:var(--ink2)}
  .trio-title{font-size:12px;font-weight:700;letter-spacing:-.2px;line-height:1.2;margin-top:10px}
  .trio-sub{font-size:9px;color:var(--ink3);line-height:1.2;margin-top:2px;white-space:nowrap}

  /* E */
  .card-e .mr-featured{margin-top:0}
  .grp{margin-top:13px}
  .grp-label{display:flex;align-items:center;gap:7px;font-size:8px;font-weight:700;letter-spacing:1.1px;color:var(--ink3);margin-bottom:7px}
  .grp-label span{color:var(--faint);letter-spacing:1.25px}
  .grp-label:after{content:"";flex:1;height:1px;background:var(--hair)}
  .mini-grid{display:grid;grid-template-columns:1fr 1fr;gap:8px}
  .mini-tile{border:1px solid var(--hair);border-radius:14px;padding:9px 10px 10px;min-height:77px;display:flex;flex-direction:column}
  .mini-top{display:flex;justify-content:space-between;align-items:center}
  .mini-icon{display:flex;color:var(--ink)}
  .mini-chev{width:20px;height:20px;border:1px solid var(--hair);border-radius:50%;display:flex;align-items:center;justify-content:center;color:var(--ink2)}
  .mini-title{font-size:12.5px;font-weight:700;letter-spacing:-.2px;line-height:1.2;margin-top:7px}
  .mini-sub{font-size:9px;color:var(--ink3);line-height:1.2;margin-top:2px;white-space:nowrap}
  .strip-row{display:grid;grid-template-columns:1fr 1fr;gap:8px}
  .strip-tile{border:1px solid var(--hair);border-radius:13px;min-height:42px;display:flex;align-items:center;gap:7px;padding:0 10px}
  .strip-icon{display:flex;color:var(--ink)}
  .strip-title{font-size:12px;font-weight:700;letter-spacing:-.15px;flex:1;min-width:0}
  .strip-chev{display:flex;color:var(--faint)}

  /* layout */
  .sheet{display:grid;grid-template-columns:repeat(3,366px);gap:30px 28px;align-items:start}
  .sheet-title{grid-column:1 / -1;margin-bottom:2px}
  body.single .option{display:none}
  body.single .option.active{display:block}
  body.single .sheet-title{display:none}
  body.single{padding:24px}
  body.single .sheet{display:block}
</style>
</head>
<body>
<main class="sheet">
  <header class="sheet-title">
    <div class="kicker">CoinFlow × Lieflat Mono · Layout Studies</div>
    <h1>更多分析 · 布局方案</h1>
    <p>五个布局方向，仅视觉稿；选定后在 SwiftUI 实现。<br>纸灰 #F0EFEB · 炭黑 #1C1C1A · 发丝线 #DEDDD6 · 无阴影、无渐变。</p>
  </header>
  ${optionA()}
  ${optionB()}
  ${optionC()}
  ${optionD()}
  ${optionE()}
</main>
<script>
  const q = new URLSearchParams(location.search);
  if (q.get('option')) {
    document.body.classList.add('single');
    const opt = q.get('option').toUpperCase();
    document.querySelectorAll('.option').forEach(el => el.classList.toggle('active', el.dataset.opt === opt));
  }
</script>
</body>
</html>`;

writeFileSync(join(here, 'more-reports-layouts.html'), html);
console.log('written:', join(here, 'more-reports-layouts.html'));
