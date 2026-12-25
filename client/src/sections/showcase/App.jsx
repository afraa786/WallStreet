"use client";

import {
  IconChartCandle, IconTrendingUp, IconStar, IconBuildingBank,
  IconActivity, IconGauge, IconMessage2, IconChartDots,
  IconReceiptTax, IconScale, IconClockHour4, IconFileDownload,
  IconChartPie, IconChartLine, IconBellRinging, IconWallet,
} from "@tabler/icons-react";
import PhoneScroll from "@/components/ui/phone-scroll";
import { marketsScreen, stockScreen, taxScreen, portfolioScreen } from "@/components/app-ui/AppScreens";

function Features({ items }) {
  return (
    <ul className="ps-features">
      {items.map(([Icon, title, text]) => (
        <li key={title}>
          <span className="ps-ico"><Icon size={22} stroke={1.75} /></span>
          <div><strong>{title}</strong><span>{text}</span></div>
        </li>
      ))}
    </ul>
  );
}

// "Portfolio and alerts" -> "Portfolio & Alerts", for the vertical background word.
const titleCase = (t) => t.replace(/ and /gi, " & ").replace(/\b\w/g, (c) => c.toUpperCase());

const sections = [
  {
    id: "markets", tone: "beige",
    eyebrow: "Markets",
    headline: "The market, at a glance.",
    subline: "Indices, today's biggest movers and your own watchlist. Everything on NSE and BSE, in one screen.",
    screen: marketsScreen,
    items: [
      [IconBuildingBank, "Indices, live", "Nifty 50, Sensex and Bank Nifty with their day change, always at the top of the screen."],
      [IconChartCandle, "Candlestick charts", "Day, week, month and year views for every index and stock you follow."],
      [IconTrendingUp, "Top gainers and losers", "See which stocks are moving the market today, and by how much."],
      [IconStar, "Your watchlist", "Keep the stocks you care about one tap away, with live price and day change for each."],
    ],
  },
  {
    id: "signals", tone: "sky", reverse: true,
    eyebrow: "Signals",
    headline: "Signals you can actually read.",
    subline: "WallStreet reads RSI, MACD, moving averages and Bollinger Bands for each stock, then tells you what they mean in plain English.",
    screen: stockScreen,
    items: [
      [IconActivity, "Buy, sell or hold", "One clear signal and its strength, built from all the indicators together instead of one at a time."],
      [IconGauge, "Momentum and risk", "Gauges that show how strong the move is and how bumpy the ride could be, on a simple 0 to 100 scale."],
      [IconMessage2, "The reason, explained", "Why the signal is what it is, in a sentence or two, without the jargon."],
      [IconChartDots, "Key stats", "52-week high and low, 20 and 50-day averages, P/E and market cap for every stock."],
    ],
  },
  {
    id: "tax", tone: "mint",
    eyebrow: "Capital gains tax",
    headline: "Know your tax before you sell.",
    subline: "Log your trades and WallStreet works out your short and long-term capital gains for the year, with every step shown so you can check it.",
    screen: taxScreen,
    items: [
      [IconReceiptTax, "STCG and LTCG, automatically", "Held 12 months or less: short-term at 20%. Longer: long-term at 12.5%, with the first ₹1.25 lakh a year tax-free."],
      [IconScale, "Losses set off for you", "Short-term losses reduce both kinds of gains; long-term losses reduce long-term gains."],
      [IconClockHour4, "Wait or sell?", "The what-if planner shows the tax if you sell today, and whether holding a little longer makes the gain long-term."],
      [IconFileDownload, "Year-end report", "Download a capital gains report for the financial year with every trade and the full calculation."],
    ],
  },
  {
    id: "portfolio", tone: "lilac", reverse: true,
    eyebrow: "Portfolio and alerts",
    headline: "Your money, clearly laid out.",
    subline: "See how your portfolio is split, what you have invested and how much you are up, and get an email the moment a price crosses your target.",
    screen: portfolioScreen,
    items: [
      [IconChartPie, "Allocation at a glance", "How much of your money sits in each stock, so you can spot when one holding gets too big."],
      [IconChartLine, "Profit and loss", "Total invested, overall profit and loss and today's change, in rupees and percent."],
      [IconWallet, "More than one portfolio", "Keep long-term investments and short-term trades apart, each with its own summary."],
      [IconBellRinging, "Price alerts", "Set a price above or below for any stock and get an email the moment it is crossed."],
    ],
  },
];

export default function Showcase() {
  return (
    <>
      {sections.map((s, i) => (
        <PhoneScroll key={s.id} id={s.id} tone={s.tone} headline={s.headline}
          subline={s.subline} screen={s.screen} reverse={s.reverse}
          spine={titleCase(s.eyebrow)} spineSide={i % 2 ? "right" : "left"}>
          <Features items={s.items} />
        </PhoneScroll>
      ))}
      <p className="ps-disclaimer">App screens show sample data.</p>
    </>
  );
}
