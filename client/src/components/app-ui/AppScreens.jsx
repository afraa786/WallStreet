// WallStreet app screens for the phone mockups, in the Flutter app's style
// (tax-frontend/lib/utils/theme.dart: black, #141414 cards, Space Mono, teal/red P&L).
// Content is the Indian stock market (NSE/BSE). All figures are sample data.
// Each screen has its own main visual so the four phones read differently:
// Markets = candlesticks, Stock = line chart + RSI gauge, Tax = gains bars, Portfolio = allocation donut.

import {
  IconPlus as Plus, IconSearch as Search, IconChartCandle as CandlestickChart, IconReceiptTax as ReceiptText,
  IconWallet as Wallet, IconPlayerPlay as PlayCircle, IconChevronLeft as ChevronLeft, IconBell as Bell,
  IconDownload as Download,
} from "@tabler/icons-react";

export const inr = (v, d = 0) =>
  "₹" + v.toLocaleString("en-IN", { minimumFractionDigits: d, maximumFractionDigits: d });
export const pct = (c) => `${c >= 0 ? "+" : ""}${c.toFixed(2)}%`;
const tone = (v) => (v >= 0 ? "up" : "down");

/* ── Sample data ─────────────────────────────────────────────── */
const indices = [
  { n: "NIFTY 50", v: "24,318.45", c: 0.62 },
  { n: "SENSEX", v: "79,982.10", c: 0.55 },
  { n: "BANK NIFTY", v: "52,140.30", c: -0.21 },
];
const watchlist = [
  { n: "Reliance Industries", s: "RELIANCE", p: 2948.6, c: 1.12 },
  { n: "Tata Consultancy", s: "TCS", p: 4112.35, c: -0.48 },
  { n: "HDFC Bank", s: "HDFCBANK", p: 1682.9, c: 0.86 },
  { n: "Infosys", s: "INFY", p: 1876.25, c: 1.94 },
  { n: "ICICI Bank", s: "ICICIBANK", p: 1248.1, c: -0.32 },
];
const movers = {
  gainers: [["TATAMOTORS", 3.8], ["ADANIENT", 2.9], ["INFY", 1.9]],
  losers: [["WIPRO", -2.4], ["ITC", -1.3], ["SBIN", -0.9]],
};
const trades = [
  { t: "SELL", s: "HDFCBANK", q: 25, p: 1640, d: "03 Dec 2025", held: "5 mo", kind: "STCL", gain: -2000 },
  { t: "SELL", s: "INFY", q: 30, p: 1870, d: "15 Nov 2025", held: "32 mo", kind: "LTCG", gain: 11100 },
  { t: "SELL", s: "TCS", q: 10, p: 4350, d: "20 Aug 2025", held: "7 mo", kind: "STCG", gain: 4500 },
  { t: "SELL", s: "RELIANCE", q: 20, p: 2950, d: "12 Jun 2025", held: "14 mo", kind: "LTCG", gain: 11000 },
];
const holdings = [
  { s: "HDFCBANK", value: 50487, pct: 29.4, color: "#26A69A" },
  { s: "RELIANCE", value: 44229, pct: 25.8, color: "#5B8DEF" },
  { s: "INFY", value: 37525, pct: 21.9, color: "#F5B442" },
  { s: "TCS", value: 20562, pct: 12.0, color: "#B57BFF" },
  { s: "ICICIBANK", value: 18722, pct: 10.9, color: "#EF5350" },
];

/* ── Visuals ─────────────────────────────────────────────────── */
function series(n, seed, start, drift) {
  let s = seed, price = start;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  return Array.from({ length: n }, (_, i) => {
    const open = price;
    const close = open + (rnd() - 0.44) * 4 + (i > n * 0.6 ? drift : 0);
    price = close;
    return { open, close, high: Math.max(open, close) + rnd() * 1.6, low: Math.min(open, close) - rnd() * 1.6 };
  });
}

