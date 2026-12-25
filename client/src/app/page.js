import NavigationAndWalletHero from "../sections/navigation-and-wallet-hero/App.jsx"
import "../sections/navigation-and-wallet-hero/style.css"
import Showcase from "../sections/showcase/App.jsx"
import WalletCapabilities from "../sections/wallet-capabilities/App.jsx"
import "../sections/wallet-capabilities/style.css"
import FrequentlyAskedQuestions from "../sections/frequently-asked-questions/App.jsx"
import "../sections/frequently-asked-questions/style.css"
import ExploreFamilyDownloadCall from "../sections/explore-family-download-call/App.jsx"
import "../sections/explore-family-download-call/style.css"
import Footer from "../sections/footer/App.jsx"
import "../sections/footer/style.css"
import "./wallstreet-overrides.css"

export default function Home() {
  return (
    <>
      <div id="top" className="navigation-and-wallet-hero-root"><NavigationAndWalletHero /></div>
      <div className="showcase-root phone-scroll-root"><Showcase /></div>
      <div className="wallet-capabilities-root"><WalletCapabilities /></div>
      <div className="frequently-asked-questions-root"><FrequentlyAskedQuestions /></div>
      <div className="explore-family-download-call-root"><ExploreFamilyDownloadCall /></div>
      <div className="footer-root"><Footer /></div>
    </>
  )
}
