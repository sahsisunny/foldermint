"use client";

import { useState } from "react";
import type { WebIcon } from "@/lib/catalog";
import { IconViewerDialog } from "./IconViewerDialog";

interface IconGalleryProps {
  icons: WebIcon[];
  packName: string;
}

export function IconGallery({ icons, packName }: IconGalleryProps) {
  const [selectedIndex, setSelectedIndex] = useState<number | null>(null);

  return (
    <>
      <ul className="icons-grid">
        {icons.map((icon, index) => (
          <li key={icon.id}>
            <button
              type="button"
              className="icon-tile icon-tile-btn"
              onClick={() => setSelectedIndex(index)}
              aria-label={`View ${icon.name} folder icon from ${packName}`}
            >
              <img
                src={icon.src}
                alt={`${icon.name} folder icon from ${packName}`}
                width={96}
                height={96}
                loading="lazy"
              />
              <span>{icon.name}</span>
            </button>
          </li>
        ))}
      </ul>

      <IconViewerDialog
        icons={icons}
        selectedIndex={selectedIndex}
        onChangeIndex={setSelectedIndex}
        onClose={() => setSelectedIndex(null)}
      />
    </>
  );
}
