"use client";
const capabilities = [
  ['Live NSE & BSE Prices', 'Follow NIFTY 50, SENSEX, BANK NIFTY and NIFTY IT and the stocks you care about, with live prices, day change and a candlestick chart for every company you track.'],
  ['Clear Signals', 'RSI, MACD, moving averages and Bollinger Bands are combined into one buy, sell or hold signal, with a risk score and a plain-English reason.'],
  ['Capital Gains, Worked Out', 'Every sell is matched against your earliest buys. Holdings of 12 months or less are short-term at 20%; longer ones are long-term at 12.5% above the ₹1.25 lakh exemption.'],
  ['Loss Set-Off', 'Short-term losses are set off against short-term and long-term gains, and long-term losses against long-term gains, exactly as the Income Tax Act allows.'],
  ['What-If Before You Sell', 'Enter a quantity and price to see the gain, the tax and what you take home. WallStreet tells you when waiting a few months would make the gain long-term.'],
  ['Portfolio & Alerts', 'See your holdings, allocation and profit and loss in one place, with each holding marked long or short-term, and get an email when a price crosses your target.'],
];

export default function App() {
  return <main>
    <section className="wallet-capabilities" aria-label="Features" id="features">
      <div className="section-container">
        <div className="capabilities-grid">
          {capabilities.map(([title, description]) => <div className="capability" key={title}>
            <h5>{title}</h5>
            <p>{description}</p>
          </div>)}
        </div>
      </div>
    </section>
  </main>;
}
