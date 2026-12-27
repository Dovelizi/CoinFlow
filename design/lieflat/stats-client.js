/* CoinFlow × Lieflat Mono — stats chart primitives + motion timeline.
   Mounted on any element with [data-chart]. Deterministic (rnd), no random. */
(function () {
  const ease = t => 1 - Math.pow(1 - t, 4); // quarticOut
  const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
  const rnd = (i, k) => Math.abs(((i * 73856093) ^ (k * 19349663)) % 1000) / 1000;
  const fmt = n => Math.round(n).toLocaleString('en-US');
  const polar = (cx, cy, r, deg) => {
    const a = (deg - 90) * Math.PI / 180;
    return [cx + r * Math.cos(a), cy + r * Math.sin(a)];
  };

  const anims = [];
  const builders = {};

  /* ── 01 · tick donut（分类占比） ───────────────────────── */
  builders.donut = root => {
    const cx = 150, cy = 96, r0 = 46, n = 64;
    const shares = [0.32, 0.20, 0.14];
    const shades = ['--L1', '--L3', '--L4'];
    const legend = [
      ['餐饮', '32%', '--L1'],
      ['交通', '20%', '--L3'],
      ['购物', '14%', '--L4'],
      ['其他', '34%', '--L7'],
    ];
    let base = '', over = '';
    for (let i = 0; i < n; i++) {
      const deg = (i / n) * 360;
      const len = 9 + rnd(i, 5) * 10;
      const [x1, y1] = polar(cx, cy, r0, deg);
      const [x2, y2] = polar(cx, cy, r0 + len, deg);
      const seg = `${+x1.toFixed(2)} ${+y1.toFixed(2)} ${+x2.toFixed(2)} ${+y2.toFixed(2)}`;
      base += `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="var(--grid)" stroke-width="2.6" stroke-linecap="round"/>`;
      const frac = i / n;
      let shade = '--L7', acc = 0;
      for (let s = 0; s < shares.length; s++) { acc += shares[s]; if (frac < acc) { shade = shades[s]; break; } }
      over += `<line class="tick-ink" data-i="${i}" x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="var(${shade})" stroke-width="2.6" stroke-linecap="round" style="opacity:0"/>`;
    }
    const lg = legend.map((l, i) => {
      const x = 28 + i * 62;
      return `<circle cx="${x}" cy="${190}" r="2.6" fill="var(${l[2]})"/>` +
        `<text x="${x + 8}" y="193" font-size="8.5" fill="var(--muted)">${l[0]} ${l[1]}</text>`;
    }).join('');
    root.innerHTML = `<svg viewBox="0 0 300 205" class="cv">
      ${base}${over}
      <text x="150" y="94" text-anchor="middle" font-size="30" font-weight="800" fill="var(--ink)">32%</text>
      <text x="150" y="113" text-anchor="middle" font-size="9" fill="var(--muted)">餐饮 · 占比第一</text>
      ${lg}
    </svg>`;
    const ticks = [...root.querySelectorAll('.tick-ink')];
    anims.push(t => {
      ticks.forEach((el, i) => {
        const p = ease(clamp((t - (250 + i * 9)) / 320));
        el.style.opacity = p;
      });
    });
  };

  /* ── 02 · hairline trend（发丝折线） ───────────────────── */
  builders.trend = root => {
    const x0 = 20, x1 = 282, yBase = 150, hMax = 112;
    const n = 31;
    const vals = [];
    for (let i = 0; i < n; i++) {
      const v = 0.28 + (i / (n - 1)) * 0.38 + 0.18 * Math.sin(i * 0.62) + 0.09 * rnd(i, 2);
      vals.push(clamp(v, 0.08, 0.96));
    }
    const pts = vals.map((v, i) => [x0 + (i / (n - 1)) * (x1 - x0), yBase - v * hMax]);
    const d = pts.map((p, i) => `${i ? 'L' : 'M'}${p[0].toFixed(1)} ${p[1].toFixed(1)}`).join(' ');
    const dots = [];
    for (let i = 3; i < n; i += 4) {
      dots.push(`<circle class="t-dot" cx="${pts[i][0].toFixed(1)}" cy="${pts[i][1].toFixed(1)}" r="2.7" fill="var(--ink)" style="opacity:0"/>`);
    }
    const avg = vals.reduce((a, b) => a + b, 0) / n;
    const yAvg = yBase - avg * hMax;
    const ticks = pts.filter((_, i) => i % 5 === 0 || i === n - 1)
      .map(p => `<line x1="${p[0].toFixed(1)}" y1="${yBase}" x2="${p[0].toFixed(1)}" y2="${yBase + 4}" stroke="var(--grid)" stroke-width="1"/>`).join('');
    root.innerHTML = `<svg viewBox="0 0 300 200" class="cv">
      <line x1="12" y1="${yBase}" x2="288" y2="${yBase}" stroke="var(--grid)" stroke-width="1"/>${ticks}
      <line x1="12" y1="${yAvg.toFixed(1)}" x2="288" y2="${yAvg.toFixed(1)}" stroke="var(--faint)" stroke-width="0.8" stroke-dasharray="2 5"/>
      <text x="20" y="${(yAvg - 5).toFixed(1)}" font-size="8" fill="var(--muted)">日均 ¥154</text>
      <path class="t-line" d="${d}" fill="none" stroke="var(--ink)" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round" style="opacity:0"/>
      ${dots.join('')}
      <text x="${x0}" y="170" font-size="8.5" fill="var(--muted)">5/1</text>
      <text x="151" y="170" text-anchor="middle" font-size="8.5" fill="var(--muted)">5/15</text>
      <text x="${x1}" y="170" text-anchor="end" font-size="8.5" fill="var(--muted)">5/31</text>
    </svg>`;
    const line = root.querySelector('.t-line');
    const len = line.getTotalLength();
    const dotEls = [...root.querySelectorAll('.t-dot')];
    anims.push(t => {
      const p = ease(clamp((t - 450) / 900));
      line.style.opacity = 1;
      line.style.strokeDasharray = len;
      line.style.strokeDashoffset = len * (1 - p);
      const step = (i) => ease(clamp((t - (450 + (i + 1) * (900 / (dotEls.length + 1)) * 0.85)) / 240));
      dotEls.forEach((el, i) => {
        const q = step(i);
        el.style.opacity = q;
        el.style.transformBox = 'fill-box';
        el.style.transformOrigin = 'center';
        el.style.transform = `scale(${0.4 + 0.6 * q})`;
      });
    });
  };

  /* ── 03 · rung bars（刻度柱） ───────────────────────────── */
  builders.bars = root => {
    const vals = [38, 26, 18, 12];
    const labels = ['餐饮', '交通', '购物', '娱乐'];
    const rungs = vals.map(v => Math.max(1, Math.round(v / 4)));
    const xs = [58, 122, 186, 250];
    const w = 24, step = 7, rh = 3.4, yBase = 154;
    let body = '';
    let labelHtml = '';
    rungs.forEach((n, b) => {
      for (let j = 0; j < n; j++) {
        const y = yBase - (j + 1) * step;
        body += `<rect class="rung" data-bar="${b}" data-j="${j}" x="${xs[b] - w / 2}" y="${y.toFixed(1)}" width="${w}" height="${rh}" rx="1.7" fill="var(--ink)" style="opacity:0"/>`;
      }
      const top = yBase - n * step - 9;
      labelHtml += `<text class="rung-val" data-bar="${b}" x="${xs[b]}" y="${top.toFixed(1)}" text-anchor="middle" font-size="9" font-weight="800" fill="var(--ink)" style="opacity:0">¥${vals[b] * 4}</text>`;
      labelHtml += `<text x="${xs[b]}" y="170" text-anchor="middle" font-size="8.5" fill="var(--muted)">${labels[b]}</text>`;
    });
    root.innerHTML = `<svg viewBox="0 0 300 200" class="cv">
      <line x1="30" y1="${yBase}" x2="280" y2="${yBase}" stroke="var(--grid)" stroke-width="1"/>
      ${body}${labelHtml}
    </svg>`;
    const rungEls = [...root.querySelectorAll('.rung')];
    const valEls = [...root.querySelectorAll('.rung-val')];
    anims.push(t => {
      rungEls.forEach(el => {
        const b = +el.dataset.bar, j = +el.dataset.j;
        const p = ease(clamp((t - (420 + b * 100 + j * 38)) / 300));
        el.style.opacity = p;
        el.style.transform = `translateY(${(1 - p) * 4}px)`;
      });
      valEls.forEach(el => {
        const b = +el.dataset.bar;
        const p = ease(clamp((t - (420 + b * 100 + rungs[b] * 38)) / 260));
        el.style.opacity = p;
      });
    });
  };

  /* ── 04 · gauge arc（预算进度） ─────────────────────────── */
  builders.gauge = root => {
    const cx = 150, cy = 112, r0 = 58, n = 48, sweep = 240, start = 150;
    const pct = 0.62, inkN = Math.round(n * pct);
    let base = '', over = '';
    for (let i = 0; i < n; i++) {
      const deg = start + (i / (n - 1)) * sweep;
      const len = 8 + rnd(i, 4) * 5;
      const [x1, y1] = polar(cx, cy, r0, deg);
      const [x2, y2] = polar(cx, cy, r0 + len, deg);
      base += `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="var(--grid)" stroke-width="2.6" stroke-linecap="round"/>`;
      if (i < inkN) {
        over += `<line class="tick-ink" data-i="${i}" x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="var(--ink)" stroke-width="2.6" stroke-linecap="round" style="opacity:0"/>`;
      }
    }
    const [lx, ly] = polar(cx, cy, r0 + 22, start);
    const [rx, ry] = polar(cx, cy, r0 + 22, start + sweep);
    root.innerHTML = `<svg viewBox="0 0 300 200" class="cv">
      ${base}${over}
      <circle class="gauge-dot" cx="0" cy="0" r="3.4" fill="var(--ink)" style="opacity:0"/>
      <text class="gauge-val" x="${cx}" y="${cy + 4}" text-anchor="middle" font-size="34" font-weight="800" fill="var(--ink)">0%</text>
      <text x="${cx}" y="${cy + 22}" text-anchor="middle" font-size="9" fill="var(--muted)">预算已用</text>
      <text x="${cx}" y="${cy + 35}" text-anchor="middle" font-size="8.5" fill="var(--muted)">¥4,624 / ¥7,460</text>
      <text x="${lx.toFixed(1)}" y="${(ly + 12).toFixed(1)}" text-anchor="middle" font-size="8" fill="var(--muted)">0</text>
      <text x="${rx.toFixed(1)}" y="${(ry + 12).toFixed(1)}" text-anchor="middle" font-size="8" fill="var(--muted)">100</text>
    </svg>`;
    const ticks = [...root.querySelectorAll('.tick-ink')];
    const dotEl = root.querySelector('.gauge-dot');
    const valEl = root.querySelector('.gauge-val');
    anims.push(t => {
      const p = ease(clamp((t - 650) / 900));
      ticks.forEach((el, i) => { el.style.opacity = clamp(p * inkN - i, 0, 1); });
      const deg = start + sweep * pct * p;
      const [dx, dy] = polar(cx, cy, r0 + 5, deg);
      dotEl.setAttribute('cx', dx.toFixed(1));
      dotEl.setAttribute('cy', dy.toFixed(1));
      dotEl.style.opacity = p > 0.01 ? 1 : 0;
      valEl.textContent = Math.round(62 * p) + '%';
    });
  };

  /* ── 05 · calendar heatmap（日历热力） ──────────────────── */
  builders.heat = root => {
    const cols = 7, rows = 6, size = 22, gap = 7;
    const x0 = (300 - (cols * size + (cols - 1) * gap)) / 2;
    const y0 = 18;
    let cells = '';
    for (let r = 0; r < rows; r++) {
      for (let c = 0; c < cols; c++) {
        const i = r * cols + c;
        const lvl = 1 + Math.floor(rnd(i, 3) * 7); // 1..7
        cells += `<rect class="hcell" data-i="${i}" x="${x0 + c * (size + gap)}" y="${y0 + r * (size + gap)}" width="${size}" height="${size}" rx="6" fill="var(--L${lvl})" style="opacity:0"/>`;
      }
    }
    const legend = [7, 6, 5, 4, 3, 2, 1].map((l, i) =>
      `<rect x="${214 + i * 10}" y="196" width="7" height="7" rx="2" fill="var(--L${l})"/>`).join('');
    root.innerHTML = `<svg viewBox="0 0 300 210" class="cv">
      <text x="${x0}" y="12" font-size="8" fill="var(--muted)">5 月 · 每日支出</text>
      ${cells}
      <text x="200" y="203" text-anchor="end" font-size="8" fill="var(--muted)">少</text>${legend}
      <text x="288" y="203" text-anchor="end" font-size="8" fill="var(--muted)">多</text>
    </svg>`;
    const cellEls = [...root.querySelectorAll('.hcell')];
    anims.push(t => {
      cellEls.forEach((el, i) => {
        const p = ease(clamp((t - (500 + i * 14)) / 300));
        el.style.opacity = p;
        el.style.transformBox = 'fill-box';
        el.style.transformOrigin = 'center';
        el.style.transform = `scale(${0.5 + 0.5 * p})`;
      });
    });
  };

  /* ── 06 · rank tick rows（排行刻度） ─────────────────────── */
  builders.rank = root => {
    const rows = [
      ['公司食堂', 1240, 0.88],
      ['打车上班', 870, 0.66],
      ['便利店', 520, 0.48],
      ['咖啡', 310, 0.34],
      ['水果', 180, 0.22],
    ];
    const nT = 32, x0 = 76, sp = 5.6, y0 = 34, dy = 32;
    let s = '';
    rows.forEach((r, ri) => {
      const y = y0 + ri * dy;
      const inkN = Math.round(r[2] * nT);
      s += `<text x="16" y="${y + 3}" font-size="9" fill="var(--ink)">${r[0]}</text>`;
      s += `<text class="row-val" data-row="${ri}" x="290" y="${y + 3}" text-anchor="end" font-size="8.5" fill="var(--muted)" style="opacity:0">¥${fmt(r[1])}</text>`;
      for (let j = 0; j < nT; j++) {
        const x = x0 + j * sp;
        s += `<line x1="${x.toFixed(1)}" y1="${y - 5}" x2="${x.toFixed(1)}" y2="${y + 5}" stroke="var(--grid)" stroke-width="2" stroke-linecap="round"/>`;
        if (j < inkN) {
          s += `<line class="r-tick" data-row="${ri}" data-j="${j}" x1="${x.toFixed(1)}" y1="${y - 5}" x2="${x.toFixed(1)}" y2="${y + 5}" stroke="var(--ink)" stroke-width="2" stroke-linecap="round" style="opacity:0"/>`;
        }
      }
    });
    root.innerHTML = `<svg viewBox="0 0 300 195" class="cv">${s}</svg>`;
    const tickEls = [...root.querySelectorAll('.r-tick')];
    const valEls = [...root.querySelectorAll('.row-val')];
    anims.push(t => {
      tickEls.forEach(el => {
        const ri = +el.dataset.row, j = +el.dataset.j;
        const p = ease(clamp((t - (520 + ri * 90 + j * 6)) / 200));
        el.style.opacity = p;
      });
      valEls.forEach(el => {
        const ri = +el.dataset.row;
        el.style.opacity = ease(clamp((t - (520 + ri * 90 + 400)) / 260));
      });
    });
  };

  /* ── motion-only: icon pop / tab pill / press / count-up ── */
  const INK = [28, 28, 26], PAPER = [240, 239, 235];
  const mix = (a, b, w) => `rgb(${a.map((v, i) => Math.round(v + (b[i] - v) * w)).join(',')})`;

  function initMotion() {
    const pops = [...document.querySelectorAll('.pop-item')];
    if (pops.length) {
      anims.push(t => {
        pops.forEach((el, i) => {
          const s = el.dataset.start !== undefined ? +el.dataset.start : 80 + i * 45;
          const p = ease(clamp((t - s) / 500));
          el.style.opacity = p;
          el.style.transform = `translateY(${(1 - p) * 8}px) scale(${0.72 + 0.28 * p})`;
        });
      });
    }

    const pill = document.querySelector('.tabpill');
    const tabs = [...document.querySelectorAll('.tabitem')];
    if (pill && tabs.length) {
      const target = pill.dataset.target !== undefined ? +pill.dataset.target : 3;
      const rects = tabs.map(el => {
        const r = el.getBoundingClientRect();
        const pr = pill.parentElement.getBoundingClientRect();
        return { cx: r.left - pr.left + r.width / 2, cy: r.top - pr.top, w: r.width, h: r.height };
      });
      pill.style.width = rects[0].w + 'px';
      pill.style.height = (rects[0].h - 8) + 'px';
      pill.style.top = (rects[0].cy + 4) + 'px';
      pill.style.left = (rects[0].cx - rects[0].w / 2) + 'px';
      anims.push(t => {
        const p = ease(clamp((t - 420) / 560));
        const cx = rects[0].cx + (rects[target].cx - rects[0].cx) * p;
        pill.style.transform = `translateX(${(cx - rects[0].cx).toFixed(2)}px)`;
        tabs.forEach((el, i) => {
          const w = clamp(1 - Math.abs(cx - rects[i].cx) / (rects[i].w * 0.52));
          el.style.color = mix(INK, PAPER, w);
        });
      });
    }

    const press = [...document.querySelectorAll('.press-item')];
    if (press.length) {
      anims.push(t => {
        press.forEach((el, i) => {
          const s = el.dataset.start !== undefined ? +el.dataset.start : 1300 + i * 100;
          const u = clamp((t - s) / 260);
          const sc = 1 - 0.11 * Math.sin(Math.PI * u);
          el.style.transform = `scale(${sc.toFixed(3)})`;
        });
      });
    }

    const counts = [...document.querySelectorAll('[data-count]')];
    if (counts.length) {
      anims.push(t => {
        counts.forEach(el => {
          const target = +el.dataset.target;
          const s = +(el.dataset.start || 200);
          const dur = +(el.dataset.dur || 900);
          const p = ease(clamp((t - s) / dur));
          const prefix = el.dataset.prefix || '';
          const suffix = el.dataset.suffix || '';
          const val = target * p;
          const text = el.dataset.decimals ? val.toFixed(+el.dataset.decimals) : fmt(val);
          el.textContent = prefix + text + suffix;
        });
      });
    }
  }

  function renderAt(t) {
    anims.forEach(fn => fn(t));
  }

  function init() {
    document.querySelectorAll('[data-chart]').forEach(root => {
      const name = root.dataset.chart;
      if (builders[name]) builders[name](root);
    });
    const mode = document.body.dataset.mode || 'static';
    if (mode === 'motion') initMotion();
    const params = new URLSearchParams(location.search);
    if (mode === 'motion' && params.has('t')) {
      renderAt(Number(params.get('t')));
      return;
    }
    if (mode === 'motion') {
      const END = 2600, HOLD = 900, CYCLE = END + HOLD;
      let t0 = null;
      const tick = ts => {
        if (t0 === null) t0 = ts;
        const raw = (ts - t0) % CYCLE;
        renderAt(raw > END ? END : raw);
        requestAnimationFrame(tick);
      };
      renderAt(0);
      requestAnimationFrame(tick);
    } else {
      renderAt(1e9);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
