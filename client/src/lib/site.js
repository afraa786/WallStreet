// Site-wide constants for the WallStreet website.
export const SITE_NAME = "WallStreet";

// Base URL of the Spring Boot API (alpharedge-api). Set NEXT_PUBLIC_API_URL when deployed.
export const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://localhost:8080";
export const API_DOCS_URL = `${API_URL}/swagger-ui.html`;

export const NAV_LINKS = [
  ["Markets", "#markets"],
  ["Signals", "#signals"],
  ["Tax", "#tax"],
  ["Portfolio", "#portfolio"],
  ["FAQ", "#faq"],
];
