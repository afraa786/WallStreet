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
}) {
  const rootRef = useRef(null);
  const viewportRef = useRef(null);
  const contentRef = useRef(null);
  const [inView, setInView] = useState(false);
  const [distance, setDistance] = useState(0);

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

  return (
    <section
      ref={rootRef}
      id={id}
      className={`ps-section${tone ? ` ps-tone-${tone}` : ""}${inView ? " ps-in" : ""}${reverse ? " ps-reverse" : ""}`}
      style={{ "--ps-distance": `${distance}px`, "--ps-duration": `${scrollSeconds}s` }}
    >
      <div className="ps-inner">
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
