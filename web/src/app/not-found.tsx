import Link from "next/link";

export default function NotFound() {
  return (
    <section className="hero container" aria-labelledby="not-found-heading">
      <p className="eyebrow">404</p>
      <h1 id="not-found-heading">Page not found</h1>
      <p className="hero-lead">
        We couldn&apos;t find that page or icon pack. Browse all 28 free packs or head
        back to the FolderMint home page.
      </p>
      <div className="hero-actions">
        <Link href="/" className="btn btn-primary">
          Back Home
        </Link>
        <Link href="/packs" className="btn btn-secondary">
          Explore Icon Packs
        </Link>
      </div>
    </section>
  );
}
