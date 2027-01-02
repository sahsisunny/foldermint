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
      ...(slim.zipUrl ? { zipURL: slim.zipUrl } : {}),
      ...(slim.zipSha256 ? { zipSHA256: slim.zipSha256 } : {}),
      ...(slim.zipSizeBytes ? { zipSizeBytes: slim.zipSizeBytes } : {}),
      source: release.isLive ? "github-releases" : "fallback",
      editions: {
        slim: {
          fileName: slim.fileName,
          downloadURL: slim.downloadUrl,
          sha256: slim.sha256,
          size: slim.dmgSize,
          ...(slim.sizeBytes ? { sizeBytes: slim.sizeBytes } : {}),
          ...(slim.zipFileName ? { zipFileName: slim.zipFileName } : {}),
          ...(slim.zipUrl ? { zipURL: slim.zipUrl } : {}),
          ...(slim.zipSha256 ? { zipSHA256: slim.zipSha256 } : {}),
          ...(slim.zipSizeBytes ? { zipSizeBytes: slim.zipSizeBytes } : {}),
        },
        full: {
          fileName: full.fileName,
          downloadURL: full.downloadUrl,
          sha256: full.sha256,
          size: full.dmgSize,
          ...(full.sizeBytes ? { sizeBytes: full.sizeBytes } : {}),
          ...(full.zipFileName ? { zipFileName: full.zipFileName } : {}),
          ...(full.zipUrl ? { zipURL: full.zipUrl } : {}),
          ...(full.zipSha256 ? { zipSHA256: full.zipSha256 } : {}),
          ...(full.zipSizeBytes ? { zipSizeBytes: full.zipSizeBytes } : {}),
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
