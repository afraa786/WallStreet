"use client";

import {
  CandlestickChart, TrendingUp, Star, Activity, Gauge, MessageSquareText,
  ReceiptText, Scale, Clock, PieChart, LineChart, BellRing,
} from "lucide-react";
import PhoneScroll from "@/components/ui/phone-scroll";
import { marketsScreen, stockScreen, taxScreen, portfolioScreen } from "@/components/app-ui/AppScreens";

function Features({ items }) {
  return (
    <ul className="ps-features">
      {items.map(([Icon, title, text]) => (
        <li key={title}>
          <span className="ps-ico"><Icon size={18} strokeWidth={2} /></span>
          <div><strong>{title}</strong><span>{text}</span></div>
        </li>
      ))}
    </ul>
  );
}

const sections = [
  {
    id: "markets", tone: "beige",
    eyebrow: "Markets",
    headline: "The whole market, at a glance.",
    subline: "Nifty 50, Sensex and Bank Nifty up top, today's biggest movers and your own watchlist below. Everything on NSE and BSE in one screen.",
    screen: marketsScreen,
    items: [
      [CandlestickChart, "Candlestick charts", "Day, week, month and year views for indices and every stock you follow."],
      [TrendingUp, "Top gainers and losers", "See what is moving the market today."],
      [Star, "Your watchlist", "Keep the stocks you care about one tap away."],
    ],
  },
  {
    id: "signals", tone: "sky", reverse: true,
    eyebrow: "Signals",
    headline: "Signals you can actually read.",
    subline: "WallStreet reads RSI, MACD, moving averages and Bollinger Bands for each stock, then tells you what they mean in plain English.",
    screen: stockScreen,
    items: [
      [Activity, "Buy, sell or hold", "One clear signal and its strength, built from all the indicators together."],
      [Gauge, "Momentum and risk", "Gauges that show how strong the move is and how bumpy the ride could be."],
      [MessageSquareText, "The reason, explained", "Why the signal is what it is, without the jargon."],
    ],
  },
  {
    id: "tax", tone: "mint",
    eyebrow: "Capital gains tax",
    headline: "Know your tax before you sell.",
    subline: "Log your trades and WallStreet works out your short and long-term capital gains for the year, with every step shown so you can check it.",
    screen: taxScreen,
    items: [
      [ReceiptText, "STCG and LTCG, automatically", "Held 12 months or less: short-term at 20%. Longer: long-term at 12.5%, with the first ₹1.25 lakh a year tax-free."],
      [Scale, "Losses set off for you", "Short-term losses reduce both kinds of gains; long-term losses reduce long-term gains."],
      [Clock, "Wait or sell?", "The what-if planner shows the tax today and whether holding a little longer makes the gain long-term."],
    ],
  },
  {
    id: "portfolio", tone: "lilac", reverse: true,
    eyebrow: "Portfolio and alerts",
    headline: "Your money, clearly laid out.",
    subline: "See how your portfolio is split, what you have invested and how much you are up, and get an email the moment a price crosses your target.",
    screen: portfolioScreen,
    items: [
      [PieChart, "Allocation at a glance", "How much of your money sits in each stock."],
      [LineChart, "Profit and loss", "Total invested, overall P&L and today's change."],
      [BellRing, "Price alerts", "Set a price above or below and get an email when it is crossed."],
    ],
  },
];

export default function Showcase() {
  return (
    <>
      {sections.map((s) => (
        <PhoneScroll key={s.id} id={s.id} tone={s.tone} eyebrow={s.eyebrow} headline={s.headline}
          subline={s.subline} screen={s.screen} reverse={s.reverse}>
          <Features items={s.items} />
        </PhoneScroll>
      ))}
      <p className="ps-disclaimer">App screens show sample data.</p>
    </>
  );
}