function Candles({ height = 140, count = 30, seed = 7 }) {
  const data = series(count, seed, 78, 0.5);
  const max = Math.max(...data.map((d) => d.high)), min = Math.min(...data.map((d) => d.low));
  const H = 150, W = 300, step = W / data.length;
  const y = (v) => ((max - v) / (max - min)) * (H - 8) + 4;
  return (
    <svg className="au-chart" style={{ height }} viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" aria-hidden="true">
      {[0.25, 0.5, 0.75].map((g) => <line key={g} x1="0" x2={W} y1={H * g} y2={H * g} stroke="#222" />)}
      {data.map((d, i) => {
        const col = d.close >= d.open ? "#26A69A" : "#EF5350";
        const x = i * step + step / 2;
        return (
          <g key={i}>
            <line x1={x} x2={x} y1={y(d.high)} y2={y(d.low)} stroke={col} />
            <rect x={x - step * 0.32} width={step * 0.64} y={y(Math.max(d.open, d.close))}
              height={Math.max(1, Math.abs(y(d.open) - y(d.close)))} fill={col} />
          </g>
        );
      })}
    </svg>
  );
}

function AreaLine({ height = 130, color = "#5B8DEF", seed = 19, id }) {
  const pts = series(40, seed, 50, 0.7).map((d) => d.close);
  const max = Math.max(...pts), min = Math.min(...pts), W = 300, H = 120;
  const d = pts.map((v, i) => `${i ? "L" : "M"}${((i / (pts.length - 1)) * W).toFixed(1)},${(((max - v) / (max - min)) * (H - 12) + 6).toFixed(1)}`).join(" ");
  return (
    <svg className="au-chart" style={{ height }} viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" aria-hidden="true">
      <defs>
        <linearGradient id={id} x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor={color} stopOpacity=".45" /><stop offset="1" stopColor={color} stopOpacity="0" />
        </linearGradient>
      </defs>
      <path d={`${d} L${W},${H} L0,${H} Z`} fill={`url(#${id})`} />
      <path d={d} fill="none" stroke={color} strokeWidth="1.8" vectorEffect="non-scaling-stroke" />
    </svg>
  );
}

function Gauge({ value, label, color }) {
  const r = 26, c = 2 * Math.PI * r, arc = c * 0.75;
  return (
    <div className="au-gauge">
      <svg viewBox="0 0 64 64" aria-hidden="true">
        <circle cx="32" cy="32" r={r} fill="none" stroke="#222" strokeWidth="6" strokeDasharray={`${arc} ${c}`} transform="rotate(135 32 32)" strokeLinecap="round" />
        <circle cx="32" cy="32" r={r} fill="none" stroke={color} strokeWidth="6" strokeDasharray={`${(arc * value) / 100} ${c}`} transform="rotate(135 32 32)" strokeLinecap="round" />
      </svg>
      <b>{value}</b><small>{label}</small>
    </div>
  );
}

function Donut() {
  const r = 34, c = 2 * Math.PI * r;
  const lens = holdings.map((h) => (c * h.pct) / 100);
  const starts = lens.map((_, i) => lens.slice(0, i).reduce((a, b) => a + b, 0));
  return (
    <svg className="au-donut" viewBox="0 0 100 100" aria-hidden="true">
      {holdings.map((h, i) => (
        <circle key={h.s} cx="50" cy="50" r={r} fill="none" stroke={h.color} strokeWidth="14"
          strokeDasharray={`${lens[i] - 1.2} ${c}`} strokeDashoffset={-starts[i]} transform="rotate(-90 50 50)" />
      ))}
      <text x="50" y="47" textAnchor="middle" fill="#AAAAAA" fontSize="7" fontFamily="inherit">TOTAL</text>
      <text x="50" y="59" textAnchor="middle" fill="#fff" fontSize="10" fontWeight="700" fontFamily="inherit">₹1.72L</text>
    </svg>
  );
}

/* ── Building blocks ─────────────────────────────────────────── */
const Label = ({ children }) => <p className="au-label">{children}</p>;

function StockTile({ c }) {
  return (
    <div className="au-card au-coin">
      <span className="au-avatar">{c.s[0]}</span>
      <span className="au-grow"><b>{c.s}</b><small>{c.n} · NSE</small></span>
      <span className="au-right"><b>{inr(c.p, 2)}</b></span>
      <span className={`au-chip ${tone(c.c)}`}>{pct(c.c)}</span>
    </div>
  );
}

function AppBar({ title, back, icon = "plus" }) {
  return (
    <div className="au-appbar">
      <span className="au-title">{back && <ChevronLeft size={16} />}{title}</span>
      <span className="au-actions">
        {icon === "plus" && <><Search size={15} color="#AAAAAA" /><Plus size={17} /></>}
        {icon === "download" && <Download size={15} />}
      </span>
    </div>
  );
}

