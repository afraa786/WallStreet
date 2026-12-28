"use client";
import {useState} from 'react';
const questions = ['How do I install the Android app?', 'How is tax on my shares calculated?', 'Can my losses reduce my tax?', 'Which brokers can I use with WallStreet?', 'Is WallStreet investment or tax advice?'];
const answers = [
<>Tap Download APK on this page from your Android phone and open the file once it has downloaded. If Android asks, allow installs from your browser for this one app. The app is not on the Play Store yet, so it updates when you download a newer version from here. There is no account to make: prices come live from NSE and BSE, and your trades and portfolio stay on your phone.</>,
<>Each sell is matched against your earliest buys first. If you held the shares for 12 months or less, the gain is short-term and taxed at 20% under Section 111A. If you held them longer, it is long-term and taxed at 12.5% under Section 112A, after the first ₹1.25 lakh of long-term gains in the year, which is tax-free. WallStreet shows every step so you can check it.</>,
<>Yes. Short-term capital losses can be set off against both short-term and long-term gains, and long-term losses only against long-term gains. Losses you cannot use this year can be carried forward for up to 8 years if you file your return on time.</>,
<>You can log trades from Zerodha, Groww, Upstox, Angel One and ICICI Direct, or add any trade manually with its date, quantity and price.</>,
<>No. WallStreet helps you track your investments and understand your tax. Signals are not recommendations to buy or sell, and you should confirm your tax with a chartered accountant before you file.</>
];
export default function App(){
 const [open,setOpen]=useState(null);
 const toggle=i=>setOpen(v=>v===i?null:i);
 return <main className="demo-root"><div className="inner"><section className="faq" id="faq" aria-labelledby="faq-title"><h1 id="faq-title">Frequently Asked Questions</h1><div className="right"><div className="accordion">{questions.map((q,i)=><div className={`item ${open===i?'open':''}`} key={q}><button className="toggle" aria-label={q} aria-expanded={open===i} aria-controls={`answer-${i}`} onClick={()=>toggle(i)}><span className="horizontal"/><span className="vertical"/></button><div className="content"><h4 onClick={()=>toggle(i)}>{q}</h4><div id={`answer-${i}`} className="answer-collapse" inert={open!==i?true:undefined}><div className="answer"><p>{answers[i]}</p></div></div></div></div>)}</div><a className="more" href="#get-started"><span>Download the app <svg width="18" height="15" viewBox="0 0 18 15" fill="none"><path fillRule="evenodd" clipRule="evenodd" d="M9.94417 0.373474L17.2534 7.49997L9.94417 14.6265L8.7225 13.3735L13.8492 8.37497H0L0 6.62497L13.8492 6.62497L8.7225 1.62647L9.94417 0.373474Z" fill="currentColor"/></svg></span></a></div></section></div></main>
}
