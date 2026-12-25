"use client";

import { CandlestickChart, ReceiptText, Calculator, BellRing } from "lucide-react";
import PhoneScroll from "@/components/ui/phone-scroll";
import { AppHeader, AppBody, AppNav } from "./AppScreen";

const features = [
  [CandlestickChart, "Live markets", "Prices in USD and INR, 30-day candlestick charts, trending coins and your watchlist."],
  [ReceiptText, "Every trade, logged", "Record buys and sells from WazirX, CoinDCX, Zebpay, Binance and more. 1% TDS is worked out for you."],
  [Calculator, "Tax, step by step", "FIFO cost basis per coin, 30% under Section 115BBH, TDS credit under 194S, and a sell simulator before you trade."],
  [BellRing, "Price alerts", "Get notified when a coin crosses the price you care about."],
];

export default function PaisaIQApp() {
  return (
    <PhoneScroll
      eyebrow="The PaisaIQ app"
      headline="Your crypto taxes, sorted."
      subline="Track the market, log your trades and see exactly what you owe under Indian crypto tax rules, all in one place."
      screen={{ header: <AppHeader />, body: <AppBody />, footer: <AppNav /> }}
    >
      <ul className="ps-features">
        {features.map(([Icon, title, text]) => (
          <li key={title}>
            <span className="ps-ico"><Icon size={18} strokeWidth={2} /></span>
            <div><strong>{title}</strong><span>{text}</span></div>
          </li>
        ))}
      </ul>
      <p className="ps-note">Figures shown in the app preview are sample data. Consult a CA before filing.</p>
    </PhoneScroll>
  );
}
