// Recreation of the PaisaIQ Flutter app (tax-frontend/lib) for the phone mockup:
// black trading palette, Space Mono, uppercase section labels, teal/red P&L.
// Figures are sample data; the tax block follows TaxEngineService rules
// (FIFO per coin, 30% on profits only, losses not deductible, 1% TDS on sells).

import {
  Plus, Settings, CandlestickChart, ReceiptText, Wallet, PlayCircle,
} from "lucide-react";

const inr = (v) =>
  "₹" + v.toLocaleString("en-IN", { minimumFractionDigits: 0, maximumFractionDigits: 0 });

const trending = [
  { s: "SOL", c: 3.4 }, { s: "PEPE", c: 11.2 }, { s: "ARB", c: -2.1 }, { s: "TON", c: 1.7 },
];
const watchlist = [
  { n: "Bitcoin", s: "BTC", usd: "$84,210.50", inr: "₹70,23,400", c: 1.82 },
  { n: "Ethereum", s: "ETH", usd: "$3,120.18", inr: "₹2,60,210", c: -0.94 },
  { n: "Solana", s: "SOL", usd: "$142.36", inr: "₹11,872", c: 3.41 },
];
const trades = [
  { t: "SELL", s: "SOL", q: "4", p: 10500, ex: "CoinDCX", d: "14 Feb 2026", total: 42000 },
  { t: "SELL", s: "ETH", q: "0.5", p: 260000, ex: "WazirX", d: "02 Jan 2026", total: 130000 },
  { t: "SELL", s: "BTC", q: "0.02", p: 7200000, ex: "CoinDCX", d: "18 Nov 2025", total: 144000 },
  { t: "BUY", s: "SOL", q: "10", p: 12000, ex: "CoinDCX", d: "09 Aug 2025", total: 120000 },
  { t: "BUY", s: "ETH", q: "1.2", p: 210000, ex: "WazirX", d: "21 Jun 2025", total: 252000 },
  { t: "BUY", s: "BTC", q: "0.05", p: 5800000, ex: "CoinDCX", d: "04 May 2025", total: 290000 },
];
const perCoin = [
  { s: "BTC", pnl: 28000 }, { s: "ETH", pnl: 25000 }, { s: "SOL", pnl: -6000 },
];
const profit = 53000, loss = 6000, tax = 15900, tdsPaid = 3160, netDue = 12740;
const buyVal = 662000, sellVal = 316000;

// Deterministic 30-candle series for the BTC / USD 30D chart.
function candles() {
  let seed = 7, price = 78;
  const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
  return Array.from({ length: 30 }, (_, i) => {
    const open = price;
    const close = open + (rnd() - 0.44) * 4 + (i > 18 ? 0.5 : 0);
    const high = Math.max(open, close) + rnd() * 1.6;
    const low = Math.min(open, close) - rnd() * 1.6;
    price = close;
    return { open, close, high, low };
  });
}

function Chart() {
  const data = candles();
  const max = Math.max(...data.map((d) => d.high));
  const min = Math.min(...data.map((d) => d.low));
  const H = 150, W = 300, step = W / data.length;
  const y = (v) => ((max - v) / (max - min)) * (H - 8) + 4;
  return (
    <svg className="pa-chart" viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" aria-hidden="true">
      {[0.25, 0.5, 0.75].map((g) => (
        <line key={g} x1="0" x2={W} y1={H * g} y2={H * g} stroke="#222" strokeWidth="1" />
      ))}
      {data.map((d, i) => {
        const up = d.close >= d.open;
        const col = up ? "#26A69A" : "#EF5350";
        const x = i * step + step / 2;
        return (
          <g key={i}>
            <line x1={x} x2={x} y1={y(d.high)} y2={y(d.low)} stroke={col} strokeWidth="1" />
            <rect x={x - step * 0.32} width={step * 0.64}
              y={y(Math.max(d.open, d.close))}
              height={Math.max(1, Math.abs(y(d.open) - y(d.close)))} fill={col} />
          </g>
        );
      })}
    </svg>
  );
}

const Label = ({ children }) => <p className="pa-label">{children}</p>;
const pct = (c) => `${c >= 0 ? "+" : ""}${c.toFixed(2)}%`;

