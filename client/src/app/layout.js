import { Space_Mono } from "next/font/google";
import "./globals.css";

// Space Mono is the Flutter app's font (GoogleFonts.spaceMono); used inside the phone mockup.
const spaceMono = Space_Mono({
  weight: ["400", "700"],
  subsets: ["latin"],
  variable: "--font-space-mono",
});

export const metadata = {
  title: "PaisaIQ",
  description: "Track crypto markets, log trades and calculate your Indian crypto tax.",
};

export const viewport = {
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={spaceMono.variable}>
      <body>{children}</body>
    </html>
  );
}
