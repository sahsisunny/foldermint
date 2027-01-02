import { CHANGELOG_ENTRIES, SITE_CONFIG } from "@/lib/site";

export interface ReleaseEditionInfo {
  label: string;
  badge: string;
  fileName: string;
  dmgSize: string;
  appSize: string | null;
  sizeBytes: number | null;
  sha256: string;
  downloadUrl: string;
  zipFileName: string | null;
  zipUrl: string | null;
  zipSha256: string | null;
  zipSizeBytes: number | null;
}

export interface ReleaseInfo {
  version: string;
  tagName: string;
  releaseDate: string;
  isoDate: string;
  htmlUrl: string;
  notes: string;
  isLive: boolean;
  editions: {
    slim: ReleaseEditionInfo;
    full: ReleaseEditionInfo;
  };
}

export interface ReleaseChangelogSection {
  title: string;
  items: string[];
}

export interface ReleaseChangelogEntry {
  version: string;
  date: string;
  summary: string;
  htmlUrl?: string;
  sections: ReleaseChangelogSection[];
}

interface GitHubAsset {
  name: string;
  size: number;
  browser_download_url: string;
  digest?: string | null;
}

interface GitHubRelease {
  tag_name: string;
  name?: string | null;
  body?: string | null;
  draft: boolean;
  prerelease: boolean;
  published_at?: string | null;
  html_url: string;
  assets: GitHubAsset[];
}

interface ManifestEditionPayload {
  fileName?: string;
  downloadURL?: string;
  sha256?: string;
  sizeBytes?: number;
  zipFileName?: string;
  zipURL?: string;
  zipSHA256?: string;
  zipSizeBytes?: number;
}

interface ManifestPayload {
  version?: string;
  notes?: string;
  downloadURL?: string;
  sha256?: string;
  zipURL?: string;
  zipSHA256?: string;
  zipSizeBytes?: number;
  editions?: {
    slim?: ManifestEditionPayload;
    full?: ManifestEditionPayload;
  };
}

const REVALIDATE_SECONDS = 300;
const FETCH_TIMEOUT_MS = 4500;

function extractRepoSlug(githubUrl: string): string {
  try {
    const parsed = new URL(githubUrl);
    const parts = parsed.pathname.split("/").filter(Boolean);
    if (parts.length >= 2) {
      return `${parts[0]}/${parts[1].replace(/\.git$/, "")}`;
    }
  } catch {
    // Fall through to default repo slug.
  }
  return "sahsisunny/foldermint";
}

function isSafeHttpsUrl(url: string | undefined | null): url is string {
  if (!url) return false;
  try {
    const parsed = new URL(url);
    return parsed.protocol === "https:";
  } catch {
    return false;
  }
}

function normalizeVersion(tagName: string): string {
  return tagName.trim().replace(/^v/i, "");
}

function formatBytesMB(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) return "";
  const mb = bytes / (1024 * 1024);
  if (mb >= 10) return `${Math.round(mb)} MB`;
  return `${mb.toFixed(1)} MB`;
}

function formatDisplayDate(iso: string | null | undefined): string {
  if (!iso) return SITE_CONFIG.releaseDate;
  const parsed = new Date(iso);
  if (Number.isNaN(parsed.getTime())) return SITE_CONFIG.releaseDate;
  return parsed.toLocaleDateString("en-US", {
    year: "numeric",
    month: "long",
    day: "numeric",
  });
}

function formatISODate(iso: string | null | undefined): string {
  if (!iso) return "2027-01-01";
  const parsed = new Date(iso);
  if (Number.isNaN(parsed.getTime())) return iso.slice(0, 10);
  return parsed.toISOString().slice(0, 10);
}

function extractDigestSha256(digest: string | null | undefined): string | null {
  if (!digest) return null;
  const match = digest.match(/^sha256:([a-f0-9]{64})$/i);
  return match ? match[1].toLowerCase() : null;
}

function parseSha256File(text: string): string | null {
  const match = text.trim().match(/^([a-f0-9]{64})\b/i);
  return match ? match[1].toLowerCase() : null;
}

function githubHeaders(): HeadersInit {
  const headers: Record<string, string> = {
    Accept: "application/vnd.github+json",
    "User-Agent": "FolderMint-Web",
  };
  if (process.env.GITHUB_TOKEN) {
    headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
  }
  return headers;
}

async function fetchJson<T>(url: string, headers?: HeadersInit): Promise<T | null> {
  try {
    const res = await fetch(url, {
      headers,
      next: { revalidate: REVALIDATE_SECONDS },
      signal: AbortSignal.timeout(FETCH_TIMEOUT_MS),
    });
    if (!res.ok) return null;
    return (await res.json()) as T;
  } catch {
    return null;
  }
}

