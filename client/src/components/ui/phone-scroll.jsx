"use client";

// Phone mockup section: the phone and headline spring up from below when the
// section scrolls into view, then the screen content scrolls on its own
// (down, hold, back up, repeat). Hovering or focusing the screen pauses it.
// Motion follows the 21st.dev "phone-scroll" spec (phone/headline spring in by
// ~36 frames at 30fps, then an eased screen scroll), done with CSS instead of Remotion.

import { useEffect, useRef, useState } from "react";
import "./phone-scroll.css";
import "../app-ui/app-ui.css";

export default function PhoneScroll({
  id,
  tone,
  eyebrow,
  headline,
  subline,
  children,
  aside,
  screen,
  scrollSeconds = 16,
  reverse = false,
  spine,
  spineSide = "left",
}) {
  const rootRef = useRef(null);
  const viewportRef = useRef(null);
  const contentRef = useRef(null);
  const [inView, setInView] = useState(false);
  const [distance, setDistance] = useState(0);
  const spineRef = useRef(null);
  const innerRef = useRef(null);

  useEffect(() => {
    const el = rootRef.current;
    if (!el) return;
    const io = new IntersectionObserver(
      ([entry]) => entry.isIntersecting && setInView(true),
      { threshold: 0.25 }
    );
    io.observe(el);
    return () => io.disconnect();
  }, []);

  useEffect(() => {
    const measure = () => {
      const v = viewportRef.current, c = contentRef.current;
      if (v && c) setDistance(Math.max(0, c.scrollHeight - v.clientHeight));
    };
    measure();
    const ro = new ResizeObserver(measure);
    if (viewportRef.current) ro.observe(viewportRef.current);
    if (contentRef.current) ro.observe(contentRef.current);
    return () => ro.disconnect();
  }, []);

  // Size the vertical background word: about 80% of the section's height,
  // never thicker than the empty side margin. Hidden if it can't fit.
  useEffect(() => {
    const sec = rootRef.current, word = spineRef.current, inner = innerRef.current;
    if (!sec || !word || !inner) return;
    const EDGE = 24, GAP = 24;
    const fit = () => {
      word.style.fontSize = "100px";
      const len100 = word.offsetHeight;      // vertical text: height = word length
      const thick100 = word.offsetWidth;     // width = line box thickness
      const margin = (sec.clientWidth - inner.offsetWidth) / 2 - EDGE - GAP;
      let size = (sec.clientHeight * 0.8) / len100 * 100;
      size = Math.min(size, (margin / thick100) * 100);
      const ok = len100 > 0 && size >= 56;
      word.style.fontSize = `${size}px`;
      word.dataset.fit = ok ? "1" : "0";
    };
    fit();
    const ro = new ResizeObserver(fit);
    ro.observe(sec);
    document.fonts?.ready.then(fit);
    return () => ro.disconnect();
  }, [spine]);

  return (
    <section
      ref={rootRef}
      id={id}
      className={`ps-section${tone ? ` ps-tone-${tone}` : ""}${inView ? " ps-in" : ""}${reverse ? " ps-reverse" : ""}`}
      style={{ "--ps-distance": `${distance}px`, "--ps-duration": `${scrollSeconds}s` }}
    >
      {spine && (
        <span ref={spineRef} className={`ps-spine ps-spine-${spineSide}`} aria-hidden="true">
          {spine}
        </span>
      )}
      <div className="ps-inner" ref={innerRef}>
        <div className="ps-copy ps-head">
          {eyebrow && <p className="ps-eyebrow">{eyebrow}</p>}
          <h2 className="ps-headline">{headline}</h2>
          {subline && <p className="ps-subline">{subline}</p>}
        </div>
        {children && <div className="ps-copy ps-body">{children}</div>}

        <div className="ps-stage">
          <div className="ps-phone" aria-label="App preview">
            <div className="ps-buttons" aria-hidden="true" />
            <div className="ps-screen app-ui">
              <div className="ps-island" aria-hidden="true" />
              <div className="ps-statusbar" aria-hidden="true">
                <span>9:41</span>
                <span className="ps-status-icons">
                  <i /><i /><i /><b />
                </span>
              </div>
              {screen?.header}
              <div className="ps-viewport" ref={viewportRef} tabIndex={0}>
                <div className="ps-content" ref={contentRef}>
                  {screen?.body}
                </div>
              </div>
              {screen?.footer}
              <div className="ps-home" aria-hidden="true" />
            </div>
          </div>
          {aside}
        </div>
      </div>
    </section>
  );
}
