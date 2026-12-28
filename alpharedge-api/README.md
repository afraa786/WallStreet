# WallStreet API

Spring Boot backend for WallStreet, an app for the Indian stock market. It serves NSE and BSE prices, technical signals, portfolios, price alerts and capital gains tax on listed shares.

- Java 21, Spring Boot 3.3, MongoDB
- Market data from Yahoo Finance (public chart and search endpoints, no key needed)
- Swagger UI at `/swagger-ui.html` once running

## Run it

```bash
# MongoDB on localhost:27017, then:
mvn spring-boot:run -Dspring-boot.run.profiles=dev
```

The default profile connects to MongoDB Atlas and reads `MONGODB_USERNAME`, `MONGODB_PASSWORD`, `MAIL_USERNAME` and `MAIL_PASSWORD` from the environment (or a local `.env`, which is git-ignored). `docker-compose up` starts the API with its own MongoDB.

Tests: `mvn test`. The tax engine tests run without a database.

## Stocks

A stock is addressed by its Yahoo symbol, `RELIANCE.NS` for NSE or `500325.BO` for BSE. A bare ticker such as `RELIANCE` is treated as NSE, and a six-digit code as BSE.

| Method | Path | What it does |
|---|---|---|
| GET | `/api/v1/stocks/search?q=tata` | Search NSE and BSE listings |
| POST | `/api/v1/stocks/track?stockId=INFY` | Add to the watchlist |
| GET | `/api/v1/stocks` | Watchlist with latest quote and signal |
| GET | `/api/v1/stocks/{stockId}` | Quote and signal for any stock |
| DELETE | `/api/v1/stocks/{stockId}` | Remove from the watchlist |
| GET | `/api/v1/stocks/{stockId}/price` | Live price (cached 1 minute) |
| GET | `/api/v1/stocks/{stockId}/signal` | RSI, MACD, moving averages, Bollinger bands, buy/hold/sell |
| GET | `/api/v1/stocks/{stockId}/ohlc?range=6mo` | Candles: 5d, 1mo, 3mo, 6mo, 1y, 2y, 5y |
| GET | `/api/v1/stocks/compare?ids=TCS,INFY` | Side by side, ranked by momentum |
| GET | `/api/v1/market/indices` | NIFTY 50, SENSEX, BANK NIFTY, NIFTY IT |
| GET | `/api/v1/market/movers` | Top 5 NIFTY 50 gainers and losers today |
| GET | `/api/v1/market/rankings?sortBy=changePercent` | Watchlist sorted by change, price, volume |

Watchlist prices refresh every 5 minutes from 9:00 to 15:35 IST on weekdays, and signals hourly. Price alerts are checked after each refresh.

## Portfolios, alerts, trades

These take the user in an `X-User-Id` header.

| Method | Path | |
|---|---|---|
| POST, GET | `/api/v1/portfolios` | Create, list |
| GET, DELETE | `/api/v1/portfolios/{id}` | |
| POST | `/api/v1/portfolios/{id}/holdings` | `{stockId, quantity, buyPrice, buyDate}` |
| DELETE | `/api/v1/portfolios/{id}/holdings/{holdingId}` | |
| GET | `/api/v1/portfolios/{id}/summary` | Value, P&L, today's change, allocation, long-term flag |
| GET | `/api/v1/portfolios/{id}/history?days=30` | Value at each day's close |
| POST, GET | `/api/v1/alerts` | `{stockId, alertType: PRICE_ABOVE or PRICE_BELOW, targetPrice, notifyEmail}` |
| DELETE | `/api/v1/alerts/{id}` | |
| POST, GET | `/api/v1/trades` | `{symbol, type: BUY or SELL, quantity, pricePerUnit, timestamp, broker}`; filter with `?fy=2025-26` |
| DELETE | `/api/v1/trades/{id}` | |

## Capital gains tax

| Method | Path | |
|---|---|---|
| GET | `/api/v1/tax/{userId}/summary?fy=2025-26` | Gains, set-off, exemption, tax and every matched lot |
| GET | `/api/v1/tax/{userId}/report/pdf?fy=2025-26` | The same as a PDF |
| POST | `/api/v1/tax/{userId}/simulate` | `{symbol, quantity, sellPrice}`: tax a sale would add today and if you wait for long-term |

Rules applied, for listed equity shares with STT paid:

- Sells are matched to buys first in, first out, per stock, across all years.
- Held more than 12 months is long-term (Section 112A), otherwise short-term (Section 111A).
- Sales from 23 July 2024: short-term 20%, long-term 12.5%. Before that: 15% and 10%.
- Long-term gains up to ₹1.25 lakh a year are exempt from FY 2024-25 (₹1 lakh before).
- Long-term losses are set off against long-term gains only; short-term losses against short-term gains, then long-term gains. What is left is carried forward.
- 4% health and education cess on the tax.

Not covered: surcharge, the Section 87A rebate, the 31 January 2018 grandfathering of cost, brokerage and other selling costs, and intraday or F&O income (same-day trades are flagged). The figures are a guide, not tax advice.

## Data

MongoDB collections: `tracked_stocks`, `price_snapshots`, `stock_signals`, `portfolios`, `price_alerts`, `stock_trades`.
