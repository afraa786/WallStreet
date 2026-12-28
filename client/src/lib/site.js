// Site-wide constants for the WallStreet website.
export const SITE_NAME = "WallStreet";

// Base URL of the Spring Boot API (alpharedge-api). Set NEXT_PUBLIC_API_URL when deployed.
export const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://localhost:8080";
export const API_DOCS_URL = `${API_URL}/swagger-ui.html`;

// Android app, attached to the latest GitHub release. This link always serves the newest build.
export const APK_URL = "https://github.com/afraa786/WallStreet/releases/latest/download/WallStreet.apk";

export const NAV_LINKS = [
  ["Markets", "#markets"],
  ["Signals", "#signals"],
  ["Tax", "#tax"],
  ["Portfolio", "#portfolio"],
  ["FAQ", "#faq"],
];
