import type { MetadataRoute } from "next";
import { SITE_CONFIG } from "@/lib/site";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: `${SITE_CONFIG.name} — macOS Folder Icon Customizer`,
    short_name: SITE_CONFIG.name,
    description: SITE_CONFIG.description,
    start_url: "/",
    display: "standalone",
    background_color: "#f4faf8",
    theme_color: "#0b7a70",
    icons: [
      {
        src: "/images/foldermint-icon.png",
        sizes: "512x512",
        type: "image/png",
      },
    ],
  };
}
