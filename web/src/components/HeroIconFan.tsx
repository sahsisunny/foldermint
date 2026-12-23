import type { WebIcon } from "@/lib/catalog";

interface HeroIconFanProps {
  icons: WebIcon[];
}

export function HeroIconFan({ icons }: HeroIconFanProps) {
  const leftIcons = icons.slice(0, 4);
  const rightIcons = icons.slice(4, 8);

  return (
    <div className="showcase-fan">
      <div className="showcase-orbit">
        {leftIcons.map((icon) => (
          <img
            key={icon.id}
            src={icon.src}
            alt={`${icon.name} folder icon`}
            width={96}
            height={96}
            className="showcase-mini"
          />
        ))}
      </div>

      <img
        src="/images/foldermint-icon.webp"
        alt="FolderMint macOS app icon — translucent emerald glass folder with sparkle emblem"
        width={180}
        height={180}
        fetchPriority="high"
        className="showcase-center"
      />

      <div className="showcase-orbit">
        {rightIcons.map((icon) => (
          <img
            key={icon.id}
            src={icon.src}
            alt={`${icon.name} folder icon`}
            width={96}
            height={96}
            className="showcase-mini"
          />
        ))}
      </div>
    </div>
  );
}