function Nav({ active }) {
  const tabs = [[CandlestickChart, "Markets"], [ReceiptText, "Tax"], [Wallet, "Portfolio"], [PlayCircle, "Learn"]];
  return (
    <nav className="au-nav" aria-hidden="true">
      {tabs.map(([Icon, label]) => <span key={label} className={label === active ? "on" : ""}><Icon size={18} />{label}</span>)}
    </nav>
  );
}

/* ── Screens ─────────────────────────────────────────────────── */
export const marketsScreen = {
  header: <AppBar title="WALLSTREET" />,
  footer: <Nav active="Markets" />,
  body: (
    <div className="au-body">
      <div className="au-indices">
        {indices.map((i) => (
          <div key={i.n} className="au-card au-index"><small>{i.n}</small><b>{i.v}</b><span className={tone(i.c)}>{pct(i.c)}</span></div>
        ))}
      </div>
      <div className="au-chart-head">
        <b>NIFTY 50</b><small>1M</small>
        <span className="au-chips"><i>1D</i><i>1W</i><i className="on">1M</i><i>1Y</i></span>
      </div>
      <Candles />
      <Label>TOP MOVERS TODAY</Label>
      <div className="au-movers">
        {[["GAINERS", movers.gainers, "up"], ["LOSERS", movers.losers, "down"]].map(([title, rows, cls]) => (
          <div key={title} className="au-card au-mover">
            <small className={cls}>{title}</small>
            {rows.map(([s, c]) => <div key={s} className="au-row"><span>{s}</span><b className={cls}>{pct(c)}</b></div>)}
          </div>
        ))}
      </div>
      <Label>WATCHLIST</Label>
      <div className="au-list">{watchlist.map((c) => <StockTile key={c.s} c={c} />)}</div>
      <div className="au-spacer" />
    </div>
  ),
};

export const stockScreen = {
  header: <AppBar title="INFY" back icon="none" />,
  footer: <Nav active="Markets" />,
  body: (
    <div className="au-body">
      <div className="au-price">
        <small>Infosys Ltd · NSE</small>
        <b>₹1,876.25</b>
        <span className="au-chip up">+₹35.70 (1.94%)</span>
      </div>
      <AreaLine id="au-stock" />
      <div className="au-chips au-range"><i>1D</i><i>1W</i><i>1M</i><i className="on">6M</i><i>1Y</i><i>5Y</i></div>
      <div className="au-pad">
        <div className="au-card au-verdict">
          <span className="au-badge up">BUY</span>
          <span className="au-grow"><b>Moderate</b><small>Price above 20 and 50-day averages</small></span>
        </div>
      </div>
      <Label>INDICATORS</Label>
      <div className="au-gauges">
        <Gauge value={61} label="RSI" color="#5B8DEF" />
        <Gauge value={68} label="MOMENTUM" color="#26A69A" />
        <Gauge value={38} label="RISK" color="#F5B442" />
      </div>
      <p className="au-explain">MACD has crossed above its signal line and RSI at 61 is strong but not overbought. Volatility is low for this stock.</p>
      <Label>KEY STATS</Label>
      <div className="au-grid">
        {[["52W HIGH", "₹2,006.45"], ["52W LOW", "₹1,358.35"], ["SMA 20", "₹1,842.10"], ["SMA 50", "₹1,790.60"], ["P/E", "28.4"], ["MKT CAP", "₹7.8L Cr"]].map(([k, v]) => (
          <div key={k} className="au-card au-stat"><small>{k}</small><b>{v}</b></div>
        ))}
      </div>
      <div className="au-spacer" />
    </div>
  ),
};

