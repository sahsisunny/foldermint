"use client";

import { useState } from "react";
import type { WebIcon } from "@/lib/catalog";
import { IconViewerDialog } from "./IconViewerDialog";

interface HeroIconFanProps {
  icons: WebIcon[];
}

export function HeroIconFan({ icons }: HeroIconFanProps) {
  const [selectedIndex, setSelectedIndex] = useState<number | null>(null);
  const leftIcons = icons.slice(0, 4);
  const rightIcons = icons.slice(4, 8);

  return (
    <>
      <div className="showcase-fan">
        <div className="showcase-orbit">
          {leftIcons.map((icon, idx) => (
            <button
              key={icon.id}
              type="button"
              className="showcase-mini-btn"
              onClick={() => setSelectedIndex(idx)}
              aria-label={`View ${icon.name} folder icon`}
            >
              <img
                src={icon.src}
                alt={`${icon.name} folder icon`}
                width={108}
                height={108}
                className="showcase-mini"
              />
            </button>
          ))}
        </div>

        <img
          src="/images/foldermint-icon.webp"
          alt="FolderMint macOS app icon — translucent emerald glass folder with sparkle emblem"
          width={200}
          height={200}
          fetchPriority="high"
          className="showcase-center"
        />

        <div className="showcase-orbit">
          {rightIcons.map((icon, idx) => (
            <button
              key={icon.id}
              type="button"
              className="showcase-mini-btn"
              onClick={() => setSelectedIndex(idx + 4)}
              aria-label={`View ${icon.name} folder icon`}
            >
              <img
                src={icon.src}
                alt={`${icon.name} folder icon`}
                width={108}
                height={108}
                className="showcase-mini"
              />
            </button>
          ))}
        </div>
      </div>

      <IconViewerDialog
        icons={icons}
        selectedIndex={selectedIndex}
        onChangeIndex={setSelectedIndex}
        onClose={() => setSelectedIndex(null)}
      />
    </>
  );
}
