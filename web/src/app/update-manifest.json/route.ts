import { NextResponse } from "next/server";
import { getLatestRelease } from "@/lib/releases";

export const dynamic = "force-dynamic";

export async function GET() {
  const release = await getLatestRelease();
  const { slim, full } = release.editions;

  return NextResponse.json(
    {
      version: release.version,
      notes: release.notes,
      downloadURL: slim.downloadUrl,
      sha256: slim.sha256,
      source: release.isLive ? "github-releases" : "fallback",
      editions: {
        slim: {
          fileName: slim.fileName,
          downloadURL: slim.downloadUrl,
          sha256: slim.sha256,
          size: slim.dmgSize,
          ...(slim.sizeBytes ? { sizeBytes: slim.sizeBytes } : {}),
        },
        full: {
          fileName: full.fileName,
          downloadURL: full.downloadUrl,
          sha256: full.sha256,
          size: full.dmgSize,
          ...(full.sizeBytes ? { sizeBytes: full.sizeBytes } : {}),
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
