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
    subline: "The four main indices, today's biggest NIFTY 50 movers and your own watchlist of NSE and BSE stocks, on one screen.",
    screen: marketsScreen,
    items: [
      [IconBuildingBank, "Indices, live", "NIFTY 50, SENSEX, BANK NIFTY and NIFTY IT with their day change, along the top of the screen."],
      [IconChartCandle, "Candlestick charts", "One, three, six and twelve-month candles for any stock on your watchlist. Tap a candle to see its open, high, low and close."],
      [IconTrendingUp, "Top gainers and losers", "The five biggest gainers and losers in the NIFTY 50 today, one tap from their charts."],
      [IconStar, "Your watchlist", "Add any NSE or BSE stock by name or ticker. Each shows its price, day change and current signal."],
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
      [IconGauge, "A risk score", "How volatile the stock has been, on a simple 1 to 10 bar, next to the RSI, MACD and moving averages behind the signal."],
      [IconMessage2, "The reason, explained", "Why the signal is what it is, in a sentence or two, without the jargon."],
      [IconChartDots, "Key stats", "Previous close, the day's high and low, volume, the 52-week range and the change over a week and a month."],
    ],
  },
  {
    id: "tax", tone: "mint",
    eyebrow: "Capital gains tax",
    headline: "Know your tax before you sell.",
    subline: "Log your trades and WallStreet works out your short and long-term capital gains for the financial year, matching each sale to the shares it came from.",
    screen: taxScreen,
    items: [
      [IconReceiptTax, "STCG and LTCG, automatically", "Held 12 months or less: short-term at 20%. Longer: long-term at 12.5%, with the first ₹1.25 lakh a year tax-free."],
      [IconScale, "Losses set off for you", "Short-term losses reduce both kinds of gains; long-term losses reduce long-term gains."],
      [IconClockHour4, "Wait or sell?", "The what-if planner shows the tax if you sell today, and whether holding a little longer makes the gain long-term."],
      [IconFileDownload, "Year-end report", "Download a PDF for the financial year with the summary, every matched sale and the full calculation."],
    ],
  },
  {
    id: "portfolio", tone: "lilac", reverse: true,
    eyebrow: "Portfolio and alerts",
    headline: "Your money, clearly laid out.",
    subline: "See what your shares are worth, how much you are up and which holdings have turned long-term, and get an email the moment a price crosses your target.",
    screen: portfolioScreen,
    items: [
      [IconChartLine, "Profit and loss", "Total value, amount invested, overall profit and loss, today's change and a 30-day chart."],
      [IconChartPie, "Allocation and holding period", "Each holding shows its share of the portfolio and whether it is long-term yet, so you know what a sale would cost in tax."],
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
