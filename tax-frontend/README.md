# WallStreet app

Flutter app for the Indian stock market, built on the WallStreet API in `../alpharedge-api`.

- **Markets**: NIFTY 50, SENSEX, BANK NIFTY and NIFTY IT, a candlestick chart, today's NIFTY 50 movers and your watchlist.
- **Stock**: price, day and 52-week range, volume, the technical signal with its reasoning, and buttons to set an alert, add a holding or find videos.
- **Tax**: capital gains for a financial year with set-off and the ₹1.25 lakh exemption, your trade log, a what-if for a sale you are planning, and a PDF report.
- **Portfolio**: value, profit and loss, today's change, a 30-day chart, and which holdings are long-term.
- **Learn**: YouTube videos on investing and tax (needs a YouTube Data API key in Settings).

## Run

```bash
flutter pub get
flutter run -d chrome
```

The app talks to `http://localhost:8080` by default. Change it in Settings, along with the email that price alerts go to.

```bash
flutter analyze
flutter test
```