async function fetchText(url: string): Promise<string | null> {
  try {
    const res = await fetch(url, {
      next: { revalidate: REVALIDATE_SECONDS },
      signal: AbortSignal.timeout(FETCH_TIMEOUT_MS),
    });
    if (!res.ok) return null;
    return await res.text();
  } catch {
    return null;
  }
}

function isAppRelease(release: GitHubRelease): boolean {
  if (release.draft || release.prerelease) return false;
  // Ignore asset-only tags like "packs-v1"; require semver-like vX.Y.Z tags.
  return /^v?\d+\.\d+\.\d+/i.test(release.tag_name);
}

function parseMarkdownReleaseNotes(body: string | null | undefined, version: string): {
  summary: string;
  sections: ReleaseChangelogSection[];
} {
  const raw = (body ?? "").replace(/\r\n/g, "\n").trim();
  if (!raw) {
    return {
      summary: `Release v${version} of ${SITE_CONFIG.name}.`,
      sections: [],
    };
  }

  const lines = raw.split("\n");
  const summaryLines: string[] = [];
  const sections: ReleaseChangelogSection[] = [];
  let currentSection: ReleaseChangelogSection | null = null;

  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!line) continue;

    // Skip GitHub auto-generated "Full Changelog:" footer links
    if (/^\*\*Full Changelog\*\*:/i.test(line)) continue;

    const headingMatch = line.match(/^#{2,4}\s+(.+)$/);
    if (headingMatch) {
      if (currentSection && currentSection.items.length > 0) {
        sections.push(currentSection);
      }
      currentSection = { title: headingMatch[1].trim(), items: [] };
      continue;
    }

    const bulletMatch = line.match(/^[-*]\s+(.+)$/);
    if (bulletMatch) {
      const cleaned = bulletMatch[1]
        .replace(/\*\*([^*]+)\*\*/g, "$1")
        .replace(/`([^`]+)`/g, "$1")
        .trim();
      if (!currentSection) {
        currentSection = { title: "Highlights", items: [] };
      }
      currentSection.items.push(cleaned);
      continue;
    }

    if (!currentSection) {
      summaryLines.push(line.replace(/\*\*([^*]+)\*\*/g, "$1").trim());
    }
  }

  if (currentSection && currentSection.items.length > 0) {
    sections.push(currentSection);
  }

  return {
    summary: summaryLines.join(" ") || `Release v${version} of ${SITE_CONFIG.name}.`,
    sections,
  };
}

function fallbackRelease(): ReleaseInfo {
  const slim = SITE_CONFIG.editions.slim;
  const full = SITE_CONFIG.editions.full;
  return {
    version: SITE_CONFIG.version,
    tagName: `v${SITE_CONFIG.version}`,
    releaseDate: SITE_CONFIG.releaseDate,
    isoDate: CHANGELOG_ENTRIES[0]?.date ?? "2027-01-01",
    htmlUrl: `${SITE_CONFIG.githubUrl}/releases`,
    notes: `${SITE_CONFIG.name} v${SITE_CONFIG.version} — visit ${SITE_CONFIG.siteUrl}/changelog for release notes.`,
    isLive: false,
    editions: {
      slim: {
        label: slim.label,
        badge: slim.badge,
        fileName: slim.fileName,
        dmgSize: slim.dmgSize,
        appSize: slim.appSize,
        sizeBytes: null,
        sha256: slim.sha256,
        downloadUrl: slim.downloadUrl,
        zipFileName: null,
        zipUrl: null,
        zipSha256: null,
        zipSizeBytes: null,
      },
      full: {
        label: full.label,
        badge: full.badge,
        fileName: full.fileName,
        dmgSize: full.dmgSize,
        appSize: full.appSize,
        sizeBytes: null,
        sha256: full.sha256,
        downloadUrl: full.downloadUrl,
        zipFileName: null,
        zipUrl: null,
        zipSha256: null,
        zipSizeBytes: null,
      },
    },
  };
}

export async function getGitHubReleases(): Promise<GitHubRelease[]> {
  const repoSlug = process.env.GITHUB_REPO || extractRepoSlug(SITE_CONFIG.githubUrl);
  const url = `https://api.github.com/repos/${repoSlug}/releases?per_page=10`;
  const data = await fetchJson<GitHubRelease[]>(url, githubHeaders());
  if (!Array.isArray(data)) return [];
  return data.filter(isAppRelease);
}

