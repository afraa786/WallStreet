# WallStreet app

Flutter app for the Indian stock market. It runs on its own: prices come straight from Yahoo Finance, and the watchlist, portfolios, trades and alerts are saved on the phone. No server or account is needed. The WallStreet API in `../alpharedge-api` is optional.

- **Markets**: NIFTY 50, SENSEX, BANK NIFTY and NIFTY IT, a candlestick chart, today's NIFTY 50 movers and your watchlist.
- **Stock**: price, day and 52-week range, volume, the technical signal with its reasoning, and buttons to set an alert, add a holding or find videos.
- **Tax**: capital gains for a financial year with set-off and the ₹1.25 lakh exemption, your trade log, a what-if for a sale you are planning, and a PDF report.
- **Portfolio**: value, profit and loss, today's change, a 30-day chart, and which holdings are long-term.
- **Alerts**: a phone notification when a stock crosses your price, even when the app is closed. Android checks about every 15 minutes while the phone is online (WorkManager, so it survives restarts); the app also checks when opened and every 5 minutes while open.
- **Learn**: picked videos on investing and tax from Indian finance channels; add a YouTube Data API key in Settings to search any topic.

## Run

```bash
flutter pub get
flutter run                 # Android or iOS device
flutter build apk --release # installable APK
```

On a phone everything runs on the device (`lib/data/local/`): the Yahoo Finance client, the technical signals, the capital gains tax engine and the PDF report. To use a WallStreet server instead, so data is shared across devices and alerts are emailed, enter its address in Settings or build with `--dart-define=API_URL=https://your-server`. The web build needs a server, because browsers block direct calls to Yahoo Finance.

```bash
flutter analyze
flutter test
```
