# FolderMint Landing Page (Next.js SSR)

Fully server-side rendered landing page, SEO icon-pack catalog, and app utility pages for **FolderMint** (`https://foldermint.sunnysahsi.com`) built with **Next.js 16** App Router.

## Local Development

```bash
cd web
pnpm install
pnpm dev
```

Open `http://localhost:3000`.

## Production Build

```bash
pnpm run typecheck
pnpm run build
pnpm start
```

## Environment Variables

| Variable | Default | Purpose |
| --- | --- | --- |
| `NEXT_PUBLIC_SITE_URL` | `https://foldermint.sunnysahsi.com` | Canonical URL, sitemap, `robots.txt`, Open Graph URLs |
| `NEXT_PUBLIC_GITHUB_URL` | `https://github.com/sahsisunny/foldermint` | GitHub repo links |
| `NEXT_PUBLIC_DOWNLOAD_URL` | `.../releases/latest/download/FolderMint-1.0.0.dmg` | Primary DMG download CTA |

## Routes

- `/` — Landing page (`WebSite`, `SoftwareApplication`, `FAQPage` JSON-LD)
- `/packs` — All 28 icon packs (`CollectionPage` + `BreadcrumbList`)
- `/packs/[slug]` — 28 individual SEO pack pages (`BreadcrumbList` + `ItemList`)
- `/download` — Universal DMG download, SHA-256 checksum & install guide
- `/changelog` — Release notes & version history
- `/support` — Troubleshooting & FAQ
- `/privacy` — Privacy Policy (mirrors `PrivacyInfo.xcprivacy`)
- `/terms` — Terms of Use (MIT License)
- `/update-manifest.json` — In-app update feed queried by `FolderMint.app`
- `/sitemap.xml` — Dynamic sitemap covering all 35 URLs
- `/robots.txt`, `/manifest.webmanifest`, `/opengraph-image`
