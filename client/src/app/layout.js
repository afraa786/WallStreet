import { Inter, Manrope, Space_Mono } from "next/font/google";
import "./globals.css";

// Inter for body copy, Manrope for headings, Space Mono for the app UI
// (the Flutter app uses GoogleFonts.spaceMono).
const inter = Inter({ subsets: ["latin"], variable: "--font-inter" });
const manrope = Manrope({ subsets: ["latin"], weight: ["500", "600", "700"], variable: "--font-display" });
const spaceMono = Space_Mono({ subsets: ["latin"], weight: ["400", "700"], variable: "--font-space-mono" });

export const metadata = {
  title: "WallStreet: Indian stock market, signals and capital gains tax",
  description:
    "Track NSE and BSE stocks, read clear buy, sell and hold signals, and see your short and long-term capital gains tax worked out step by step.",
};

export const viewport = {
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={`${inter.variable} ${manrope.variable} ${spaceMono.variable}`}>
      <body>{children}</body>
    </html>
  );
}
