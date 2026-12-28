# WallStreet API examples

Base URL `http://localhost:8080/api/v1`. Amounts are in rupees.

## Market

```bash
curl localhost:8080/api/v1/market/indices
```
```json
[{"symbol":"^NSEI","name":"NIFTY 50","value":25296.65,"change":16.25,"changePercent":0.06,"dayHigh":25373.55,"dayLow":25163.55}]
```

```bash
curl localhost:8080/api/v1/market/movers
```
```json
{"gainers":[{"stockId":"DRREDDY.NS","symbol":"DRREDDY","name":"Dr. Reddy's Laboratories Limited","price":1352.4,"change":22.9,"changePercent":1.72}],"losers":[]}
```

## Stocks

```bash
curl "localhost:8080/api/v1/stocks/search?q=infosys"
curl -X POST "localhost:8080/api/v1/stocks/track?stockId=INFY"
curl localhost:8080/api/v1/stocks/INFY/price
```
```json
{"stockId":"INFY.NS","symbol":"INFY","price":1085.7,"previousClose":1083.5,"change":2.2,"changePercent":0.2}
```

```bash
curl localhost:8080/api/v1/stocks/INFY/signal
curl "localhost:8080/api/v1/stocks/INFY/ohlc?range=3mo"
curl "localhost:8080/api/v1/stocks/compare?ids=TCS,INFY,WIPRO"
```

## Portfolio

```bash
curl -X POST localhost:8080/api/v1/portfolios -H "X-User-Id: user-1" -H "Content-Type: application/json" \
  -d '{"name":"Long term"}'

curl -X POST localhost:8080/api/v1/portfolios/{id}/holdings -H "X-User-Id: user-1" -H "Content-Type: application/json" \
  -d '{"stockId":"INFY","quantity":10,"buyPrice":1400,"buyDate":"2025-01-15"}'

curl localhost:8080/api/v1/portfolios/{id}/summary -H "X-User-Id: user-1"
```

## Alerts

```bash
curl -X POST localhost:8080/api/v1/alerts -H "X-User-Id: user-1" -H "Content-Type: application/json" \
  -d '{"stockId":"TCS","alertType":"PRICE_ABOVE","targetPrice":3000,"notifyEmail":"you@example.com"}'
```

## Trades and tax

```bash
curl -X POST localhost:8080/api/v1/trades -H "X-User-Id: user-1" -H "Content-Type: application/json" \
  -d '{"symbol":"TCS","type":"BUY","quantity":10,"pricePerUnit":2600,"timestamp":"2026-06-10T10:00:00","broker":"Groww"}'
curl -X POST localhost:8080/api/v1/trades -H "X-User-Id: user-1" -H "Content-Type: application/json" \
  -d '{"symbol":"TCS","type":"SELL","quantity":4,"pricePerUnit":3000,"timestamp":"2026-09-10T10:00:00","broker":"Groww"}'

curl "localhost:8080/api/v1/tax/user-1/summary?fy=2026-27"
```
```json
{"financialYear":"2026-27","shortTermGain":1600.00,"shortTermTax":320.00,"cess":12.80,"totalTax":332.80,"ltcgExemptionLimit":125000.00}
```

```bash
curl -X POST localhost:8080/api/v1/tax/user-1/simulate -H "Content-Type: application/json" \
  -d '{"symbol":"TCS","quantity":6,"sellPrice":3000}'
curl -o report.pdf "localhost:8080/api/v1/tax/user-1/report/pdf?fy=2026-27"
```

## Errors

Errors come back as RFC 7807 problem details:

```json
{"title":"Not Found","status":404,"detail":"Stock not found: NOTAREAL.NS"}
{"title":"Validation Error","status":400,"errors":{"quantity":"Quantity must be at least 1 share"}}
```

404 unknown stock, portfolio, alert or trade; 400 bad input or financial year; 429 market data rate limit; 502 market data unavailable.
