import Link from "next/link";

export default function NotFound() {
  return (
    <section className="hero container" aria-labelledby="not-found-heading">
      <div className="not-found-icon-wrap" aria-hidden="true">
        <img
          src="/images/foldermint-icon.webp"
          alt=""
          width={116}
          height={116}
          className="not-found-icon"
        />
      </div>
      <p className="eyebrow">404 · Folder Not Found</p>
      <h1 id="not-found-heading">Nothing inside this folder.</h1>
      <p className="hero-lead">
        Head back home or browse all 28 free macOS folder icon packs.
      </p>
      <div className="hero-actions">
        <Link href="/" className="btn btn-primary">
          Back Home
        </Link>
        <Link href="/packs" className="btn btn-secondary">
          Explore 28 Packs
        </Link>
      </div>
    </section>
  );
}
