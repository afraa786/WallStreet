// WallStreet mark: three candlesticks in a rounded square, plus the wordmark.
// The same drawing is used for the favicon (src/app/icon.svg).
export function LogoMark({ size = 22 }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <rect width="24" height="24" rx="7" fill="#171717" />
      <path d="M7 6v12M12 4.5v15M17 7v10" stroke="#fff" strokeWidth="1.2" strokeLinecap="round" opacity=".55" />
      <rect x="5.5" y="9" width="3" height="6" rx="1" fill="#EF5350" />
      <rect x="10.5" y="7" width="3" height="8.5" rx="1" fill="#26A69A" />
      <rect x="15.5" y="8.5" width="3" height="5" rx="1" fill="#26A69A" />
    </svg>
  );
}

export default function Logo({ size = 22, textSize = 17, color = "#171717" }) {
  return (
    <span style={{ display: "inline-flex", alignItems: "center", gap: Math.round(size * 0.36) }}>
      <LogoMark size={size} />
      <span style={{ fontFamily: "Family, var(--font-display), sans-serif", fontWeight: 600, fontSize: textSize, letterSpacing: "-0.5px", color, whiteSpace: "nowrap" }}>
        WallStreet
      </span>
    </span>
  );
}
