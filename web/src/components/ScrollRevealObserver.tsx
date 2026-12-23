"use client";

import { useEffect } from "react";

const REVEAL_SELECTOR = [
  ".section-head",
  ".hero-macos-wrap",
  ".ba-wrap",
  ".stack-card",
  ".bento-card",
  ".download-card",
  ".closing-cta",
  ".timeline-item",
  ".legal-card",
  ".support-callout",
  "#faq .accordion details",
].join(",");

/** Fallback scroll reveal strictly for browsers without CSS view() scroll-driven animations. */
export function ScrollRevealObserver() {
  useEffect(() => {
    if (
      CSS.supports("(animation-timeline: view()) and (animation-range: entry)") ||
      !window.matchMedia("(prefers-reduced-motion: no-preference)").matches
    ) {
      return;
    }

    const targets = Array.from(document.querySelectorAll<HTMLElement>(REVEAL_SELECTOR));
    if (targets.length === 0) return;

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            entry.target.classList.add("fm-in-view");
            observer.unobserve(entry.target);
          }
        }
      },
      { threshold: 0.12 },
    );

    for (const el of targets) {
      const rect = el.getBoundingClientRect();
      if (rect.top < window.innerHeight * 0.95) {
        el.classList.add("fm-in-view");
      } else {
        el.classList.add("fm-reveal-ready");
        observer.observe(el);
      }
    }

    return () => observer.disconnect();
  }, []);

  return null;
}
