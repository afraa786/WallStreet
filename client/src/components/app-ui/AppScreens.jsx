// WallStreet app screens for the phone mockups. Each one mirrors a screen of the Flutter app in
// tax-frontend/lib/screens (Markets, Stock, Tax, Portfolio) with the same labels, layout and colours
// (tax-frontend/lib/utils/theme.dart). All figures are sample data.

import {
  IconPlus, IconArrowsLeftRight, IconBell, IconSettings, IconArrowLeft, IconStarFilled,
  IconChevronDown, IconFileTypePdf, IconFolderPlus, IconTrash, IconChartBar, IconPlayerPlay,
  IconChartCandle, IconReceiptTax, IconWallet,
} from "@tabler/icons-react";

// Indian digit grouping, like the app's formatInr: ₹1,25,000.00
const inr = (v, d = 2) =>
  "₹" + Math.abs(v).toLocaleString("en-IN", { minimumFractionDigits: d, maximumFractionDigits: d });
const signedInr = (v, d = 2) => `${v >= 0 ? "+" : "-"}${inr(v, d)}`;
const num = (v, d = 2) => v.toLocaleString("en-IN", { minimumFractionDigits: d, maximumFractionDigits: d });
const pct = (c) => `${c >= 0 ? "+" : ""}${c.toFixed(2)}%`;
const tone = (v) => (v >= 0 ? "up" : "down");

/* ── Sample data ─────────────────────────────────────────────── */
const indices = [
  ["NIFTY 50", 25296.65, 0.42],
  ["SENSEX", 82300.37, 0.38],
  ["BANK NIFTY", 63140.15, -0.26],
  ["NIFTY IT", 31625.75, 0.91],
];
const movers = [
  ["DRREDDY", 1352.4, 1.72],
  ["ADANIPORTS", 1825.2, 1.55],
  ["MAXHEALTH", 1111.4, 1.48],
  ["SUNPHARMA", 1712.8, 1.21],
];
const watchlist = [
  { s: "INFY", n: "Infosys Limited", p: 1876.25, c: 1.17, sig: "BUY" },
  { s: "RELIANCE", n: "Reliance Industries Limited", p: 2948.6, c: 0.64, sig: "HOLD" },
  { s: "HDFCBANK", n: "HDFC Bank Limited", p: 1682.9, c: -0.32, sig: "HOLD" },
  { s: "TCS", n: "Tata Consultancy Services Limited", p: 4112.35, c: -0.48, sig: "SELL" },
  { s: "ICICIBANK", n: "ICICI Bank Limited", p: 1248.1, c: 0.86, sig: "BUY" },
];
const priceOf = Object.fromEntries(watchlist.map((w) => [w.s, w.p]));

// Sells of FY 2025-26, matched to their buys first in, first out.
const lots = [
  { s: "HDFCBANK", q: 25, buy: "1 Jul 2025", sell: "3 Dec 2025", days: 155, lt: false, gain: -2000, rate: 20 },
  { s: "INFY", q: 30, buy: "15 Jul 2022", sell: "15 Nov 2025", days: 1219, lt: true, gain: 11100, rate: 12.5 },
  { s: "TCS", q: 10, buy: "20 Jan 2025", sell: "20 Aug 2025", days: 212, lt: false, gain: 4500, rate: 20 },
  { s: "RELIANCE", q: 20, buy: "10 Apr 2024", sell: "12 Jun 2025", days: 428, lt: true, gain: 11000, rate: 12.5 },
];
const tax = (() => {
  const stGain = lots.filter((l) => !l.lt && l.gain > 0).reduce((a, l) => a + l.gain, 0);
  const stLoss = -lots.filter((l) => !l.lt && l.gain < 0).reduce((a, l) => a + l.gain, 0);
  const ltGain = lots.filter((l) => l.lt && l.gain > 0).reduce((a, l) => a + l.gain, 0);
  const netSt = stGain - stLoss, netLt = ltGain;
  const exempt = Math.min(netLt, 125000), taxableLt = netLt - exempt;
  const stTax = netSt * 0.2, ltTax = taxableLt * 0.125, cess = (stTax + ltTax) * 0.04;
  return { stGain, stLoss, ltGain, netSt, netLt, exempt, taxableLt, stTax, ltTax, cess, total: stTax + ltTax + cess };
})();

const holdings = [
  { s: "HDFCBANK", q: 30, buy: 1520, lt: true },
  { s: "RELIANCE", q: 15, buy: 2610, lt: true },
  { s: "INFY", q: 20, buy: 1640, lt: false },
  { s: "TCS", q: 5, buy: 3950, lt: false },
  { s: "ICICIBANK", q: 15, buy: 1000, lt: true },
].map((h) => {
  const value = h.q * priceOf[h.s], invested = h.q * h.buy;
  return { ...h, value, invested, pnl: value - invested, pnlPct: ((value - invested) / invested) * 100 };
});
const totalValue = holdings.reduce((a, h) => a + h.value, 0);
const totalInvested = holdings.reduce((a, h) => a + h.invested, 0);

