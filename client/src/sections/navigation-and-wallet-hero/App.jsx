"use client";
// Captured hero design kept as is (layout, illustration, motion); text, logo and links are WallStreet's.
import {useEffect,useRef} from 'react';
import art from './source-art.json';
import { IconArrowRight, IconBrandAndroid } from '@tabler/icons-react';
import { APK_URL } from '@/lib/site';
import './source-colors.css';
import Logo from '@/components/Logo';

// One link per page section; no dropdowns or duplicate redirects.
const links=[['Markets','#markets'],['Signals','#signals'],['Tax','#tax'],['Portfolio','#portfolio'],['FAQ','#faq']];

function Artwork({className="art"}){const ref=useRef();useEffect(()=>{const animations=[...ref.current.querySelectorAll('g[class*=GroupContainer]')].map((g,i)=>{g.style.transformBox='fill-box';g.style.transformOrigin='center';return g.animate([{transform:'translateY(-1.5px) rotate(-.8deg)'},{transform:'translateY(2px) rotate(1deg)'},{transform:'translateY(-1.5px) rotate(-.8deg)'}],{duration:3200+(i%7)*230,delay:-i*137,iterations:Infinity,easing:'ease-in-out'})});return()=>animations.forEach(a=>a.cancel())},[]);return <div className={className} ref={ref} aria-hidden="true" dangerouslySetInnerHTML={{__html:art.svg}}/>}

export default function App(){
  return <div id="section-root">
    <header>
      <a className="logo wallstreet-logo" href="#top" aria-label="WallStreet"><Logo size={34} textSize={24}/></a>
      <nav>
        <div className="navitems">
          {links.map(([label,href])=><a key={href} href={href}>{label}</a>)}
        </div>
        <div className="nav-actions">
          <a className="small dark" href={APK_URL} download>Download</a>
        </div>
      </nav>
    </header>
    <section id="join">
      <Artwork/>
      <div className="hero-copy">
        <h1><span>Invest</span> <span>smarter</span><br/><span>on</span> <span>WallStreet.</span></h1>
        <p>Track NSE and BSE stocks, read clear signals and see your capital gains tax.<br/>The Indian stock market has never been so simple.</p>
        <div className="hero-actions">
          <a className="pill dark" href={APK_URL} download><IconBrandAndroid size={20} stroke={2} aria-hidden="true"/> Download APK</a>
          <a className="pill light" href="#markets">See the app <IconArrowRight size={20} stroke={2} aria-hidden="true"/></a>
        </div>
      </div>
      <Artwork className="art art-bottom"/>
    </section>
  </div>;
}