export const taxScreen = {
  header: <AppBar title="CAPITAL GAINS" icon="download" />,
  footer: <Nav active="Tax" />,
  body: (
    <div className="au-body">
      <div className="au-fy"><span className="on">FY 2025-26</span><span>FY 2024-25</span></div>
      <div className="au-pad">
        <div className="au-card au-taxhero">
          <small>TAX PAYABLE</small>
          <b>₹520</b>
          <span>incl. 4% cess</span>
        </div>
      </div>
      <Label>GAINS BY TYPE</Label>
      <div className="au-bars">
        {[["STCG", 4500, "#F5B442"], ["STCL", -2000, "#EF5350"], ["LTCG", 22100, "#26A69A"]].map(([k, v, col]) => (
          <div key={k} className="au-bar">
            <i style={{ height: `${(Math.abs(v) / 22100) * 100}%`, background: col }} />
            <b>{v < 0 ? "−" : ""}{inr(Math.abs(v))}</b><small>{k}</small>
          </div>
        ))}
      </div>
      <div className="au-pad">
        <div className="au-card au-tax">
          <div className="au-row"><span>Net STCG <small>after set-off</small></span><b>{inr(2500)}</b></div>
          <div className="au-row"><span>Tax @ 20% <small>Sec 111A</small></span><b>{inr(500)}</b></div>
          <div className="au-row"><span>LTCG</span><b>{inr(22100)}</b></div>
          <div className="au-row"><span>Exempt up to ₹1.25L <small>Sec 112A</small></span><b className="up">−{inr(22100)}</b></div>
          <div className="au-row"><span>Tax @ 12.5%</span><b>{inr(0)}</b></div>
          <hr />
          <div className="au-row au-due"><span>TOTAL + CESS</span><b>₹520</b></div>
        </div>
      </div>
      <Label>SELLS · FIFO MATCHED</Label>
      <div className="au-list">
        {trades.map((t) => (
          <div key={t.s} className="au-card au-trade">
            <span className={`au-type ${t.kind.startsWith("LT") ? "lt" : t.gain < 0 ? "down" : "st"}`}>{t.kind}</span>
            <span className="au-grow"><b>{t.s}</b><small>{t.q} × {inr(t.p)} · held {t.held}</small><small>{t.d}</small></span>
            <span className="au-right"><b className={tone(t.gain)}>{t.gain >= 0 ? "+" : "−"}{inr(Math.abs(t.gain))}</b></span>
          </div>
        ))}
      </div>
      <Label>WHAT-IF · SELL 15 ICICIBANK</Label>
      <div className="au-pad">
        <div className="au-card au-tax au-whatif">
          <div className="au-row"><span>Gain today <small>held 8 mo</small></span><b className="up">+{inr(2222)}</b></div>
          <div className="au-row"><span>Tax now <small>STCG 20%</small></span><b className="down">{inr(462)}</b></div>
          <div className="au-row"><span>Sell after 4 months <small>LTCG</small></span><b className="up">{inr(0)}</b></div>
        </div>
      </div>
      <div className="au-spacer" />
    </div>
  ),
};

export const portfolioScreen = {
  header: <AppBar title="PORTFOLIO" />,
  footer: <Nav active="Portfolio" />,
  body: (
    <div className="au-body">
      <div className="au-alloc">
        <Donut />
        <div className="au-legend">
          {holdings.map((h) => (
            <span key={h.s}><i style={{ background: h.color }} />{h.s}<b>{h.pct}%</b></span>
          ))}
        </div>
      </div>
      <div className="au-pad">
        <div className="au-card au-split">
          <span><small>INVESTED</small><b>{inr(152300)}</b></span>
          <span><small>P&amp;L</small><b className="up">+{inr(19225)}</b></span>
          <span><small>TODAY</small><b className="up">+0.75%</b></span>
        </div>
      </div>
      <Label>HOLDINGS</Label>
      <div className="au-list">
        {holdings.map((h) => (
          <div key={h.s} className="au-card au-coin">
            <span className="au-dot" style={{ background: h.color }} />
            <span className="au-grow"><b>{h.s}</b><small>NSE</small></span>
            <span className="au-right"><b>{inr(h.value)}</b><small>{h.pct}%</small></span>
          </div>
        ))}
      </div>
      <Label>PRICE ALERTS</Label>
      <div className="au-list">
        {[["RELIANCE", "ABOVE ₹3,000", true], ["INFY", "BELOW ₹1,800", true], ["TCS", "ABOVE ₹4,500", false]].map(([s, cond, on]) => (
          <div key={s} className="au-card au-coin">
            <span className="au-avatar"><Bell size={12} /></span>
            <span className="au-grow"><b>{s}</b><small>{cond}</small></span>
            <span className={`au-chip ${on ? "up" : "off"}`}>{on ? "ACTIVE" : "OFF"}</span>
          </div>
        ))}
      </div>
      <div className="au-spacer" />
    </div>
  ),
};