/* ── Charts ──────────────────────────────────────────────────── */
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

// Same drawing as the app's CandlestickChart: grid lines, wick, body, teal up and red down.
function Candles({ height = 150, count = 40, seed = 7 }) {
  const data = series(count, seed, 78, 0.5);
  const max = Math.max(...data.map((d) => d.high)), min = Math.min(...data.map((d) => d.low));
  const H = 150, W = 300, step = W / data.length;
  const y = (v) => ((max - v) / (max - min)) * (H - 8) + 4;
  return (
    <svg className="au-chart" style={{ height }} viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" aria-hidden="true">
      {[0.2, 0.4, 0.6, 0.8].map((g) => <line key={g} x1="0" x2={W} y1={H * g} y2={H * g} stroke="#1A1A1A" />)}
      {data.map((d, i) => {
        const col = d.close >= d.open ? "#26A69A" : "#EF5350";
        const x = i * step + step / 2;
        return (
          <g key={i}>
            <line x1={x} x2={x} y1={y(d.high)} y2={y(d.low)} stroke={col} />
            <rect x={x - step * 0.28} width={step * 0.55} y={y(Math.max(d.open, d.close))}
              height={Math.max(1, Math.abs(y(d.open) - y(d.close)))} fill={col} />
          </g>
        );
      })}
    </svg>
  );
}

// The portfolio's 30-day value line, filled underneath like the app's LineChart.
function ValueLine({ seed = 23, color = "#26A69A" }) {
  const pts = series(30, seed, 50, 0.6).map((d) => d.close);
  const max = Math.max(...pts), min = Math.min(...pts), W = 300, H = 100;
  const d = pts.map((v, i) => `${i ? "L" : "M"}${((i / (pts.length - 1)) * W).toFixed(1)},${(((max - v) / (max - min)) * (H - 16) + 8).toFixed(1)}`).join(" ");
  return (
    <svg className="au-line" viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" aria-hidden="true">
      <path d={`${d} L${W},${H} L0,${H} Z`} fill={color} fillOpacity=".12" />
      <path d={d} fill="none" stroke={color} strokeWidth="2" vectorEffect="non-scaling-stroke" />
    </svg>
  );
}

/* ── Building blocks, named after the app's widgets ─────────── */
const SectionLabel = ({ children, trailing }) => (
  <div className="au-label"><span>{children}</span>{trailing}</div>
);
const Chips = ({ items, on, className = "" }) => (
  <span className={`au-chips ${className}`}>{items.map((i) => <i key={i} className={i === on ? "on" : ""}>{i}</i>)}</span>
);
const Change = ({ v }) => <span className={`au-change ${tone(v)}`}>{pct(v)}</span>;
const TickerBox = ({ s }) => <span className="au-ticker">{s.slice(0, 4)}</span>;
const Badge = ({ signal, strength }) => (
  <span className={`au-badge ${signal === "BUY" ? "up" : signal === "SELL" ? "down" : "gray1"}`}>
    {strength ? `${signal} · ${strength}` : signal}
  </span>
);
const Metric = ({ k, v, cls = "", end }) => (
  <span className={`au-metric ${end ? "end" : ""}`}><small>{k}</small><b className={cls}>{v}</b></span>
);
const Line = ({ k, v, cls = "", bold }) => (
  <div className={`au-line-item ${bold ? "bold" : ""}`}><span>{k}</span><b className={cls}>{v}</b></div>
);

function AppBar({ title, back, actions }) {
  return (
    <div className="au-appbar">
      <span className="au-title">{back && <IconArrowLeft size={16} />}{title}</span>
      <span className="au-actions">{actions}</span>
    </div>
  );
}

function Nav({ active }) {
  const tabs = [[IconChartCandle, "Markets"], [IconReceiptTax, "Tax"], [IconWallet, "Portfolio"], [IconPlayerPlay, "Learn"]];
  return (
    <nav className="au-nav" aria-hidden="true">
      {tabs.map(([Icon, label]) => <span key={label} className={label === active ? "on" : ""}><Icon size={18} />{label}</span>)}
    </nav>
  );
}

