import { readFile } from "node:fs/promises";
import path from "node:path";
import { ImageResponse } from "next/og";
import { getLatestRelease } from "@/lib/releases";
import { SITE_CONFIG } from "@/lib/site";

export const alt = `FolderMint — Make every folder yours. ${SITE_CONFIG.totalIcons} lossless macOS folder icons, free and open source.`;
export const size = {
  width: 1200,
  height: 630,
};
export const contentType = "image/png";

export default async function OpenGraphImage() {
  const [iconBuffer, release] = await Promise.all([
    readFile(path.join(process.cwd(), "public/images/foldermint-icon.png")),
    getLatestRelease(),
  ]);
  const iconDataUrl = `data:image/png;base64,${iconBuffer.toString("base64")}`;

  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          padding: "72px 84px",
          background:
            "linear-gradient(135deg, #071e1c 0%, #0d3b37 52%, #0f766e 100%)",
          color: "#ecfdf5",
          fontFamily: "system-ui, -apple-system, sans-serif",
        }}
      >
        <div
          style={{
            display: "flex",
            flexDirection: "column",
            maxWidth: "660px",
          }}
        >
          <div
            style={{
              display: "flex",
              alignItems: "center",
              fontSize: 22,
              fontWeight: 600,
              color: "#5eead4",
              marginBottom: 22,
            }}
          >
            {`Free & Open Source · macOS 14+ · v${release.version}`}
          </div>
          <div
            style={{
              fontSize: 72,
              fontWeight: 800,
              lineHeight: 1.05,
              letterSpacing: "-0.04em",
              marginBottom: 24,
            }}
          >
            {SITE_CONFIG.name}
          </div>
          <div
            style={{
              fontSize: 32,
              color: "#ccfbf1",
              lineHeight: 1.3,
              marginBottom: 34,
            }}
          >
            {`${SITE_CONFIG.tagline} ${SITE_CONFIG.totalIcons} lossless icons, Bulk AI Sort & Custom Icon Studio.`}
          </div>
          <div style={{ display: "flex", gap: 16 }}>
            <div
              style={{
                padding: "12px 22px",
                borderRadius: 999,
                background: "rgba(94, 234, 212, 0.18)",
                border: "1px solid rgba(94, 234, 212, 0.4)",
                fontSize: 22,
                color: "#ecfdf5",
              }}
            >
              {`${SITE_CONFIG.totalPacks} Icon Packs`}
            </div>
            <div
              style={{
                padding: "12px 22px",
                borderRadius: 999,
                background: "rgba(94, 234, 212, 0.18)",
                border: "1px solid rgba(94, 234, 212, 0.4)",
                fontSize: 22,
                color: "#ecfdf5",
              }}
            >
              1024×1024 Lossless
            </div>
          </div>
        </div>

        <img
          src={iconDataUrl}
          alt=""
          width={340}
          height={340}
        />
      </div>
    ),
    size
  );
}
