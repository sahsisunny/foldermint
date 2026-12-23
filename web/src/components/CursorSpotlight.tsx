"use client";

import { useEffect } from "react";

const SPOTLIGHT_SELECTOR = ".bento-card, .pack-card, .stack-card, .step-card, .stat-card, .edition-card, .legal-card, .timeline-card, .pack-pager-link";

/** Single delegated pointer tracker for Liquid Glass radial spotlight sheen across cards. */
export function CursorSpotlight() {
  useEffect(() => {
    if (!window.matchMedia("(prefers-reduced-motion: no-preference)").matches) {
      return;
    }

    let lastCard: HTMLElement | null = null;

    const onMove = (e: PointerEvent) => {
      if (e.pointerType !== "mouse") return;
      const target = (e.target as HTMLElement | null)?.closest<HTMLElement>(SPOTLIGHT_SELECTOR) ?? null;

      if (lastCard && lastCard !== target) {
        lastCard.style.removeProperty("--spot-o");
      }
      lastCard = target;
      if (!target) return;

      const rect = target.getBoundingClientRect();
      target.style.setProperty("--mx", `${(e.clientX - rect.left).toFixed(0)}px`);
      target.style.setProperty("--my", `${(e.clientY - rect.top).toFixed(0)}px`);
      target.style.setProperty("--spot-o", "1");
    };

    const onLeave = () => {
      if (lastCard) {
        lastCard.style.removeProperty("--spot-o");
        lastCard = null;
      }
    };

    document.addEventListener("pointermove", onMove, { passive: true });
    document.addEventListener("pointerleave", onLeave);
    return () => {
      document.removeEventListener("pointermove", onMove);
      document.removeEventListener("pointerleave", onLeave);
    };
  }, []);

  return null;
}
