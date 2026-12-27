// CoinFlow × Lieflat Charts — icon definitions (24×24 grid)
// Colors come from CSS custom properties per surface:
//   currentColor → ink, var(--hair) → hairline detail, var(--slot) → cutout
// No gradients, no shadows, no colored accents.

const svg = (body) => `<svg viewBox="0 0 24 24" fill="none" aria-hidden="true">${body}</svg>`;

/* ── Direction A · Ink Solid（实心墨块 + 圆头线） ─────────────── */
export const A = {
  home: svg(`
    <path d="M3.9 10.7 12 3.7l8.1 7" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
    <rect x="5.9" y="15.2" width="2.8" height="5" rx="1.4" fill="currentColor"/>
    <rect x="10.6" y="12.2" width="2.8" height="8" rx="1.4" fill="currentColor"/>
    <rect x="15.3" y="16.6" width="2.8" height="3.6" rx="1.4" fill="currentColor"/>`),
  records: svg(`
    <rect x="4" y="3.4" width="16" height="17.2" rx="2.6" fill="none" stroke="currentColor" stroke-width="1.7"/>
    <path d="M7.3 8.2h4.2M7.3 12h3.4M7.3 15.8h4.8" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"/>
    <circle cx="16.3" cy="8.2" r="1.15" fill="currentColor"/>
    <circle cx="16.3" cy="12" r="1.15" fill="currentColor"/>
    <circle cx="16.3" cy="15.8" r="1.15" fill="currentColor"/>`),
  aa: svg(`
    <circle cx="8" cy="7.6" r="2.5" fill="currentColor"/>
    <path d="M4.1 19.8c0-4.1 1.6-6.2 3.9-6.2s3.9 2.1 3.9 6.2Z" fill="currentColor"/>
    <circle cx="16.6" cy="8.8" r="1.95" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <path d="M13.7 19.8c0-3.1 1.2-4.8 2.9-4.8s2.9 1.7 2.9 4.8" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>`),
  stats: svg(`
    <rect x="3.8" y="13.2" width="3.1" height="7" rx="1.55" fill="currentColor"/>
    <rect x="8.5" y="9.2" width="3.1" height="11" rx="1.55" fill="currentColor"/>
    <rect x="13.2" y="4.6" width="3.1" height="15.6" rx="1.55" fill="currentColor"/>
    <rect x="17.9" y="11" width="3.1" height="9.2" rx="1.55" fill="currentColor"/>`),
  me: svg(`
    <circle cx="12" cy="7.6" r="3.1" fill="currentColor"/>
    <path d="M4.7 20c0-4.3 2.5-6.5 7.3-6.5s7.3 2.2 7.3 6.5Z" fill="currentColor"/>`),
  food: svg(`
    <path d="M4 12h16c0 4.5-3.6 7.8-8 7.8S4 16.5 4 12Z" fill="currentColor"/>
    <path d="M8.5 4.3v3.2M12 3.4v4.2M15.5 4.3v3.2" fill="none" stroke="var(--hair)" stroke-width="1.5" stroke-linecap="round"/>
    <path d="M7.6 21.1h8.8" fill="none" stroke="var(--hair)" stroke-width="1.2" stroke-linecap="round"/>`),
  transport: svg(`
    <rect x="7.6" y="4.6" width="8.8" height="6.2" rx="2.2" fill="currentColor"/>
    <rect x="3.4" y="9.4" width="17.2" height="7" rx="2.8" fill="currentColor"/>
    <circle cx="7.8" cy="17.4" r="2.4" fill="currentColor"/>
    <circle cx="16.2" cy="17.4" r="2.4" fill="currentColor"/>`),
  shopping: svg(`
    <path d="M8.5 8.4V6.8c0-2 1.4-3.6 3.5-3.6s3.5 1.6 3.5 3.6v1.6" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/>
    <rect x="4.5" y="8.4" width="15" height="12.4" rx="2.6" fill="currentColor"/>
    <circle cx="12" cy="14.6" r="1.6" fill="var(--slot)"/>`),
  housing: svg(`
    <path d="M12 3.5 21 10.9v9.3H3v-9.3Z" fill="currentColor"/>
    <rect x="10.2" y="13.6" width="3.6" height="6.6" rx="1" fill="var(--slot)"/>`),
  fun: svg(`
    <circle cx="12" cy="12" r="8.8" fill="currentColor"/>
    <path d="M10.1 8.3 16.2 12l-6.1 3.7Z" fill="var(--slot)"/>`),
  medical: svg(`
    <circle cx="12" cy="12" r="8.8" fill="currentColor"/>
    <path d="M12 7.6v8.8M7.6 12h8.8" fill="none" stroke="var(--slot)" stroke-width="2.2" stroke-linecap="round"/>`),
  edu: svg(`
    <path d="M12 6.4C10.2 4.7 7.4 4.2 4.2 4.8v13.8c3.2-.6 6-.1 7.8 1.6 1.8-1.7 4.6-2.2 7.8-1.6V4.8c-3.2-.6-6-.1-7.8 1.6Z" fill="currentColor"/>
    <path d="M12 6.4v13.8" fill="none" stroke="var(--slot)" stroke-width="1.5"/>
    <path d="M7.4 9.2h2.2M7.4 12.4h2.2M14.4 9.2h2.2M14.4 12.4h2.2" fill="none" stroke="var(--slot)" stroke-width="1.4" stroke-linecap="round"/>`),
  salary: svg(`
    <circle cx="12" cy="12" r="8.8" fill="currentColor"/>
    <path d="M9.4 7.4 12 11.4l2.6-4M12 11.4v5.8M9 12.6h6M9 15h6" fill="none" stroke="var(--slot)" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>`),
  transfer: svg(`
    <path d="M4.6 8.8h14.2M15.6 5.6l3.2 3.2-3.2 3.2M19.4 15.2H5.2M8.4 12l-3.2 3.2 3.2 3.2" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/>`),
  other: svg(`
    <circle cx="6.6" cy="12" r="1.8" fill="currentColor"/>
    <circle cx="12" cy="12" r="1.8" fill="currentColor"/>
    <circle cx="17.4" cy="12" r="1.8" fill="currentColor"/>`),
  add: svg(`
    <path d="M12 4.6v14.8M4.6 12h14.8" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"/>`),
  search: svg(`
    <circle cx="10.6" cy="10.6" r="6.1" fill="none" stroke="currentColor" stroke-width="1.9"/>
    <path d="M15.2 15.2 19.8 19.8" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"/>`),
  camera: svg(`
    <rect x="3.2" y="6.3" width="17.6" height="13.4" rx="3" fill="none" stroke="currentColor" stroke-width="1.8"/>
    <circle cx="12" cy="13" r="3.2" fill="currentColor"/>
    <circle cx="17.1" cy="9.3" r="0.95" fill="currentColor"/>`),
  mic: svg(`
    <rect x="9" y="3" width="6" height="10.4" rx="3" fill="currentColor"/>
    <path d="M5.6 11.2c0 3.8 2.6 6.4 6.4 6.4s6.4-2.6 6.4-6.4" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>
    <path d="M12 17.6v3.1M8.8 20.7h6.4" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>`),
  filter: svg(`
    <path d="M3.4 7.2h17.2M3.4 12h17.2M3.4 16.8h17.2" fill="none" stroke="var(--hair)" stroke-width="1.4" stroke-linecap="round"/>
    <circle cx="15.2" cy="7.2" r="2.1" fill="currentColor"/>
    <circle cx="8.4" cy="12" r="2.1" fill="currentColor"/>
    <circle cx="13.4" cy="16.8" r="2.1" fill="currentColor"/>`),
  export: svg(`
    <path d="M4 13v5.2c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V13" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>
    <path d="M12 3.6v9.8M8.5 7.1 12 3.6l3.5 3.5" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>`),
  brand: svg(`
    <path d="M17.4 7.6A7.4 7.4 0 1 0 17.4 16.4" fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round"/>
    <circle cx="12" cy="12" r="2.5" fill="currentColor"/>`),
};