export function AppHeader() {
  return (
    <div className="pa-appbar">
      <span>PAISAIQ</span>
      <span className="pa-actions"><Plus size={17} /><Settings size={15} color="#AAAAAA" /></span>
    </div>
  );
}

export function AppBody() {
  return (
    <div className="pa-body">
      <div className="pa-ticker">
        <span>MCAP <b>$3.21T</b></span>
        <span>BTC DOM <b>54.2%</b></span>
        <span>24H <b className="up">+1.4%</b></span>
      </div>

      <div className="pa-chart-head">
        <b>BITCOIN</b><small>/ USD  30D</small>
        <span className="pa-chips"><i className="on">BTC</i><i>ETH</i><i>SOL</i></span>
      </div>
      <Chart />

      <Label>TRENDING</Label>
      <div className="pa-trending">
        {trending.map((t) => (
          <div key={t.s} className="pa-card pa-trend">
            <b>{t.s}</b>
            <span className={t.c >= 0 ? "up" : "down"}>{pct(t.c)}</span>
          </div>
        ))}
      </div>

      <Label>WATCHLIST</Label>
      <div className="pa-list">
        {watchlist.map((c) => (
          <div key={c.s} className="pa-card pa-coin">
            <span className="pa-avatar">{c.n[0]}</span>
            <span className="pa-grow"><b>{c.n}</b><small>{c.s}</small></span>
            <span className="pa-right"><b>{c.usd}</b><small>{c.inr}</small></span>
            <span className={`pa-chip ${c.c >= 0 ? "up" : "down"}`}>{pct(c.c)}</span>
          </div>
        ))}
      </div>

      <Label>TRADES · FY 2025-26</Label>
      <div className="pa-summary">
        <span><small>TRADES</small><b>{trades.length}</b></span>
        <span><small>BUY VAL</small><b className="up">{inr(buyVal)}</b></span>
        <span><small>SELL VAL</small><b className="down">{inr(sellVal)}</b></span>
        <span><small>TDS PAID</small><b className="muted">{inr(tdsPaid)}</b></span>
      </div>
      <div className="pa-list">
        {trades.map((t, i) => (
          <div key={i} className="pa-card pa-trade">
            <span className={`pa-type ${t.t === "BUY" ? "up" : "down"}`}>{t.t}</span>
            <span className="pa-grow">
              <b>{t.s}</b>
              <small>{t.q} × {inr(t.p)} · {t.ex}</small>
              <small>{t.d}</small>
            </span>
            <span className="pa-right">
              <b>{inr(t.total)}</b>
              {t.t === "SELL" && <small className="down">TDS {inr(t.total * 0.01)}</small>}
            </span>
          </div>
        ))}
      </div>

      <Label>TAX SUMMARY · SECTION 115BBH</Label>
      <div className="pa-card pa-tax">
        {perCoin.map((c) => (
          <div key={c.s} className="pa-row">
            <span>{c.s} <small>FIFO</small></span>
            <b className={c.pnl >= 0 ? "up" : "down"}>{c.pnl >= 0 ? "+" : "−"}{inr(Math.abs(c.pnl))}</b>
          </div>
        ))}
        <hr />
        <div className="pa-row"><span>Total profit</span><b>{inr(profit)}</b></div>
        <div className="pa-row"><span>Loss (not deductible)</span><b className="muted">{inr(loss)}</b></div>
        <div className="pa-row"><span>Tax @ 30%</span><b>{inr(tax)}</b></div>
        <div className="pa-row"><span>TDS paid (194S)</span><b className="muted">−{inr(tdsPaid)}</b></div>
        <hr />
        <div className="pa-row pa-due"><span>NET TAX DUE</span><b>{inr(netDue)}</b></div>
      </div>
      <div className="pa-spacer" />
    </div>
  );
}

export function AppNav() {
  const tabs = [
    [CandlestickChart, "Markets", true], [ReceiptText, "Trades"], [Wallet, "Portfolio"], [PlayCircle, "Learn"],
  ];
  return (
    <nav className="pa-nav" aria-hidden="true">
      {tabs.map(([Icon, label, on]) => (
        <span key={label} className={on ? "on" : ""}><Icon size={18} />{label}</span>
      ))}
    </nav>
  );
}
