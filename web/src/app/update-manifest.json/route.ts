import { NextResponse } from "next/server";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export function GET() {
  return NextResponse.json(
    {
      version: SITE_CONFIG.version,
      notes: `FolderMint v${SITE_CONFIG.version} — visit ${SITE_CONFIG.siteUrl}/changelog for release notes.`,
      downloadURL: SITE_CONFIG.downloadUrl,
      sha256: SITE_CONFIG.sha256,
      editions: {
        slim: {
          fileName: SITE_CONFIG.editions.slim.fileName,
          downloadURL: SITE_CONFIG.editions.slim.downloadUrl,
          sha256: SITE_CONFIG.editions.slim.sha256,
          size: SITE_CONFIG.editions.slim.dmgSize,
        },
        full: {
          fileName: SITE_CONFIG.editions.full.fileName,
          downloadURL: SITE_CONFIG.editions.full.downloadUrl,
          sha256: SITE_CONFIG.editions.full.sha256,
          size: SITE_CONFIG.editions.full.dmgSize,
        },
      },
    },
    {
      headers: {
        "Cache-Control": "public, max-age=300",
      },
    }
  );
}
