"use client";

import { useState } from "react";
import { DefaultMacFolder } from "@/components/macos/FolderArtwork";

interface FinderFolderSpec {
  label: string;
  src: string;
}

const FOLDERS: FinderFolderSpec[] = [
  { label: "Projects", src: "/images/icons/dev-cloud.webp" },
  { label: "Design", src: "/images/icons/aesthetic-matcha.webp" },
  { label: "Travel", src: "/images/icons/travel-mountains.webp" },
  { label: "Finance", src: "/images/icons/work-finance.webp" },
  { label: "Music", src: "/images/icons/creator-music.webp" },
  { label: "Flights", src: "/images/icons/travel-flights.webp" },
  { label: "Work", src: "/images/icons/work-briefcase.webp" },
  { label: "Archive", src: "/images/icons/minimal-archive.webp" },
];

/** Interactive Before / After macOS Finder comparison slider. */
export function BeforeAfterFinder() {
  const [split, setSplit] = useState(52);

  return (
    <div className="ba-wrap">
      <div className="ba-window">
        <div className="ba-titlebar">
          <span className="ba-lights" aria-hidden="true">
            <i className="red" />
            <i className="yellow" />
            <i className="green" />
          </span>
          <span className="ba-title">Desktop — Finder</span>
          <span className="ba-pills" aria-hidden="true">
            <span>Default</span>
            <span className="active">FolderMint</span>
          </span>
        </div>

        <div className="ba-stage">
          {/* AFTER layer (FolderMint customized folders) */}
          <div className="ba-layer ba-after" aria-label="After: custom FolderMint folders">
            <div className="ba-grid">
              {FOLDERS.map((f) => (
                <div key={`after-${f.label}`} className="ba-item">
                  <img src={f.src} alt={`${f.label} custom icon`} width={78} height={78} loading="lazy" />
                  <span>{f.label}</span>
                </div>
              ))}
            </div>
            <span className="ba-badge ba-badge-right">After · FolderMint</span>
          </div>

          {/* BEFORE layer (default blue macOS folders, clipped by split %) */}
          <div
            className="ba-layer ba-before"
            style={{ clipPath: `inset(0 ${100 - split}% 0 0)` }}
            aria-label="Before: default macOS folders"
          >
            <div className="ba-grid">
              {FOLDERS.map((f) => (
                <div key={`before-${f.label}`} className="ba-item">
                  <DefaultMacFolder size={74} />
                  <span>{f.label}</span>
                </div>
              ))}
            </div>
            <span className="ba-badge ba-badge-left">Before · Default</span>
          </div>

          {/* Draggable divider line + knob */}
          <div className="ba-divider" style={{ left: `${split}%` }} aria-hidden="true">
            <span className="ba-handle">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round">
                <polyline points="9 18 3 12 9 6" />
                <polyline points="15 6 21 12 15 18" />
              </svg>
            </span>
          </div>

          <input
            type="range"
            min={6}
            max={94}
            value={split}
            onChange={(e) => setSplit(Number(e.target.value))}
            aria-label="Compare default macOS folders with FolderMint folders"
            className="ba-range"
          />
        </div>
      </div>
    </div>
  );
}
