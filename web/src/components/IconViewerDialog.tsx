"use client";

import { useEffect, useId, useRef, useState } from "react";
import Link from "next/link";
import type { WebIcon } from "@/lib/catalog";

type BackdropMode = "light" | "dark" | "checker";

interface IconViewerDialogProps {
  icons: WebIcon[];
  selectedIndex: number | null;
  onChangeIndex: (nextIndex: number) => void;
  onClose: () => void;
}

export function IconViewerDialog({
  icons,
  selectedIndex,
  onChangeIndex,
  onClose,
}: IconViewerDialogProps) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  const [backdrop, setBackdrop] = useState<BackdropMode>("dark");
  const [zoom, setZoom] = useState<number>(100);

  const activeIcon = selectedIndex !== null ? icons[selectedIndex] : null;
  const hasMultiple = icons.length > 1;

  // Open / close native modal dialog cleanly when selectedIndex changes.
  useEffect(() => {
    const dialog = dialogRef.current;
    if (!dialog) return;

    if (selectedIndex !== null) {
      if (!dialog.open) {
        dialog.showModal();
      }
      setZoom(100);
    } else if (dialog.open) {
      dialog.close();
    }
  }, [selectedIndex]);

  // Fallback light-dismiss for browsers without <dialog closedby="any"> (e.g. Safari).
  useEffect(() => {
    const dialog = dialogRef.current;
    if (!dialog || "closedBy" in HTMLDialogElement.prototype) return;

    const isOutside = (event: PointerEvent) => {
      const r = dialog.getBoundingClientRect();
      return (
        event.clientX < r.left ||
        event.clientX > r.right ||
        event.clientY < r.top ||
        event.clientY > r.bottom
      );
    };

    let pressedOutside = false;
    const handlePointerDown = (event: PointerEvent) => {
      pressedOutside = isOutside(event);
    };
    const handlePointerUp = (event: PointerEvent) => {
      if (pressedOutside && isOutside(event)) {
        dialog.close();
      }
      pressedOutside = false;
    };

    dialog.addEventListener("pointerdown", handlePointerDown);
    dialog.addEventListener("pointerup", handlePointerUp);
    return () => {
      dialog.removeEventListener("pointerdown", handlePointerDown);
      dialog.removeEventListener("pointerup", handlePointerUp);
    };
  }, []);

  // Arrow-key prev/next navigation inside View Mode.
  useEffect(() => {
    if (selectedIndex === null || !hasMultiple) return;

    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === "ArrowLeft") {
        event.preventDefault();
        onChangeIndex((selectedIndex - 1 + icons.length) % icons.length);
      } else if (event.key === "ArrowRight") {
        event.preventDefault();
        onChangeIndex((selectedIndex + 1) % icons.length);
      }
    };

    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [selectedIndex, hasMultiple, icons.length, onChangeIndex]);

  const handleClose = () => {
    const dialog = dialogRef.current;
    if (dialog) {
      dialog.returnValue = "";
    }
    onClose();
  };

  const stepIcon = (delta: number) => {
    if (selectedIndex === null) return;
    onChangeIndex((selectedIndex + delta + icons.length) % icons.length);
  };

  return (
    <dialog
      ref={dialogRef}
      className="viewer-dialog"
      aria-labelledby={titleId}
      onClose={handleClose}
      {...({ closedby: "any" } as Record<string, string>)}
    >
      {activeIcon && selectedIndex !== null && (
        <div className="viewer-shell">
          <div className="viewer-header">
            <div className="viewer-title-group">
              <h1 id={titleId}>{activeIcon.name}</h1>
              <div className="viewer-meta">
                <span className="pill">{activeIcon.category}</span>
                {hasMultiple && (
                  <span className="viewer-counter">
                    {selectedIndex + 1} of {icons.length}
                  </span>
                )}
              </div>
            </div>

            <form method="dialog">
              <button
                type="submit"
                className="viewer-close"
                aria-label="Close icon preview"
                autoFocus
              >
                <svg
                  width={18}
                  height={18}
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth={2.2}
                  strokeLinecap="round"
                  aria-hidden="true"
                >
                  <path d="M18 6 6 18M6 6l12 12" />
                </svg>
              </button>
            </form>
          </div>

          <div className={`viewer-stage viewer-stage-${backdrop}`}>
            <div className="viewer-backdrop-switch" role="group" aria-label="Preview background">
              {(["light", "dark", "checker"] as const).map((mode) => (
                <button
                  key={mode}
                  type="button"
                  className={backdrop === mode ? "active" : undefined}
                  aria-pressed={backdrop === mode}
                  onClick={() => setBackdrop(mode)}
                >
                  {mode === "light" ? "Light" : mode === "dark" ? "Dark" : "Grid"}
                </button>
              ))}
            </div>

            {hasMultiple && (
              <button
                type="button"
                className="viewer-nav viewer-nav-prev"
                aria-label="Previous icon"
                onClick={() => stepIcon(-1)}
              >
                <svg
                  width={18}
                  height={18}
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth={2.2}
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  aria-hidden="true"
                >
                  <polyline points="15 18 9 12 15 6" />
                </svg>
              </button>
            )}

            <div className="viewer-image-frame">
              <img
                src={activeIcon.src}
                alt={`${activeIcon.name} folder icon from ${activeIcon.category}`}
                width={320}
                height={320}
                style={{ transform: `scale(${zoom / 100})` }}
              />
            </div>

            {hasMultiple && (
              <button
                type="button"
                className="viewer-nav viewer-nav-next"
                aria-label="Next icon"
                onClick={() => stepIcon(1)}
              >
                <svg
                  width={18}
                  height={18}
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth={2.2}
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  aria-hidden="true"
                >
                  <polyline points="9 18 15 12 9 6" />
                </svg>
              </button>
            )}

            <div className="viewer-zoom" role="group" aria-label="Zoom preview">
              <button
                type="button"
                aria-label="Zoom out"
                disabled={zoom <= 60}
                onClick={() => setZoom((z) => Math.max(60, z - 20))}
              >
                −
              </button>
              <button
                type="button"
                className="viewer-zoom-readout"
                aria-label="Reset zoom to 100%"
                onClick={() => setZoom(100)}
              >
                {zoom}%
              </button>
              <button
                type="button"
                aria-label="Zoom in"
                disabled={zoom >= 140}
                onClick={() => setZoom((z) => Math.min(140, z + 20))}
              >
                +
              </button>
            </div>
          </div>

          <div className="viewer-footer">
            <div className="viewer-sizes" aria-label="Finder size preview">
              <div className="viewer-size-sample">
                <img src={activeIcon.src} alt="" width={48} height={48} />
                <span>48px</span>
              </div>
              <div className="viewer-size-sample">
                <img src={activeIcon.src} alt="" width={32} height={32} />
                <span>32px</span>
              </div>
              <div className="viewer-size-sample">
                <img src={activeIcon.src} alt="" width={16} height={16} />
                <span>16px</span>
              </div>
            </div>

            <Link
              href="/download"
              className="btn btn-primary btn-sm"
              onClick={handleClose}
            >
              Get in FolderMint Free
            </Link>
          </div>
        </div>
      )}
    </dialog>
  );
}
