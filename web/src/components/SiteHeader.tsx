"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";

interface SiteHeaderProps {
  siteName: string;
}

const NAV_LINKS = [
  { href: "/#compare", label: "Preview", match: null },
  { href: "/packs", label: "Icon Packs", match: "/packs" },
  { href: "/support", label: "Support", match: "/support" },
  { href: "/changelog", label: "Changelog", match: "/changelog" },
] as const;

export function SiteHeader({ siteName }: SiteHeaderProps) {
  const pathname = usePathname();
  const [scrolled, setScrolled] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 20);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    setMenuOpen(false);
  }, [pathname]);

  useEffect(() => {
    if (!menuOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setMenuOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [menuOpen]);

  return (
    <>
      <div className="scroll-progress-bar" aria-hidden="true" />
      <header className={`site-header ${scrolled ? "is-scrolled" : ""}`}>
        <div className="header-pill">
          <Link href="/" className="brand">
            <img
              src="/images/foldermint-icon.webp"
              alt=""
              width={28}
              height={28}
            />
            <span>{siteName}</span>
          </Link>

          <nav className="site-nav" aria-label="Primary navigation">
            <ul>
              {NAV_LINKS.map((item) => {
                const active =
                  item.match !== null &&
                  (pathname === item.match || pathname.startsWith(`${item.match}/`));
                return (
                  <li key={item.href}>
                    <Link
                      href={item.href}
                      className={active ? "active" : undefined}
                      aria-current={active ? "page" : undefined}
                    >
                      {item.label}
                    </Link>
                  </li>
                );
              })}
            </ul>
          </nav>

          <div className="header-actions">
            <Link href="/download" className="btn btn-primary btn-sm header-cta">
              Download Free
            </Link>
            <button
              type="button"
              className="mobile-menu-btn"
              aria-expanded={menuOpen}
              aria-controls="mobile-nav"
              aria-label={menuOpen ? "Close menu" : "Open menu"}
              onClick={() => setMenuOpen((o) => !o)}
            >
              {menuOpen ? (
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" aria-hidden="true">
                  <path d="M18 6 6 18M6 6l12 12" />
                </svg>
              ) : (
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" aria-hidden="true">
                  <path d="M4 8h16M4 16h16" />
                </svg>
              )}
            </button>
          </div>
        </div>

        {menuOpen && (
          <nav id="mobile-nav" className="mobile-nav" aria-label="Mobile navigation">
            <ul>
              {NAV_LINKS.map((item) => {
                const active =
                  item.match !== null &&
                  (pathname === item.match || pathname.startsWith(`${item.match}/`));
                return (
                  <li key={item.href}>
                    <Link
                      href={item.href}
                      className={active ? "active" : undefined}
                      onClick={() => setMenuOpen(false)}
                    >
                      {item.label}
                    </Link>
                  </li>
                );
              })}
              <li>
                <Link
                  href="/download"
                  className="btn btn-primary"
                  onClick={() => setMenuOpen(false)}
                >
                  Download Free
                </Link>
              </li>
            </ul>
          </nav>
        )}
      </header>
    </>
  );
}