/* ── Direction B · Tick & Hairline（发丝刻度 + 点） ───────────── */
export const B = {
  home: svg(`
    <path d="M4 10.8 12 3.8l8 7" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M5.9 10.8v9h12.2v-9" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="9.5" cy="14.4" r="1.15" fill="currentColor"/>
    <circle cx="14.5" cy="14.4" r="1.15" fill="currentColor"/>
    <circle cx="9.5" cy="17.4" r="1.15" fill="currentColor"/>
    <circle cx="14.5" cy="17.4" r="1.15" fill="currentColor"/>`),
  records: svg(`
    <path d="M4 7.4h8M4 12h6M4 16.6h9.4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>
    <circle cx="17" cy="7.4" r="1.3" fill="currentColor"/>
    <circle cx="15.2" cy="12" r="1.3" fill="currentColor"/>
    <circle cx="18.4" cy="16.6" r="1.3" fill="currentColor"/>`),
  aa: svg(`
    <circle cx="9.2" cy="12" r="5.6" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <circle cx="14.8" cy="12" r="5.6" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <circle cx="12" cy="12" r="1.8" fill="currentColor"/>`),
  stats: svg(`
    <path d="M4.2 20h15.6" fill="none" stroke="var(--hair)" stroke-width="1.2" stroke-linecap="round"/>
    <path d="M6.4 20v-6.6M10.3 20V11M14.2 20V8.4M18.1 20v-8.6" fill="none" stroke="var(--hair)" stroke-width="1.2"/>
    <circle cx="6.4" cy="13.4" r="1.5" fill="currentColor"/>
    <circle cx="10.3" cy="11" r="1.7" fill="currentColor"/>
    <circle cx="14.2" cy="8.4" r="2" fill="currentColor"/>
    <circle cx="18.1" cy="11.4" r="1.5" fill="currentColor"/>`),
  me: svg(`
    <circle cx="12" cy="7.8" r="2.8" fill="currentColor"/>
    <path d="M5 20c0-4 2.5-6.1 7-6.1s7 2.1 7 6.1" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>`),
  food: svg(`
    <path d="M4.2 12.2h15.6c0 4.2-3.5 7.4-7.8 7.4s-7.8-3.2-7.8-7.4Z" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/>
    <path d="M8.6 4.2v3.4M12 3.2v4.4M15.4 4.2v3.4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>
    <path d="M8 21.2h8" fill="none" stroke="var(--hair)" stroke-width="1.2" stroke-linecap="round"/>`),
  transport: svg(`
    <path d="M4.2 15.4v-2.9c0-1 .8-1.8 1.8-1.8h1.2l1.8-3.8c.4-.9 1.2-1.4 2.1-1.4h1.8c.9 0 1.7.5 2.1 1.4l1.8 3.8H18c1 0 1.8.8 1.8 1.8v2.9c0 .7-.5 1.2-1.2 1.2H5.4c-.7 0-1.2-.5-1.2-1.2Z" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/>
    <circle cx="8.2" cy="17.2" r="2.1" fill="currentColor"/>
    <circle cx="15.8" cy="17.2" r="2.1" fill="currentColor"/>`),
  shopping: svg(`
    <path d="M8.4 8.2V6.6C8.4 4.7 10 3.2 12 3.2s3.6 1.5 3.6 3.4v1.6" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>
    <rect x="4.5" y="8.2" width="15" height="12.4" rx="2.6" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <circle cx="12" cy="14.4" r="1.7" fill="currentColor"/>`),
  housing: svg(`
    <path d="M3.6 11.4 12 4.1l8.4 7.3" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>
    <rect x="5.6" y="11.4" width="12.8" height="8.8" rx="1.4" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <rect x="10.4" y="14.6" width="3.2" height="5.6" rx="1" fill="currentColor"/>`),
  fun: svg(`
    <circle cx="12" cy="12" r="8.4" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <path d="M10.2 8.6 16 12l-5.8 3.4Z" fill="currentColor"/>`),
  medical: svg(`
    <circle cx="12" cy="12" r="8.4" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <path d="M12 7.8v8.4M7.8 12h8.4" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round"/>`),
  edu: svg(`
    <path d="M12 6.2C10.4 4.6 7.8 4.2 4.6 4.8v13.8c3.2-.6 5.8-.2 7.4 1.4 1.6-1.6 4.2-2 7.4-1.4V4.8c-3.2-.6-5.8-.2-7.4 1.4Z" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/>
    <path d="M12 6.4v13.4" fill="none" stroke="var(--hair)" stroke-width="1.2"/>
    <path d="M7.4 9.2h2.2M7.4 12.4h2.2M14.4 9.2h2.2M14.4 12.4h2.2" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/>`),
  salary: svg(`
    <circle cx="12" cy="12" r="8.6" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <path d="M9.3 7.4 12 11.4l2.7-4M12 11.4v5.8M9 12.6h6M9 15h6" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>`),
  transfer: svg(`
    <path d="M4.6 8.8h14.2M15.6 5.6l3.2 3.2-3.2 3.2M19.4 15.2H5.2M8.4 12l-3.2 3.2 3.2 3.2" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>`),
  other: svg(`
    <circle cx="6.6" cy="12" r="1.5" fill="none" stroke="currentColor" stroke-width="1.5"/>
    <circle cx="12" cy="12" r="1.5" fill="none" stroke="currentColor" stroke-width="1.5"/>
    <circle cx="17.4" cy="12" r="1.5" fill="none" stroke="currentColor" stroke-width="1.5"/>`),
  add: svg(`
    <path d="M12 4.6v14.8M4.6 12h14.8" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>`),
  search: svg(`
    <circle cx="10.6" cy="10.6" r="6.1" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <path d="M15.2 15.2 19.8 19.8" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round"/>`),
  camera: svg(`
    <rect x="3.2" y="6.3" width="17.6" height="13.4" rx="3" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <circle cx="12" cy="13" r="3" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <circle cx="12" cy="13" r="1.1" fill="currentColor"/>
    <circle cx="17.1" cy="9.3" r="0.9" fill="currentColor"/>`),
  mic: svg(`
    <rect x="9" y="3" width="6" height="10.4" rx="3" fill="none" stroke="currentColor" stroke-width="1.6"/>
    <path d="M5.6 11.2c0 3.8 2.6 6.4 6.4 6.4s6.4-2.6 6.4-6.4" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>
    <path d="M12 17.6v3.1M8.8 20.7h6.4" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/>`),
  filter: svg(`
    <path d="M3.4 7.2h17.2M3.4 12h17.2M3.4 16.8h17.2" fill="none" stroke="var(--hair)" stroke-width="1.2" stroke-linecap="round"/>
    <circle cx="15.2" cy="7.2" r="1.8" fill="none" stroke="currentColor" stroke-width="1.5"/>
    <circle cx="8.4" cy="12" r="1.8" fill="none" stroke="currentColor" stroke-width="1.5"/>
    <circle cx="13.4" cy="16.8" r="1.8" fill="none" stroke="currentColor" stroke-width="1.5"/>`),
  export: svg(`
    <path d="M4 13v5.2c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V13" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>
    <path d="M12 3.6v9.8M8.5 7.1 12 3.6l3.5 3.5" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>`),
  brand: svg(`
    <path d="M17.4 7.6A7.4 7.4 0 1 0 17.4 16.4" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"/>
    <circle cx="12" cy="12" r="2.4" fill="none" stroke="currentColor" stroke-width="1.6"/>`),
};

export const LABELS = {
  home: ['首页', 'HOME'],
  records: ['账单', 'RECORDS'],
  aa: ['AA', 'SPLIT'],
  stats: ['统计', 'STATS'],
  me: ['我的', 'ME'],
  food: ['餐饮', 'FOOD'],
  transport: ['交通', 'TRANSIT'],
  shopping: ['购物', 'SHOPPING'],
  housing: ['住房', 'HOUSING'],
  fun: ['娱乐', 'FUN'],
  medical: ['医疗', 'MEDICAL'],
  edu: ['教育', 'EDUCATION'],
  salary: ['工资', 'SALARY'],
  transfer: ['转账', 'TRANSFER'],
  other: ['其他', 'OTHER'],
  add: ['记一笔', 'ADD'],
  search: ['搜索', 'SEARCH'],
  camera: ['截图记账', 'OCR'],
  mic: ['语音记账', 'VOICE'],
  filter: ['筛选', 'FILTER'],
  export: ['导出', 'EXPORT'],
  brand: ['CoinFlow', 'WORDMARK'],
};
