"use client";

import { useState } from "react";

interface CopyButtonProps {
  text: string;
  label?: string;
}

export function CopyButton({ text, label = "Copy" }: CopyButtonProps) {
  const [copied, setCopied] = useState(false);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(text);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      // Clipboard unavailable (insecure context or denied) — ignore silently.
    }
  };

  return (
    <button type="button" className="copy-btn" onClick={handleCopy} aria-live="polite">
      {copied ? "Copied ✓" : label}
    </button>
  );
}
