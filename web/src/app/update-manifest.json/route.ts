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
    },
    {
      headers: {
        "Cache-Control": "public, max-age=300",
      },
    }
  );
}