export async function getLatestRelease(): Promise<ReleaseInfo> {
  const fallback = fallbackRelease();
  const releases = await getGitHubReleases();
  const latest = releases[0];
  if (!latest) return fallback;

  const version = normalizeVersion(latest.tag_name);
  const assets = latest.assets ?? [];

  const manifestAsset = assets.find((a) => a.name === "update-manifest.json");
  const manifest = manifestAsset && isSafeHttpsUrl(manifestAsset.browser_download_url)
    ? await fetchJson<ManifestPayload>(manifestAsset.browser_download_url)
    : null;

  const slimDmg = assets.find(
    (a) => a.name.toLowerCase().endsWith(".dmg") && !a.name.toLowerCase().includes("-full")
  );
  const fullDmg = assets.find(
    (a) => a.name.toLowerCase().endsWith(".dmg") && a.name.toLowerCase().includes("-full")
  );
  const slimZip = assets.find(
    (a) => a.name.toLowerCase().endsWith(".zip") && !a.name.toLowerCase().includes("-full")
  );
  const fullZip = assets.find(
    (a) => a.name.toLowerCase().endsWith(".zip") && a.name.toLowerCase().includes("-full")
  );

  const slimShaAsset = slimDmg ? assets.find((a) => a.name === `${slimDmg.name}.sha256`) : undefined;
  const fullShaAsset = fullDmg ? assets.find((a) => a.name === `${fullDmg.name}.sha256`) : undefined;
  const slimZipShaAsset = slimZip ? assets.find((a) => a.name === `${slimZip.name}.sha256`) : undefined;
  const fullZipShaAsset = fullZip ? assets.find((a) => a.name === `${fullZip.name}.sha256`) : undefined;

  const [slimShaText, fullShaText, slimZipShaText, fullZipShaText] = await Promise.all([
    !manifest?.editions?.slim?.sha256 && !extractDigestSha256(slimDmg?.digest) && slimShaAsset && isSafeHttpsUrl(slimShaAsset.browser_download_url)
      ? fetchText(slimShaAsset.browser_download_url)
      : Promise.resolve(null),
    !manifest?.editions?.full?.sha256 && !extractDigestSha256(fullDmg?.digest) && fullShaAsset && isSafeHttpsUrl(fullShaAsset.browser_download_url)
      ? fetchText(fullShaAsset.browser_download_url)
      : Promise.resolve(null),
    !manifest?.editions?.slim?.zipSHA256 && !manifest?.zipSHA256 && !extractDigestSha256(slimZip?.digest) && slimZipShaAsset && isSafeHttpsUrl(slimZipShaAsset.browser_download_url)
      ? fetchText(slimZipShaAsset.browser_download_url)
      : Promise.resolve(null),
    !manifest?.editions?.full?.zipSHA256 && !extractDigestSha256(fullZip?.digest) && fullZipShaAsset && isSafeHttpsUrl(fullZipShaAsset.browser_download_url)
      ? fetchText(fullZipShaAsset.browser_download_url)
      : Promise.resolve(null),
  ]);

  const sameAsFallbackVersion = version === fallback.version;

  const slimDownload = isSafeHttpsUrl(manifest?.editions?.slim?.downloadURL)
    ? manifest.editions.slim.downloadURL
    : isSafeHttpsUrl(slimDmg?.browser_download_url)
      ? slimDmg.browser_download_url
      : sameAsFallbackVersion
        ? fallback.editions.slim.downloadUrl
        : `${latest.html_url}`;

  const fullDownload = isSafeHttpsUrl(manifest?.editions?.full?.downloadURL)
    ? manifest.editions.full.downloadURL
    : isSafeHttpsUrl(fullDmg?.browser_download_url)
      ? fullDmg.browser_download_url
      : sameAsFallbackVersion
        ? fallback.editions.full.downloadUrl
        : `${latest.html_url}`;

  const slimZipUrl = isSafeHttpsUrl(manifest?.editions?.slim?.zipURL)
    ? manifest.editions.slim.zipURL
    : isSafeHttpsUrl(manifest?.zipURL)
      ? manifest.zipURL
      : isSafeHttpsUrl(slimZip?.browser_download_url)
        ? slimZip.browser_download_url
        : null;

  const fullZipUrl = isSafeHttpsUrl(manifest?.editions?.full?.zipURL)
    ? manifest.editions.full.zipURL
    : isSafeHttpsUrl(fullZip?.browser_download_url)
      ? fullZip.browser_download_url
      : null;

  const slimBytes = manifest?.editions?.slim?.sizeBytes ?? slimDmg?.size ?? null;
  const fullBytes = manifest?.editions?.full?.sizeBytes ?? fullDmg?.size ?? null;
  const slimZipBytes = manifest?.editions?.slim?.zipSizeBytes ?? manifest?.zipSizeBytes ?? slimZip?.size ?? null;
  const fullZipBytes = manifest?.editions?.full?.zipSizeBytes ?? fullZip?.size ?? null;

  const slimSha =
    manifest?.editions?.slim?.sha256 ||
    extractDigestSha256(slimDmg?.digest) ||
    (slimShaText ? parseSha256File(slimShaText) : null) ||
    (sameAsFallbackVersion ? fallback.editions.slim.sha256 : "");

  const fullSha =
    manifest?.editions?.full?.sha256 ||
    extractDigestSha256(fullDmg?.digest) ||
    (fullShaText ? parseSha256File(fullShaText) : null) ||
    (sameAsFallbackVersion ? fallback.editions.full.sha256 : "");

  const slimZipSha =
    manifest?.editions?.slim?.zipSHA256 ||
    manifest?.zipSHA256 ||
    extractDigestSha256(slimZip?.digest) ||
    (slimZipShaText ? parseSha256File(slimZipShaText) : null) ||
    null;

  const fullZipSha =
    manifest?.editions?.full?.zipSHA256 ||
    extractDigestSha256(fullZip?.digest) ||
    (fullZipShaText ? parseSha256File(fullZipShaText) : null) ||
    null;

  const slimFileName =
    manifest?.editions?.slim?.fileName || slimDmg?.name || `FolderMint-${version}.dmg`;
  const fullFileName =
    manifest?.editions?.full?.fileName || fullDmg?.name || `FolderMint-${version}-Full.dmg`;
  const slimZipFileName =
    manifest?.editions?.slim?.zipFileName || slimZip?.name || (slimZipUrl ? `FolderMint-${version}.zip` : null);
  const fullZipFileName =
    manifest?.editions?.full?.zipFileName || fullZip?.name || (fullZipUrl ? `FolderMint-${version}-Full.zip` : null);

  return {
    version,
    tagName: latest.tag_name,
    releaseDate: formatDisplayDate(latest.published_at),
    isoDate: formatISODate(latest.published_at),
    htmlUrl: isSafeHttpsUrl(latest.html_url) ? latest.html_url : fallback.htmlUrl,
    notes:
      manifest?.notes ||
      `${SITE_CONFIG.name} v${version} — visit ${SITE_CONFIG.siteUrl}/changelog for release notes.`,
    isLive: true,
    editions: {
      slim: {
        label: SITE_CONFIG.editions.slim.label,
        badge: SITE_CONFIG.editions.slim.badge,
        fileName: slimFileName,
        dmgSize: (slimBytes ? formatBytesMB(slimBytes) : "") || (sameAsFallbackVersion ? fallback.editions.slim.dmgSize : "—"),
        appSize: sameAsFallbackVersion ? fallback.editions.slim.appSize : null,
        sizeBytes: slimBytes,
        sha256: slimSha,
        downloadUrl: slimDownload,
        zipFileName: slimZipFileName,
        zipUrl: slimZipUrl,
        zipSha256: slimZipSha,
        zipSizeBytes: slimZipBytes,
      },
      full: {
        label: SITE_CONFIG.editions.full.label,
        badge: `All ${SITE_CONFIG.totalPacks} packs`,
        fileName: fullFileName,
        dmgSize: (fullBytes ? formatBytesMB(fullBytes) : "") || (sameAsFallbackVersion ? fallback.editions.full.dmgSize : "—"),
        appSize: sameAsFallbackVersion ? fallback.editions.full.appSize : null,
        sizeBytes: fullBytes,
        sha256: fullSha,
        downloadUrl: fullDownload,
        zipFileName: fullZipFileName,
        zipUrl: fullZipUrl,
        zipSha256: fullZipSha,
        zipSizeBytes: fullZipBytes,
      },
    },
  };
}

