"use client";
// Captured footer design kept as is; links, logo and text are WallStreet's.
import Logo from '@/components/Logo';

const groups = [
  ['Product', [['Markets', '#markets'], ['Signals', '#signals'], ['Capital Gains Tax', '#tax'], ['Portfolio', '#portfolio']]],
  ['Resources', [['Features', '#features'], ['FAQs', '#faq']]],
];

export default function App(){return <main className="demo-root"><div className="section-container"><footer>
  <div className="footer-inner">
    <a className="wallstreet-brand" href="#top" aria-label="WallStreet"><Logo size={28} textSize={19}/></a>
    <nav aria-label="Footer"><ul>{groups.map(([title,links])=><li key={title}><h5>{title}</h5><ul>{links.map(([label,href])=><li key={label}><a href={href}><span>{label}</span></a></li>)}</ul></li>)}</ul></nav>
  </div>
  <div className="footer-info">
    <p>© 2026 WallStreet</p>
    <p className="legal">Not investment or tax advice. Confirm your tax with a chartered accountant.</p>
  </div>
</footer></div></main>}