/* ── Markets (dashboard_screen.dart) ─────────────────────────── */
export const marketsScreen = {
  header: (
    <AppBar title="WALLSTREET" actions={<>
      <IconPlus size={17} />
      <IconArrowsLeftRight size={15} color="#AAAAAA" />
      <IconBell size={15} color="#AAAAAA" />
      <IconSettings size={15} color="#AAAAAA" />
    </>} />
  ),
  footer: <Nav active="Markets" />,
  body: (
    <div className="au-body">
      <div className="au-indexstrip">
        {indices.map(([n, v, c]) => (
          <span key={n}><small>{n}</small><span><b>{num(v)}</b><Change v={c} /></span></span>
        ))}
      </div>
      <div className="au-chart-head">
        <b>INFY</b>
        <Chips items={["1M", "3M", "6M", "1Y"]} on="3M" />
      </div>
      <div className="au-stockchips"><Chips items={watchlist.map((w) => w.s)} on="INFY" className="left" /></div>
      <Candles />
      <SectionLabel trailing={<Chips items={["GAINERS", "LOSERS"]} on="GAINERS" />}>NIFTY 50 MOVERS</SectionLabel>
      <div className="au-movers">
        {movers.map(([s, p, c]) => (
          <div key={s} className="au-card au-mover"><b>{s}</b><small>{inr(p)}</small><Change v={c} /></div>
        ))}
      </div>
      <SectionLabel>WATCHLIST</SectionLabel>
      <div className="au-list">
        {watchlist.map((w) => (
          <div key={w.s} className="au-card au-tile">
            <TickerBox s={w.s} />
            <span className="au-grow">
              <b>{w.n}</b>
              <span className="au-sub">{w.s} · NSE <Badge signal={w.sig} /></span>
            </span>
            <span className="au-right"><b>{inr(w.p)}</b><Change v={w.c} /></span>
          </div>
        ))}
      </div>
      <div className="au-spacer" />
    </div>
  ),
};

/* ── Stock (stock_detail_screen.dart) ────────────────────────── */
const stats = [
  ["PREV CLOSE", inr(1854.55)], ["DAY HIGH", inr(1884.0)], ["DAY LOW", inr(1849.1)], ["VOLUME", "52.6L"],
  ["52W HIGH", inr(2006.45)], ["52W LOW", inr(1358.35)], ["1 WEEK", pct(2.84), "up"], ["1 MONTH", pct(6.12), "up"],
];
export const stockScreen = {
  header: <AppBar title="INFY" back actions={<IconStarFilled size={16} />} />,
  body: (
    <div className="au-body">
      <div className="au-price">
        <small className="gray1">Infosys Limited</small>
        <small>NSE · INFY.NS</small>
        <span className="au-price-row"><b>{inr(1876.25)}</b><span className="up">+₹21.70&nbsp;&nbsp;+1.17%</span></span>
      </div>
      <div className="au-pad"><Chips items={["1M", "3M", "6M", "1Y", "5Y"]} on="6M" className="left" /></div>
      <Candles seed={19} count={60} />
      <div className="au-card au-panel au-stats">
        {stats.map(([k, v, cls]) => <Metric key={k} k={k} v={v} cls={cls} />)}
      </div>
      <div className="au-card au-panel au-signal">
        <div className="au-panel-head"><span>TECHNICAL SIGNAL</span><Badge signal="BUY" strength="MODERATE" /></div>
        <p>Rising price action over the past week (+2.8%). RSI at 61 is strong but not overbought. MACD is above the signal line, a bullish crossover. Low volatility environment. Overall signal: BUY (moderate).</p>
        <div className="au-metrics3">
          <Metric k="RSI 14" v="61.2" /><Metric k="MACD" v="12.48" /><Metric k="SIGNAL" v="8.05" />
          <Metric k="SMA 7" v="1,861.30" /><Metric k="SMA 30" v="1,812.75" /><Metric k="BOLL UP" v="1,912.40" />
        </div>
        <small className="au-k">RISK</small>
        <div className="au-risk"><span><i style={{ width: "30%" }} /></span><b>3/10</b></div>
        <small className="au-note">Signals come from price history only. They are not investment advice.</small>
      </div>
      <div className="au-buttons">
        <span><IconBell size={12} />ALERT</span>
        <span><IconChartBar size={12} />HOLDING</span>
        <span><IconPlayerPlay size={12} />LEARN</span>
      </div>
      <div className="au-spacer" />
    </div>
  ),
};