export async function getReleaseHistory(): Promise<ReleaseChangelogEntry[]> {
  const localByVersion = new Map<string, ReleaseChangelogEntry>(
    CHANGELOG_ENTRIES.map((entry) => [
      entry.version,
      {
        version: entry.version,
        date: entry.date,
        summary: entry.summary,
        sections: entry.sections.map((s) => ({ title: s.title, items: [...s.items] })),
      },
    ])
  );

  const releases = await getGitHubReleases();
  if (releases.length === 0) {
    return Array.from(localByVersion.values());
  }

  const merged = new Map<string, ReleaseChangelogEntry>();

  for (const rel of releases) {
    const version = normalizeVersion(rel.tag_name);
    const local = localByVersion.get(version);
    const parsed = parseMarkdownReleaseNotes(rel.body, version);
    merged.set(version, {
      version,
      date: formatISODate(rel.published_at),
      summary: parsed.sections.length > 0 ? parsed.summary : (local?.summary ?? parsed.summary),
      htmlUrl: isSafeHttpsUrl(rel.html_url) ? rel.html_url : undefined,
      sections: parsed.sections.length > 0 ? parsed.sections : (local?.sections ?? []),
    });
  }

  // Include any local unreleased/fallback entry not yet published on GitHub.
  for (const [ver, entry] of localByVersion.entries()) {
    if (!merged.has(ver)) {
      merged.set(ver, entry);
    }
  }

  return Array.from(merged.values()).sort((a, b) =>
    b.version.localeCompare(a.version, undefined, { numeric: true })
  );
}
