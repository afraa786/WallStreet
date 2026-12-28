// Videos the Learn tab shows without a YouTube API key, grouped by topic.
// Chosen from popular Indian finance channels and checked to be live on YouTube (Dec 2026).

class LearnVideo {
  const LearnVideo(this.id, this.title, this.channel, this.length);
  final String id;
  final String title;
  final String channel;
  final String length;
}

const Map<String, List<LearnVideo>> learnLibrary = {
  'Beginner': [
    LearnVideo('Xn7KWR9EOGQ', 'Basics of Stock Market For Beginners Lecture 1 By CA Rachana Phadke Ranade', 'CA Rachana Phadke Ranade', '1:35:08'),
    LearnVideo('3UF0ymVdYLA', 'Stock Market For Beginners | How can Beginners Start Investing in Share Market | Hindi', 'Pranjal Kamra', '23:06'),
    LearnVideo('BeVw7UH_i9U', 'How to Start Investing in Share Market? How to Make Money from Stock Market Trading?', 'Pushkar Raj Thakur: Stock Market Educator 📈', '19:14'),
    LearnVideo('Mw7zI-jy0Do', 'Stock Market for Beginners | How it Works - Trade with Purab', 'Trade with Purab', '18:46'),
    LearnVideo('gv20filGA7o', 'Share Market Basics For Beginners CRASH COURSE Part 1 | How to Start Investing in Stock Market', 'Neeraj joshi', '26:29'),
    LearnVideo('HNPbY6fSeo8', 'STOCK MARKET INVESTING for BEGINNERS! | Investment Tips 2023 | Warikoo Hindi', 'warikoo', '20:01'),
  ],
  'Tax': [
    LearnVideo('nfX-esge_3o', 'TAX on stock market & mutual funds | STCG, LTCG, and DIVIDENDS @CARachanaRanade​', 'Labour Law Advisor', '24:26'),
    LearnVideo('5kejxUAl3LU', 'What is Capital Gain Tax? | STCG & LTCG Tax | Explained | Union Budget', 'Kotak Neo', '3:27'),
    LearnVideo('SjJ8xYRcRaw', 'What Is Grandfathering Concept In Long Term Capital Gains Tax Explained By CA Rachana', 'CA Rachana Phadke Ranade', '11:34'),
    LearnVideo('zOYC9JIGx_A', 'Budget 2025: Income above ₹12 Lakhs? | Capital Gains | Taxation on Cryptos | CA Rachana Ranade', 'CA Rachana Phadke Ranade', '14:40'),
    LearnVideo('2kLJFvYxork', 'Stop Paying 12.5% Tax on Mutual Funds (4 Ways to Save Lakhs)', 'Amit Upadhyaya', '16:22'),
    LearnVideo('8oSZjNnfqS4', 'Share Market की कमाई पर कितना Tax? 2025 का नया नियम | STCG LTCG Tax Explained', 'Zee Business', '3:25'),
  ],
  'Technical': [
    LearnVideo('EVlQgmirnCg', 'Free Complete Candlestick Patterns Course | Episode 1 | All Single Candlesticks | Technical Analysis', 'Pushkar Raj Thakur: Stock Market Educator 📈', '43:04'),
    LearnVideo('V47CdOCDo4s', 'What Is Candlestick Chart? Basics Of Technical Analysis Candlestick Explained By CA Rachana Ranade', 'CA Rachana Phadke Ranade', '17:13'),
    LearnVideo('WZkXcfr4r3c', 'RSI Indicator in Live #StockMarket | Technical Analysis for Beginners', 'Pushkar Raj Thakur: Stock Market Educator 📈', '16:51'),
    LearnVideo('1wDAhDZUP3k', 'Top 5 Strategies on When to Buy Sell Stocks | CA Rachana Ranade', 'CA Rachana Phadke Ranade', '22:29'),
    LearnVideo('j1wuR87r0yU', 'Ultimate Guide to TradingView | Technical Analysis Masterclass', 'CA Rachana Phadke Ranade', '51:43'),
    LearnVideo('uoNf20TlcWs', 'RSI Technical Indicator Analysis in Hindi. Technical Analysis in Hindi', 'Technical Analysis in Hindi', '28:34'),
  ],
  'Fundamental': [
    LearnVideo('sx8sBN2prAE', 'Fundamental Analysis Complete Course | How to Select Best Stocks for Investment in Share Market', 'Pushkar Raj Thakur: Stock Market Educator 📈', '46:24'),
    LearnVideo('Lg5rUbqfRVA', 'How to Choose the Right Stocks for Investment? | Fundamental Analysis | #ShareMarket Tips & Tricks🔥', 'Pushkar Raj Thakur: Stock Market Educator 📈', '20:27'),
    LearnVideo('0kMn-PYCn-w', 'Free Course of Fundamental Analysis of Stocks | LIVE Example के साथ शेयर्स चुनना सीखे |', 'Simple Invest', '30:11'),
    LearnVideo('PQqfeyUQbyE', 'Fundamental Analysis Lecture 1 P1 by CA Rachana Phadke Ranade', 'CA Rachana Phadke Ranade', '17:33'),
    LearnVideo('o1kv2MV7gKI', 'Stock Market Course 2.0 | 2026 Multibaggers | Entry/Exit Strategies | Fundamental & Technicals', 'CIVIL BEINGS', '16:39:38'),
    LearnVideo('POfmy7ZQAb4', 'How do I Analyse Stocks? | Investment Masterclass', 'CA Rachana Phadke Ranade', '30:52'),
  ],
  'Mutual Funds': [
    LearnVideo('8A3s9WP_7l4', 'Mutual Funds Explained by Dhruv Rathee (Hindi) | Learn everything on Investments in 2020!', 'Dhruv Rathee', '13:37'),
    LearnVideo('1DRq8N7SpYc', 'SIP KYA HAI? SIP vs LUMPSUM EXPLAINED! | Ankur Warikoo Hindi', 'warikoo', '18:37'),
    LearnVideo('PbldLCsspgE', 'What is a Mutual Fund and How Does It Work? How to find Best Mutual Funds to Invest in 2019', 'CA Rachana Phadke Ranade', '19:31'),
    LearnVideo('NOZawlOMWAE', 'Mutual Fund Vs Index Fund Vs ETF Which one is best | SIP Course | Chapter 4 | SAGAR SINHA', 'Sagar Sinha', '34:11'),
    LearnVideo('jHj_fP5CLp0', 'Index Funds for Beginners – Index Funds क्या हैं, कैसे Invest करें?', 'Asset Yogi', '12:45'),
    LearnVideo('-yUGIRbaAlw', 'NIFTY 50 CAN MULTIPLY YOUR MONEY! | Growth Investing with Mutual Funds | Warikoo Hindi', 'warikoo', '18:29'),
  ],
  'IPO': [
    LearnVideo('gWrR5qPEmWE', 'What is IPO? | How to Invest in IPO & Earn Money? | #IPO Investment Explained for Beginners', 'Pushkar Raj Thakur: Stock Market Educator 📈', '14:30'),
    LearnVideo('VwUxrCQXy4M', 'IPO क्या होता है? | IPO में Invest करें या नहीं | How To Invest In IPO | SAGAR SINHA', 'Sagar Sinha', '27:20'),
    LearnVideo('CP4aHOcuJbs', 'What is Initial Public Offering (IPO)?', 'Zerodha', '8:28'),
    LearnVideo('lAQtB6gaNdc', 'Groww Me IPO Kaise Kharide? How To Invest In IPO In Groww App - IPO In Groww App', 'Trading Aur Nivesh', '13:00'),
    LearnVideo('vBDh47tXxmE', 'Pre Apply In IPO | Pre Apply Kya hota hai IPO me | IPO Main Pre Apply Karna Chahiye Ya Nahin?', 'Demat Manish', '4:04'),
    LearnVideo('JFUaDgfvy_g', 'Jio IPO Apply Kaise Kare? 🔥 Groww App से Step-by-Step पूरी Process!', 'Raj invest', '3:10'),
  ],
  'F&O': [
    LearnVideo('M86YwBWxygI', 'Option Trading For Beginners | CA Rachana Ranade', 'CA Rachana Phadke Ranade', '13:17'),
    LearnVideo('Wcno3YF18Ow', 'Future & Options Trading Basics Explained | Share Market F&O for Beginners | Stock Market', 'Pushkar Raj Thakur: Stock Market Educator 📈', '18:58'),
    LearnVideo('5hnyb78_sMc', 'What Is Futures And Options Trading? F&O Explained By CA Rachana Ranade', 'CA Rachana Phadke Ranade', '11:50'),
    LearnVideo('yjyPdd7TQu0', 'Options Trading Basics Explained | Share Market for Beginners', 'Pushkar Raj Thakur: Stock Market Educator 📈', '23:16'),
    LearnVideo('IXjs6cr5Tec', 'What are Futures and Options ? F&O Trading and Derivatives in Stock Market Explained in Hindi', 'Pranjal Kamra', '18:58'),
    LearnVideo('iIoZPfYKwpM', 'OPTIONS TRADING For Beginners FULL COURSE in Hindi | Option Trading kaise karte hain | Live Trading', 'Neeraj joshi', '1:22:01'),
  ],
};