/* ── Tax (tax_screen.dart, Summary tab) ──────────────────────── */
export const taxScreen = {
  header: (
    <AppBar title="TAX" actions={<>
      <span className="au-fy">FY 2025-26 <IconChevronDown size={11} /></span>
      <IconFileTypePdf size={15} color="#AAAAAA" />
    </>} />
  ),
  footer: <Nav active="Tax" />,
  body: (
    <div className="au-body">
      <div className="au-tabs"><span className="on">SUMMARY</span><span>TRADES</span><span>WHAT IF</span></div>
      <div className="au-card au-panel au-hero">
        <small>TAX PAYABLE · FY 2025-26</small>
        <b className="down">{inr(tax.total)}</b>
        <span>{lots.length} sells worth {inr(199600, 0)}, including 4% cess</span>
        <div className="au-metrics3">
          <Metric k="SHORT-TERM TAX" v={inr(tax.stTax, 0)} /><Metric k="LONG-TERM TAX" v={inr(tax.ltTax, 0)} />
          <Metric k="CESS" v={inr(tax.cess, 0)} end />
        </div>
      </div>
      <div className="au-card au-panel au-exempt">
        <div className="au-panel-head"><small>LONG-TERM EXEMPTION</small><b>{inr(tax.exempt, 0)} of ₹1,25,000</b></div>
        <span className="au-bar"><i style={{ width: `${(tax.exempt / 125000) * 100}%` }} /></span>
        <small className="gray1">{inr(125000 - tax.exempt, 0)} of long-term gains can still be booked tax-free this year.</small>
      </div>
      <div className="au-card au-panel au-lines">
        <Line k="Short-term gains (111A)" v={inr(tax.stGain)} cls="up" />
        <Line k="Short-term losses" v={inr(tax.stLoss)} cls="down" />
        <Line k="Long-term gains (112A)" v={inr(tax.ltGain)} cls="up" />
        <Line k="Long-term losses" v={inr(0)} cls="down" />
        <hr />
        <Line k="Net short-term after set-off" v={inr(tax.netSt)} />
        <Line k="Net long-term after set-off" v={inr(tax.netLt)} />
        <Line k="Taxable long-term" v={inr(tax.taxableLt)} />
        <hr />
        <Line k="Total tax" v={inr(tax.total)} bold />
      </div>
      <SectionLabel>EACH SALE, MATCHED FIFO</SectionLabel>
      <div className="au-list">
        {lots.map((l) => (
          <div key={l.s} className="au-card au-tile au-lot">
            <span className="au-grow">
              <span className="au-lot-head"><b>{l.s}</b><em className={l.lt ? "up" : "gray1"}>{l.lt ? "LTCG" : "STCG"}</em></span>
              <small>{l.q} sh · {l.buy} → {l.sell} · {l.days}d</small>
            </span>
            <span className="au-right"><b className={tone(l.gain)}>{signedInr(l.gain)}</b><small>at {l.rate}%</small></span>
          </div>
        ))}
      </div>
      <div className="au-spacer" />
    </div>
  ),
};

/* ── Portfolio (portfolio_screen.dart) ───────────────────────── */
export const portfolioScreen = {
  header: (
    <AppBar title="PORTFOLIO" actions={<>
      <IconFolderPlus size={15} color="#AAAAAA" />
      <IconTrash size={15} color="#AAAAAA" />
    </>} />
  ),
  footer: <Nav active="Portfolio" />,
  body: (
    <div className="au-body">
      <div className="au-card au-panel au-hero">
        <small>LONG TERM</small>
        <b>{inr(totalValue)}</b>
        <span className="up">{signedInr(totalValue - totalInvested)}&nbsp;&nbsp;{pct(((totalValue - totalInvested) / totalInvested) * 100)} overall</span>
        <div className="au-metrics3">
          <Metric k="INVESTED" v={inr(totalInvested, 0)} /><Metric k="TODAY" v="+₹1,280.40" cls="up" />
          <Metric k="HOLDINGS" v={String(holdings.length)} end />
        </div>
      </div>
      <div className="au-card au-panel au-valuechart">
        <small>LAST 30 DAYS</small>
        <ValueLine />
      </div>
      <SectionLabel>HOLDINGS</SectionLabel>
      <div className="au-list">
        {holdings.map((h) => (
          <div key={h.s} className="au-card au-holding">
            <div className="au-tile-row">
              <TickerBox s={h.s} />
              <span className="au-grow"><b>{h.s}</b><small>{h.q} × {inr(h.buy)}</small></span>
              <span className="au-right">
                <b>{inr(h.value)}</b>
                <small className={tone(h.pnl)}>{signedInr(h.pnl)} ({pct(h.pnlPct)})</small>
              </span>
            </div>
            <div className="au-alloc">
              <span className="au-bar gray"><i style={{ width: `${(h.value / totalValue) * 100}%` }} /></span>
              <small>{((h.value / totalValue) * 100).toFixed(1)}%</small>
              <em className={h.lt ? "up" : "gray1"}>{h.lt ? "LONG-TERM" : "SHORT-TERM"}</em>
            </div>
          </div>
        ))}
      </div>
      <div className="au-spacer" />
    </div>
  ),
};
