"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import type { WebIcon, WebPack } from "@/lib/catalog";
import {
  ACCENT_PRESETS,
  COLOR_PALETTES,
  CURATED_EMOJIS,
  CURATED_SYMBOLS,
  DEFAULT_SPEC,
  DefaultMacFolder,
  FolderArtwork,
  TEXTURE_STYLES,
  type CustomFolderSpec,
  type MonogramFont,
  type StudioKind,
} from "./FolderArtwork";
import { FinderDockIcon, MacSFIcon, type SFIconName } from "./MacSFIcon";

type SidebarSection =
  | "browse"
  | "myFolders"
  | "iconPacks"
  | "customIcons"
  | "favorites"
  | "recentlyUsed"
  | "settings"
  | "about";

type InlineRoute =
  | { type: "customCreator" }
  | { type: "aiGenerator" }
  | { type: "previewApply"; icon: AppIcon }
  | null;

type AppIcon =
  | { id: string; name: string; category: string; kind: "image"; src: string }
  | { id: string; name: string; category: string; kind: "custom"; spec: CustomFolderSpec };

interface DesktopFolder {
  id: string;
  name: string;
  path: string;
  applied: AppIcon | null;
  previous: AppIcon | null;
  status: "Applied" | "Default";
}

interface MacOSFolderMintDemoProps {
  packs: WebPack[];
  version?: string;
}

const LIBRARY_ITEMS: { id: SidebarSection; title: string; icon: SFIconName }[] = [
  { id: "browse", title: "Browse", icon: "browse" },
  { id: "myFolders", title: "My Folders", icon: "myFolders" },
  { id: "iconPacks", title: "Icon Packs", icon: "iconPacks" },
  { id: "customIcons", title: "Custom Icons", icon: "customIcons" },
  { id: "favorites", title: "Favourites", icon: "favorites" },
  { id: "recentlyUsed", title: "Recently Used", icon: "recentlyUsed" },
];

const KIND_TABS: { id: StudioKind; title: string; icon: SFIconName }[] = [
  { id: "symbol", title: "Symbol", icon: "symbol" },
  { id: "emoji", title: "Emoji", icon: "emoji" },
  { id: "monogram", title: "Monogram", icon: "monogram" },
  { id: "color", title: "Color", icon: "color" },
];

const AI_QUICK_IDEAS = [
  { id: "diya", emoji: "🪔", title: "Diwali Diya", sub: "Warm golden flame", iconId: "fest-diwali" },
  { id: "camera", emoji: "📸", title: "Retro Camera", sub: "Classic analog look", iconId: "retro-polaroid" },
  { id: "matcha", emoji: "🍵", title: "Matcha Cup", sub: "Calm ceramic mug", iconId: "aesthetic-matcha" },
  { id: "reactor", emoji: "⚛️", title: "Reactor Core", sub: "Glowing cyan rings", iconId: "armor-plasma" },
  { id: "code", emoji: "💻", title: "Code Cube", sub: "Neon dev emblem", iconId: "dev-backend" },
  { id: "sakura", emoji: "🌸", title: "Sakura Branch", sub: "Soft spring petals", iconId: "blossom-sakura" },
] as const;

const AI_PRESETS = ["3D Icon", "Flat Vector", "Glass Emblem", "Craft Patch"] as const;

function renderIconPreview(icon: AppIcon, size: number) {
  if (icon.kind === "image") {
    return (
      <img
        src={icon.src}
        alt={icon.name}
        width={size}
        height={size}
        className="macos-app-icon-img"
        style={{ width: size, height: Math.round(size * 0.92) }}
        loading="lazy"
      />
    );
  }
  return <FolderArtwork spec={icon.spec} size={size} />;
}

export function MacOSFolderMintDemo({ packs, version = "1.1.0" }: MacOSFolderMintDemoProps) {
  const allPackIcons = useMemo<AppIcon[]>(
    () =>
      packs.flatMap((p) =>
        p.icons.map((ic: WebIcon) => ({
          id: ic.id,
          name: ic.name,
          category: p.name,
          kind: "image" as const,
          src: ic.src,
        })),
      ),
    [packs],
  );

  const iconById = useMemo(
    () => new Map(allPackIcons.map((i) => [i.id, i])),
    [allPackIcons],
  );

  const [appearance, setAppearance] = useState<"dark" | "light">("dark");
  const [section, setSection] = useState<SidebarSection>("browse");
  const [inlineRoute, setInlineRoute] = useState<InlineRoute>({ type: "customCreator" });
  const [selectedPackId, setSelectedPackId] = useState<string | null>(null);
  const [searchText, setSearchText] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("All");

  // Window state
  const [isMinimized, setIsMinimized] = useState(false);
  const [isExpanded, setIsExpanded] = useState(false);
  const [winOffset, setWinOffset] = useState({ x: 0, y: 0 });
  const dragRef = useRef<{ startX: number; startY: number; origX: number; origY: number } | null>(null);

  // Desktop folders + live app state
  const [selectedDesktopId, setSelectedDesktopId] = useState<string | null>("projects");
  const [folders, setFolders] = useState<DesktopFolder[]>(() => {
    const devCloud = allPackIcons.find((i) => i.id === "dev-cloud") ?? null;
    const gradAurora = allPackIcons.find((i) => i.id === "gradient-aurora") ?? null;
    return [
      { id: "projects", name: "Projects", path: "~/Developer/Projects", applied: devCloud, previous: null, status: devCloud ? "Applied" : "Default" },
      { id: "design", name: "Design", path: "~/Desktop/Design", applied: gradAurora, previous: null, status: gradAurora ? "Applied" : "Default" },
      { id: "photos", name: "Photos", path: "~/Pictures/Trips", applied: null, previous: null, status: "Default" },
      { id: "finance", name: "Finance", path: "~/Documents/Finance", applied: null, previous: null, status: "Default" },
    ];
  });

  const [customIcons, setCustomIcons] = useState<AppIcon[]>([]);
  const [favoriteIds, setFavoriteIds] = useState<string[]>(["dev-cloud", "gradient-aurora", "space-saturn"]);
  const [recentIds, setRecentIds] = useState<string[]>(["dev-cloud", "gradient-aurora"]);
  const [toast, setToast] = useState<string | null>(null);

  // Custom Icon Studio state
  const [spec, setSpec] = useState<CustomFolderSpec>(DEFAULT_SPEC);
  const [studioName, setStudioName] = useState("My Symbol Folder");
  const [studioBackdrop, setStudioBackdrop] = useState<"dark" | "light" | "checker">("dark");
  const [isDraggingCanvas, setIsDraggingCanvas] = useState(false);
  const canvasDragRef = useRef<{ x: number; y: number; ox: number; oy: number } | null>(null);

  // AI Generate state
  const [aiStep, setAiStep] = useState<1 | 2 | 3>(1);
  const [aiPrompt, setAiPrompt] = useState("Golden Diwali diya lamp with warm glowing flame");
  const [aiPreset, setAiPreset] = useState<(typeof AI_PRESETS)[number]>("3D Icon");
  const [aiSelectedIdea, setAiSelectedIdea] = useState<string>("diya");
  const [aiGenerating, setAiGenerating] = useState(false);
  const [aiResultIcon, setAiResultIcon] = useState<AppIcon | null>(null);

  // Preview & Apply state
  const [previewBackdrop, setPreviewBackdrop] = useState<"dark" | "light" | "checker">("dark");
  const [previewTargetIds, setPreviewTargetIds] = useState<string[]>(["projects"]);
  const [previewZoom, setPreviewZoom] = useState(1);

  const [clockText, setClockText] = useState("Wed 6:22 PM");
  useEffect(() => {
    const updateClock = () => {
      const now = new Date();
      setClockText(
        now.toLocaleString("en-US", {
          weekday: "short",
          hour: "numeric",
          minute: "2-digit",
        }),
      );
    };
    updateClock();
    const id = window.setInterval(updateClock, 30_000);
    return () => window.clearInterval(id);
  }, []);

  useEffect(() => {
    if (!toast) return;
    const id = window.setTimeout(() => setToast(null), 2600);
    return () => window.clearTimeout(id);
  }, [toast]);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape" && inlineRoute) setInlineRoute(null);
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [inlineRoute]);

  const showToast = (msg: string) => setToast(msg);

  const toggleFavorite = (id: string) => {
    setFavoriteIds((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]));
  };

  const applyIconToFolders = (icon: AppIcon, targetIds: string[]) => {
    if (targetIds.length === 0) return;
    setFolders((prev) =>
      prev.map((f) =>
        targetIds.includes(f.id) ? { ...f, previous: f.applied, applied: icon, status: "Applied" } : f,
      ),
    );
    setRecentIds((prev) => [icon.id, ...prev.filter((x) => x !== icon.id)].slice(0, 12));
    if (icon.kind === "custom") {
      setCustomIcons((prev) => (prev.some((c) => c.id === icon.id) ? prev : [icon, ...prev]));
    }
    const targetLabel =
      targetIds.length === 1
        ? folders.find((f) => f.id === targetIds[0])?.name ?? "folder"
        : `${targetIds.length} folders`;
    showToast(`Applied “${icon.name}” to ${targetLabel}`);
  };

  const restoreFolder = (folderId: string) => {
    const f = folders.find((x) => x.id === folderId);
    if (!f) return;
    setFolders((prev) =>
      prev.map((item) =>
        item.id === folderId
          ? { ...item, applied: item.previous, previous: null, status: item.previous ? "Applied" : "Default" }
          : item,
      ),
    );
    showToast(f.previous ? `Restored earlier icon on ${f.name}` : `Restored default icon on ${f.name}`);
  };

  const restoreAllFolders = () => {
    setFolders((prev) => prev.map((f) => ({ ...f, applied: null, previous: null, status: "Default" })));
    showToast("Restored all desktop folders to default");
  };

  const saveCustomIconFromStudio = (alsoApply: boolean) => {
    const id = `custom-${Date.now()}`;
    const trimmed = studioName.trim() || `My ${spec.kind} Folder`;
    const newIcon: AppIcon = {
      id,
      name: trimmed,
      category: "Custom",
      kind: "custom",
      spec: { ...spec },
    };
    setCustomIcons((prev) => [newIcon, ...prev]);
    if (alsoApply) {
      setPreviewTargetIds([selectedDesktopId ?? "projects"]);
      setInlineRoute({ type: "previewApply", icon: newIcon });
    } else {
      showToast(`Saved “${trimmed}” to Custom Icons`);
    }
  };

  const runAIGenerate = () => {
    setAiGenerating(true);
    window.setTimeout(() => {
      const idea = AI_QUICK_IDEAS.find((q) => q.id === aiSelectedIdea) ?? AI_QUICK_IDEAS[0];
      const realIcon = iconById.get(idea.iconId);
      const generated: AppIcon = realIcon
        ? {
            id: `ai-${idea.id}-${Date.now()}`,
            name: idea.title,
            category: "Custom",
            kind: "image",
            src: realIcon.kind === "image" ? realIcon.src : "",
          }
        : {
            id: `ai-${Date.now()}`,
            name: idea.title,
            category: "Custom",
            kind: "custom",
            spec: { ...DEFAULT_SPEC, aiAura: true },
          };
      setAiResultIcon(generated);
      setCustomIcons((prev) => [generated, ...prev]);
      setAiGenerating(false);
      setAiStep(2);
    }, 950);
  };

  const startWindowDrag = (e: React.PointerEvent<HTMLDivElement>) => {
    if (isExpanded) return;
    if ((e.target as HTMLElement).closest("button, input")) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    dragRef.current = { startX: e.clientX, startY: e.clientY, origX: winOffset.x, origY: winOffset.y };
  };

  const moveWindowDrag = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!dragRef.current) return;
    const dx = Math.max(-140, Math.min(140, dragRef.current.origX + (e.clientX - dragRef.current.startX)));
    const dy = Math.max(-44, Math.min(54, dragRef.current.origY + (e.clientY - dragRef.current.startY)));
    setWinOffset({ x: dx, y: dy });
  };

  const endWindowDrag = () => {
    dragRef.current = null;
  };

  const startCanvasDrag = (e: React.PointerEvent<HTMLDivElement>) => {
    e.currentTarget.setPointerCapture(e.pointerId);
    setIsDraggingCanvas(true);
    canvasDragRef.current = { x: e.clientX, y: e.clientY, ox: spec.offsetX, oy: spec.offsetY };
  };

  const moveCanvasDrag = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!canvasDragRef.current) return;
    const ox = Math.max(-0.55, Math.min(0.55, canvasDragRef.current.ox + (e.clientX - canvasDragRef.current.x) / 140));
    const oy = Math.max(-0.45, Math.min(0.45, canvasDragRef.current.oy + (e.clientY - canvasDragRef.current.y) / 120));
    setSpec((s) => ({ ...s, offsetX: ox, offsetY: oy }));
  };

  const endCanvasDrag = () => {
    setIsDraggingCanvas(false);
    canvasDragRef.current = null;
  };

  const allLibraryIcons = useMemo(() => [...customIcons, ...allPackIcons], [customIcons, allPackIcons]);
  const categories = useMemo(() => ["All", "Custom", ...packs.slice(0, 8).map((p) => p.name)], [packs]);
  const filteredIcons = useMemo(() => {
    const q = searchText.trim().toLowerCase();
    return allLibraryIcons
      .filter((ic) => {
        const matchCat = categoryFilter === "All" || ic.category === categoryFilter;
        const matchSearch = !q || ic.name.toLowerCase().includes(q) || ic.category.toLowerCase().includes(q);
        return matchCat && matchSearch;
      })
      .slice(0, 48);
  }, [allLibraryIcons, categoryFilter, searchText]);

  const appliedCount = folders.filter((f) => f.applied !== null).length;
  const activePack = packs.find((p) => p.id === selectedPackId) ?? null;
  const favoriteIcons = useMemo(() => allLibraryIcons.filter((i) => favoriteIds.includes(i.id)), [allLibraryIcons, favoriteIds]);
  const recentIcons = useMemo(
    () => recentIds.map((id) => allLibraryIcons.find((i) => i.id === id)).filter((i): i is AppIcon => Boolean(i)),
    [allLibraryIcons, recentIds],
  );

  const sidebarCount = (id: SidebarSection) => {
    if (id === "myFolders") return appliedCount;
    if (id === "customIcons") return customIcons.length;
    if (id === "favorites") return favoriteIcons.length;
    return 0;
  };

  const navigateSidebar = (next: SidebarSection) => {
    setSection(next);
    setInlineRoute(null);
    setIsMinimized(false);
    if (next !== "iconPacks") setSelectedPackId(null);
  };

  const openCustomStudio = () => {
    setIsMinimized(false);
    setInlineRoute({ type: "customCreator" });
  };

  const openAIGenerate = () => {
    setIsMinimized(false);
    setAiStep(1);
    setInlineRoute({ type: "aiGenerator" });
  };

  const openPreviewFor = (icon: AppIcon, folderId?: string) => {
    setPreviewTargetIds([folderId ?? selectedDesktopId ?? "projects"]);
    setPreviewZoom(1);
    setInlineRoute({ type: "previewApply", icon });
  };

  const showUnifiedToolbar = inlineRoute === null;

  return (
    <div
      className={`macos-desktop macos-theme-${appearance}`}
      role="region"
      aria-label="Interactive macOS desktop running FolderMint"
    >
      {/* macOS Menu Bar */}
      <div className="macos-menubar">
        <div className="macos-menubar-left">
          <img
            src="/images/foldermint-icon.webp"
            alt=""
            width={14}
            height={14}
            className="macos-menubar-appicon"
          />
          <strong className="macos-menu-app">FolderMint</strong>
          <span className="macos-menu-item">File</span>
          <span className="macos-menu-item">Edit</span>
          <span className="macos-menu-item">View</span>
          <span className="macos-menu-item">Window</span>
          <span className="macos-menu-item">Help</span>
        </div>
        <div className="macos-menubar-right">
          <button
            type="button"
            className="macos-menubar-btn"
            onClick={() => {
              const next = appearance === "dark" ? "light" : "dark";
              setAppearance(next);
              setStudioBackdrop(next);
              setPreviewBackdrop(next);
            }}
            title="Toggle macOS Light / Dark mode"
            aria-label={`Switch to ${appearance === "dark" ? "light" : "dark"} mode`}
          >
            <MacSFIcon name={appearance === "dark" ? "sun" : "moon"} size={13} />
          </button>
          <span className="macos-status-dot">
            <MacSFIcon name="wifi" size={13} />
          </span>
          <span className="macos-status-battery" aria-hidden="true">
            <span />
          </span>
          <span className="macos-clock">{clockText}</span>
        </div>
      </div>

      {/* Desktop workspace area */}
      <div className="macos-stage">
        {/* Real interactive Desktop Folders */}
        <div className="macos-desktop-icons" aria-label="macOS Desktop folders">
          {folders.map((folder) => {
            const isSelected = selectedDesktopId === folder.id;
            return (
              <button
                key={folder.id}
                type="button"
                className={`macos-desktop-folder ${isSelected ? "selected" : ""}`}
                onClick={() => setSelectedDesktopId(folder.id)}
                onDoubleClick={() => {
                  setIsMinimized(false);
                  if (folder.applied) openPreviewFor(folder.applied, folder.id);
                  else openCustomStudio();
                }}
                title={`Click to select · Double-click to customise ${folder.name}`}
              >
                <span
                  key={folder.applied?.id ?? "default"}
                  className={`macos-desktop-folder-glyph macos-folder-pop ${folder.applied ? "has-ripple" : ""}`}
                >
                  {folder.applied ? renderIconPreview(folder.applied, 56) : <DefaultMacFolder size={56} />}
                </span>
                <span className="macos-desktop-folder-label">{folder.name}</span>
              </button>
            );
          })}
        </div>

        {/* FolderMint macOS NavigationSplitView Window */}
        {!isMinimized && (
          <div
            className={`macos-window ${isExpanded ? "expanded" : ""}`}
            style={
              isExpanded
                ? undefined
                : { transform: `translate(${winOffset.x}px, ${winOffset.y}px)` }
            }
          >
            {/* Sidebar (exact ContentView.swift structure) */}
            <aside className="macos-sidebar" aria-label="FolderMint sidebar">
              <div
                className="macos-traffic-bar"
                onPointerDown={startWindowDrag}
                onPointerMove={moveWindowDrag}
                onPointerUp={endWindowDrag}
                onPointerCancel={endWindowDrag}
              >
                <button
                  type="button"
                  className="macos-light macos-light-red"
                  aria-label="Minimize FolderMint window"
                  onClick={() => setIsMinimized(true)}
                />
                <button
                  type="button"
                  className="macos-light macos-light-yellow"
                  aria-label="Minimize to Dock"
                  onClick={() => setIsMinimized(true)}
                />
                <button
                  type="button"
                  className="macos-light macos-light-green"
                  aria-label={isExpanded ? "Restore window size" : "Expand window"}
                  onClick={() => {
                    setIsExpanded((v) => !v);
                    setWinOffset({ x: 0, y: 0 });
                  }}
                />
              </div>

              <div className="macos-sidebar-scroll">
                <div className="macos-sidebar-group">
                  <span className="macos-sidebar-heading">Library</span>
                  {LIBRARY_ITEMS.map((item) => {
                    const active = inlineRoute === null && section === item.id;
                    const count = sidebarCount(item.id);
                    return (
                      <button
                        key={item.id}
                        type="button"
                        className={`macos-nav-item ${active ? "active" : ""}`}
                        onClick={() => navigateSidebar(item.id)}
                      >
                        <span className="macos-nav-glyph">
                          <MacSFIcon name={item.icon} size={14} strokeWidth={active ? 2.1 : 1.7} />
                        </span>
                        <span className="macos-nav-label">{item.title}</span>
                        {count > 0 && <span className="macos-nav-badge">{count}</span>}
                      </button>
                    );
                  })}
                </div>

                <div className="macos-sidebar-group">
                  <span className="macos-sidebar-heading">Quick Actions</span>
                  <button
                    type="button"
                    className={`macos-nav-item tint-blue ${inlineRoute?.type === "previewApply" ? "active" : ""}`}
                    onClick={() => openPreviewFor(customIcons[0] ?? allPackIcons[0])}
                  >
                    <span className="macos-nav-glyph"><MacSFIcon name="chooseFolders" size={14} /></span>
                    <span className="macos-nav-label">Choose Folders</span>
                  </button>
                  <button
                    type="button"
                    className={`macos-nav-item tint-purple ${inlineRoute?.type === "aiGenerator" ? "active" : ""}`}
                    onClick={openAIGenerate}
                  >
                    <span className="macos-nav-glyph"><MacSFIcon name="aiGenerate" size={14} /></span>
                    <span className="macos-nav-label">AI Generate</span>
                  </button>
                  <button
                    type="button"
                    className={`macos-nav-item tint-indigo ${inlineRoute?.type === "customCreator" ? "active" : ""}`}
                    onClick={openCustomStudio}
                  >
                    <span className="macos-nav-glyph"><MacSFIcon name="createCustom" size={14} /></span>
                    <span className="macos-nav-label">Create Custom</span>
                  </button>
                </div>
              </div>

              <div className="macos-sidebar-bottom">
                <button
                  type="button"
                  className={`macos-nav-item ${inlineRoute === null && section === "settings" ? "active" : ""}`}
                  onClick={() => navigateSidebar("settings")}
                >
                  <span className="macos-nav-glyph"><MacSFIcon name="settings" size={14} /></span>
                  <span className="macos-nav-label">Settings</span>
                </button>
                <button
                  type="button"
                  className={`macos-nav-item ${inlineRoute === null && section === "about" ? "active" : ""}`}
                  onClick={() => navigateSidebar("about")}
                >
                  <span className="macos-nav-glyph"><MacSFIcon name="about" size={14} /></span>
                  <span className="macos-nav-label">About</span>
                  <span className="macos-nav-version">v{version}</span>
                </button>
              </div>
            </aside>

            {/* Detail Content Area */}
            <div className="macos-detail">
              {/* Standard Toolbar (for Library views matching SwiftUI navigationTitle + searchable) */}
              {showUnifiedToolbar && (
                <div
                  className="macos-toolbar"
                  onPointerDown={startWindowDrag}
                  onPointerMove={moveWindowDrag}
                  onPointerUp={endWindowDrag}
                  onPointerCancel={endWindowDrag}
                >
                  <div className="macos-toolbar-left">
                    {section === "iconPacks" && activePack && (
                      <button
                        type="button"
                        className="macos-glass-circle"
                        aria-label="Back to All Icon Packs"
                        onClick={() => setSelectedPackId(null)}
                      >
                        <MacSFIcon name="chevronLeft" size={14} />
                      </button>
                    )}
                    <span className="macos-toolbar-title">
                      {section === "browse"
                        ? "Browse"
                        : section === "myFolders"
                          ? "My Folders"
                          : section === "iconPacks"
                            ? activePack?.name ?? "Icon Packs"
                            : section === "customIcons"
                              ? "Custom Icons"
                              : section === "favorites"
                                ? "Favourites"
                                : section === "recentlyUsed"
                                  ? "Recently Used"
                                  : section === "settings"
                                    ? "Settings"
                                    : "About"}
                    </span>
                  </div>

                  <div className="macos-toolbar-right">
                    {section === "browse" && (
                      <label className="macos-search-wrap">
                        <MacSFIcon name="search" size={12} />
                        <input
                          type="search"
                          value={searchText}
                          onChange={(e) => setSearchText(e.target.value)}
                          placeholder="Search icons or styles"
                          aria-label="Search icons or styles"
                          className="macos-search"
                        />
                      </label>
                    )}
                    {section === "myFolders" && appliedCount > 0 && (
                      <button
                        type="button"
                        className="macos-glass-btn danger"
                        onClick={restoreAllFolders}
                      >
                        <MacSFIcon name="rotateCcw" size={12} />
                        Restore All
                      </button>
                    )}
                    {section === "iconPacks" && !activePack && (
                      <span className="macos-pill-tag green">All {packs.length} ready offline</span>
                    )}
                  </div>
                </div>
              )}

              {/* Dynamic View Body */}
              <div
                key={inlineRoute ? inlineRoute.type : `${section}-${selectedPackId ?? "root"}`}
                className="macos-body macos-view-enter"
              >
                {/* --- INLINE: CUSTOM ICON STUDIO (exact StudioPageHeader + 2-column CustomIconCreatorSheet.swift) --- */}
                {inlineRoute?.type === "customCreator" && (
                  <div className="macos-studio">
                    <div
                      className="macos-page-header"
                      onPointerDown={startWindowDrag}
                      onPointerMove={moveWindowDrag}
                      onPointerUp={endWindowDrag}
                      onPointerCancel={endWindowDrag}
                    >
                      <div className="macos-page-header-row">
                        <button
                          type="button"
                          className="macos-glass-circle"
                          aria-label="Back"
                          onClick={() => setInlineRoute(null)}
                        >
                          <MacSFIcon name="chevronLeft" size={14} />
                        </button>
                        <span className="macos-header-badge indigo">
                          <MacSFIcon name="createCustom" size={17} />
                        </span>
                        <div className="macos-header-text">
                          <strong>Custom Icon Studio</strong>
                          <span>Choose a style, drag directly on the canvas to position, and inspect live at 32px and 64px.</span>
                        </div>
                      </div>

                      <div className="macos-kind-bar" role="group" aria-label="Custom icon style">
                        {KIND_TABS.map((tab) => (
                          <button
                            key={tab.id}
                            type="button"
                            className={`macos-pill ${spec.kind === tab.id ? "active" : ""}`}
                            aria-pressed={spec.kind === tab.id}
                            onClick={() => {
                              setSpec((s) => ({ ...s, kind: tab.id, offsetX: 0, offsetY: 0 }));
                              if (studioName.startsWith("My ") && studioName.endsWith(" Folder")) {
                                setStudioName(`My ${tab.title} Folder`);
                              }
                            }}
                          >
                            <MacSFIcon name={tab.icon} size={12} />
                            {tab.title}
                          </button>
                        ))}
                      </div>
                    </div>

                    <div className="macos-studio-grid">
                      {/* Preview Canvas Column */}
                      <div className="macos-studio-preview-col">
                        <div
                          className={`macos-canvas backdrop-${studioBackdrop} ${isDraggingCanvas ? "dragging" : ""}`}
                          onPointerDown={startCanvasDrag}
                          onPointerMove={moveCanvasDrag}
                          onPointerUp={endCanvasDrag}
                          onPointerCancel={endCanvasDrag}
                        >
                          <div className="macos-backdrop-pills" role="group" aria-label="Canvas backdrop">
                            {(["light", "dark", "checker"] as const).map((b) => (
                              <button
                                key={b}
                                type="button"
                                className={studioBackdrop === b ? "active" : undefined}
                                aria-label={`${b} backdrop`}
                                onClick={(e) => {
                                  e.stopPropagation();
                                  setStudioBackdrop(b);
                                }}
                              >
                                <MacSFIcon name={b === "light" ? "sun" : b === "dark" ? "moon" : "checker"} size={12} />
                              </button>
                            ))}
                          </div>

                          <div
                            key={`${spec.kind}-${spec.symbol}-${spec.emoji}-${spec.monogram}-${spec.monogramFont}-${spec.primaryHex}-${spec.secondaryHex}-${spec.useGradient}-${spec.texture}-${spec.accentHex}-${spec.showPaperTab}-${spec.showMedallion}-${spec.showVignette}`}
                            className="macos-canvas-art-pop"
                          >
                            <FolderArtwork spec={spec} size={184} />
                            <span className="macos-canvas-sheen" aria-hidden="true" />
                          </div>

                          <span className="macos-canvas-hint">
                            <MacSFIcon name="handDraw" size={11} />
                            Drag to reposition
                          </span>
                        </div>

                        <div className="macos-finder-preview-card">
                          <span className="macos-finder-preview-title">Finder size preview</span>
                          <div className="macos-size-row" aria-label="Finder size preview">
                            {[
                              { title: "Light 64", size: 42, dark: false },
                              { title: "Dark 64", size: 42, dark: true },
                              { title: "32px", size: 26, dark: false },
                              { title: "32px", size: 26, dark: true },
                            ].map((tile, i) => (
                              <div key={i} className="macos-size-tile">
                                <div className={`macos-size-box ${tile.dark ? "dark" : "light"}`}>
                                  <FolderArtwork spec={spec} size={tile.size} decorative />
                                </div>
                                <span>{tile.title}</span>
                              </div>
                            ))}
                          </div>
                        </div>
                      </div>

                      {/* Controls Column (exact StudioSectionCard 16px rounded cards) */}
                      <div className="macos-studio-controls-col">
                        {spec.kind === "symbol" && (
                          <div className="macos-section-card">
                            <span className="macos-card-title">SF Symbol</span>
                            <div className="macos-chip-wrap">
                              {CURATED_SYMBOLS.map((sym) => (
                                <button
                                  key={sym.id}
                                  type="button"
                                  className={`macos-mini-chip ${spec.symbol === sym.id ? "active" : ""}`}
                                  onClick={() => setSpec((s) => ({ ...s, symbol: sym.id }))}
                                >
                                  {sym.label}
                                </button>
                              ))}
                            </div>
                          </div>
                        )}

                        {spec.kind === "emoji" && (
                          <div className="macos-section-card">
                            <span className="macos-card-title">Emoji</span>
                            <div className="macos-emoji-grid">
                              {CURATED_EMOJIS.map((em) => (
                                <button
                                  key={em}
                                  type="button"
                                  className={`macos-emoji-btn ${spec.emoji === em ? "active" : ""}`}
                                  onClick={() => setSpec((s) => ({ ...s, emoji: em }))}
                                >
                                  {em}
                                </button>
                              ))}
                            </div>
                          </div>
                        )}

                        {spec.kind === "monogram" && (
                          <div className="macos-section-card">
                            <span className="macos-card-title">Monogram (1–4 chars)</span>
                            <input
                              type="text"
                              maxLength={4}
                              value={spec.monogram}
                              onChange={(e) => setSpec((s) => ({ ...s, monogram: e.target.value.toUpperCase() }))}
                              aria-label="Monogram text"
                              className="macos-text-input"
                            />
                            <div className="macos-chip-wrap">
                              {(["rounded", "mono", "serif"] as MonogramFont[]).map((font) => (
                                <button
                                  key={font}
                                  type="button"
                                  className={`macos-mini-chip ${spec.monogramFont === font ? "active" : ""}`}
                                  onClick={() => setSpec((s) => ({ ...s, monogramFont: font }))}
                                >
                                  {font[0].toUpperCase() + font.slice(1)}
                                </button>
                              ))}
                            </div>
                          </div>
                        )}

                        <div className="macos-section-card">
                          <div className="macos-card-head">
                            <span className="macos-card-title">Color &amp; Texture</span>
                            <button
                              type="button"
                              className="macos-link-btn"
                              onClick={() => setSpec((s) => ({ ...s, useGradient: !s.useGradient }))}
                            >
                              {spec.useGradient ? "Gradient" : "Solid"}
                            </button>
                          </div>

                          <div className="macos-swatch-row">
                            {COLOR_PALETTES.map((pal) => {
                              const active = spec.primaryHex === pal.primary;
                              return (
                                <button
                                  key={pal.name}
                                  type="button"
                                  title={pal.name}
                                  aria-label={pal.name}
                                  className={`macos-swatch ${active ? "active" : ""}`}
                                  style={{ background: `linear-gradient(135deg, ${pal.primary}, ${pal.secondary})` }}
                                  onClick={() => setSpec((s) => ({ ...s, primaryHex: pal.primary, secondaryHex: pal.secondary }))}
                                />
                              );
                            })}
                          </div>

                          <div className="macos-chip-wrap">
                            {TEXTURE_STYLES.map((t) => (
                              <button
                                key={t.id}
                                type="button"
                                className={`macos-mini-chip ${spec.texture === t.id ? "active" : ""}`}
                                onClick={() => setSpec((s) => ({ ...s, texture: t.id }))}
                              >
                                {t.label}
                              </button>
                            ))}
                          </div>
                        </div>

                        <div className="macos-section-card">
                          <span className="macos-card-title">Accent &amp; Finish</span>
                          <div className="macos-swatch-row">
                            {ACCENT_PRESETS.map((hex) => (
                              <button
                                key={hex}
                                type="button"
                                aria-label={`Accent ${hex}`}
                                className={`macos-swatch small ${spec.accentHex === hex ? "active" : ""}`}
                                style={{ background: hex }}
                                onClick={() => setSpec((s) => ({ ...s, accentHex: hex }))}
                              />
                            ))}
                          </div>
                          <div className="macos-chip-wrap">
                            <button
                              type="button"
                              className={`macos-mini-chip ${spec.showPaperTab ? "active" : ""}`}
                              onClick={() => setSpec((s) => ({ ...s, showPaperTab: !s.showPaperTab }))}
                            >
                              Paper tab
                            </button>
                            <button
                              type="button"
                              className={`macos-mini-chip ${spec.showMedallion ? "active" : ""}`}
                              onClick={() => setSpec((s) => ({ ...s, showMedallion: !s.showMedallion }))}
                            >
                              Medallion
                            </button>
                            <button
                              type="button"
                              className={`macos-mini-chip ${spec.showVignette ? "active" : ""}`}
                              onClick={() => setSpec((s) => ({ ...s, showVignette: !s.showVignette }))}
                            >
                              Vignette
                            </button>
                            <button
                              type="button"
                              className="macos-mini-chip"
                              onClick={() => setSpec((s) => ({ ...s, offsetX: 0, offsetY: 0, scale: 1 }))}
                            >
                              Reset
                            </button>
                          </div>
                        </div>
                      </div>
                    </div>

                    {/* StudioFooterBar */}
                    <div className="macos-studio-footer">
                      <input
                        type="text"
                        value={studioName}
                        onChange={(e) => setStudioName(e.target.value)}
                        aria-label="Custom icon name"
                        placeholder="Icon name"
                        className="macos-name-input"
                      />
                      <div className="macos-footer-actions">
                        <button
                          type="button"
                          className="macos-glass-btn"
                          onClick={() => saveCustomIconFromStudio(false)}
                        >
                          Save Icon
                        </button>
                        <button
                          type="button"
                          className="macos-glass-btn primary"
                          onClick={() => saveCustomIconFromStudio(true)}
                        >
                          Apply to Folder…
                        </button>
                      </div>
                    </div>
                  </div>
                )}

                {/* --- INLINE: AI GENERATE (exact StudioPageHeader + 3-step StudioStepperBar) --- */}
                {inlineRoute?.type === "aiGenerator" && (
                  <div className="macos-ai">
                    <div
                      className="macos-page-header compact"
                      onPointerDown={startWindowDrag}
                      onPointerMove={moveWindowDrag}
                      onPointerUp={endWindowDrag}
                      onPointerCancel={endWindowDrag}
                    >
                      <div className="macos-page-header-row">
                        <button
                          type="button"
                          className="macos-glass-circle"
                          aria-label="Back"
                          onClick={() => setInlineRoute(null)}
                        >
                          <MacSFIcon name="chevronLeft" size={14} />
                        </button>
                        <span className="macos-header-badge purple">
                          <MacSFIcon name="aiGenerate" size={17} />
                        </span>
                        <div className="macos-header-text">
                          <strong>AI Icon Generator</strong>
                          <span>Describe an icon, refine in Studio, and apply on-device via Apple Image Playground.</span>
                        </div>
                        <span className="macos-pill-tag purple">macOS 26+</span>
                      </div>
                    </div>

                    <div className="macos-stepper">
                      {[
                        [1, "Describe"],
                        [2, "Customize"],
                        [3, "Apply"],
                      ].map(([num, title], idx) => {
                        const n = num as 1 | 2 | 3;
                        const active = aiStep === n;
                        const done = aiStep > n;
                        return (
                          <div key={n} className="macos-step-item">
                            <button
                              type="button"
                              className={`macos-step-pill ${active ? "active" : ""} ${done ? "done" : ""}`}
                              onClick={() => {
                                if (done || (n === 2 && aiResultIcon)) setAiStep(n);
                              }}
                            >
                              <span className="macos-step-dot">
                                {done ? <MacSFIcon name="check" size={10} /> : n}
                              </span>
                              <span>{title}</span>
                            </button>
                            {idx < 2 && <span className={`macos-step-line ${done ? "done" : ""}`} />}
                          </div>
                        );
                      })}
                    </div>

                    {aiStep === 1 && (
                      <div className="macos-ai-body">
                        <div className="macos-section-card">
                          <span className="macos-card-title">Describe your icon</span>
                          <input
                            type="text"
                            value={aiPrompt}
                            onChange={(e) => setAiPrompt(e.target.value)}
                            className="macos-text-input"
                            aria-label="Icon prompt"
                          />
                          <div className="macos-chip-wrap">
                            {AI_PRESETS.map((p) => (
                              <button
                                key={p}
                                type="button"
                                className={`macos-mini-chip ${aiPreset === p ? "active" : ""}`}
                                onClick={() => setAiPreset(p)}
                              >
                                {p}
                              </button>
                            ))}
                          </div>
                        </div>

                        <div className="macos-ai-ideas">
                          {AI_QUICK_IDEAS.map((idea) => (
                            <button
                              key={idea.id}
                              type="button"
                              className={`macos-idea-card ${aiSelectedIdea === idea.id ? "active" : ""}`}
                              onClick={() => {
                                setAiSelectedIdea(idea.id);
                                setAiPrompt(`${idea.title} — ${idea.sub}`);
                              }}
                            >
                              <span className="macos-idea-emoji">{idea.emoji}</span>
                              <strong>{idea.title}</strong>
                              <span>{idea.sub}</span>
                            </button>
                          ))}
                        </div>

                        {aiGenerating && (
                          <div className="macos-ai-generating" role="status" aria-live="polite">
                            <span className="macos-ai-orb" aria-hidden="true" />
                            <span>Crafting icon on-device…</span>
                          </div>
                        )}

                        <div className="macos-ai-footer">
                          <button
                            type="button"
                            className="macos-glass-btn primary"
                            disabled={aiGenerating}
                            onClick={runAIGenerate}
                          >
                            <MacSFIcon name="sparkles" size={12} />
                            {aiGenerating ? "Generating on-device…" : "Generate Icon"}
                          </button>
                        </div>
                      </div>
                    )}

                    {aiStep === 2 && aiResultIcon && (
                      <div className="macos-ai-result macos-view-enter">
                        <div className="macos-ai-result-stage">
                          <div className="macos-canvas-art-pop">
                            {renderIconPreview(aiResultIcon, 160)}
                          </div>
                        </div>
                        <div className="macos-ai-result-info">
                          <span className="macos-pill-tag purple">{aiPreset} · Generated</span>
                          <h3>{aiResultIcon.name}</h3>
                          <p>Saved to your Custom Icons library. Pick a desktop folder to apply.</p>
                          <div className="macos-footer-actions">
                            <button type="button" className="macos-glass-btn" onClick={() => setAiStep(1)}>
                              Regenerate
                            </button>
                            <button
                              type="button"
                              className="macos-glass-btn primary"
                              onClick={() => {
                                applyIconToFolders(aiResultIcon, [selectedDesktopId ?? "projects"]);
                                setAiStep(3);
                              }}
                            >
                              Apply to {folders.find((f) => f.id === (selectedDesktopId ?? "projects"))?.name}
                            </button>
                          </div>
                        </div>
                      </div>
                    )}

                    {aiStep === 3 && aiResultIcon && (
                      <div className="macos-ai-done macos-view-enter">
                        <div className="macos-canvas-art-pop">
                          {renderIconPreview(aiResultIcon, 118)}
                        </div>
                        <h3>Applied on your Desktop</h3>
                        <div className="macos-footer-actions">
                          <button type="button" className="macos-glass-btn" onClick={() => setAiStep(1)}>
                            Create Another
                          </button>
                          <button type="button" className="macos-glass-btn primary" onClick={() => navigateSidebar("myFolders")}>
                            View My Folders
                          </button>
                        </div>
                      </div>
                    )}
                  </div>
                )}

                {/* --- INLINE: PREVIEW & APPLY --- */}
                {inlineRoute?.type === "previewApply" && (
                  <div className="macos-studio">
                    <div
                      className="macos-page-header compact"
                      onPointerDown={startWindowDrag}
                      onPointerMove={moveWindowDrag}
                      onPointerUp={endWindowDrag}
                      onPointerCancel={endWindowDrag}
                    >
                      <div className="macos-page-header-row">
                        <button
                          type="button"
                          className="macos-glass-circle"
                          aria-label="Back"
                          onClick={() => setInlineRoute(null)}
                        >
                          <MacSFIcon name="chevronLeft" size={14} />
                        </button>
                        <span className="macos-header-badge teal">
                          <MacSFIcon name="chooseFolders" size={17} />
                        </span>
                        <div className="macos-header-text">
                          <strong>Preview &amp; Apply</strong>
                          <span>Check Light and Dark contrast, select desktop folders, and apply with automatic backup.</span>
                        </div>
                      </div>
                    </div>

                    <div className="macos-preview-apply">
                      <div className={`macos-canvas backdrop-${previewBackdrop}`}>
                        <div className="macos-backdrop-pills" role="group" aria-label="Preview backdrop">
                          {(["light", "dark", "checker"] as const).map((b) => (
                            <button
                              key={b}
                              type="button"
                              className={previewBackdrop === b ? "active" : undefined}
                              onClick={() => setPreviewBackdrop(b)}
                            >
                              <MacSFIcon name={b === "light" ? "sun" : b === "dark" ? "moon" : "checker"} size={12} />
                            </button>
                          ))}
                        </div>
                        <div style={{ transform: `scale(${previewZoom})`, transition: "transform 0.16s ease" }}>
                          {renderIconPreview(inlineRoute.icon, 168)}
                        </div>
                        <div className="macos-zoom-hud">
                          <button type="button" onClick={() => setPreviewZoom((z) => Math.max(0.7, +(z - 0.15).toFixed(2)))}>−</button>
                          <span>{Math.round(previewZoom * 100)}%</span>
                          <button type="button" onClick={() => setPreviewZoom((z) => Math.min(1.3, +(z + 0.15).toFixed(2)))}>+</button>
                        </div>
                      </div>

                      <div className="macos-apply-side">
                        <div className="macos-section-card">
                          <span className="macos-card-title">Selected Icon</span>
                          <strong>{inlineRoute.icon.name}</strong>
                          <span className="macos-muted-sm">{inlineRoute.icon.category}</span>
                        </div>

                        <div className="macos-section-card">
                          <span className="macos-card-title">Choose Desktop Folders</span>
                          <div className="macos-folder-checks">
                            {folders.map((f) => {
                              const checked = previewTargetIds.includes(f.id);
                              return (
                                <button
                                  key={f.id}
                                  type="button"
                                  className={`macos-check-row ${checked ? "active" : ""}`}
                                  onClick={() =>
                                    setPreviewTargetIds((prev) =>
                                      prev.includes(f.id) ? prev.filter((x) => x !== f.id) : [...prev, f.id],
                                    )
                                  }
                                >
                                  <span className="macos-checkbox">
                                    {checked && <MacSFIcon name="check" size={10} />}
                                  </span>
                                  <span>{f.name}</span>
                                </button>
                              );
                            })}
                          </div>
                        </div>

                        <button
                          type="button"
                          className="macos-glass-btn primary full"
                          disabled={previewTargetIds.length === 0}
                          onClick={() => {
                            applyIconToFolders(inlineRoute.icon, previewTargetIds);
                            setInlineRoute(null);
                            setSection("myFolders");
                          }}
                        >
                          Apply to {previewTargetIds.length} {previewTargetIds.length === 1 ? "Folder" : "Folders"}
                        </button>
                      </div>
                    </div>
                  </div>
                )}

                {/* --- SECTION: BROWSE --- */}
                {inlineRoute === null && section === "browse" && (
                  <div className="macos-scroll-view">
                    <div className="macos-view-head">
                      <h3>Make every folder yours.</h3>
                      <p>Pick an icon, preview Light/Dark contrast, and apply live to your Desktop.</p>
                    </div>

                    {!searchText && categoryFilter === "All" && (
                      <div className="macos-featured-strip">
                        {packs.slice(0, 6).map((pack) => (
                          <button
                            key={pack.id}
                            type="button"
                            className="macos-pack-mini"
                            onClick={() => {
                              setSelectedPackId(pack.id);
                              setSection("iconPacks");
                            }}
                          >
                            <img src={pack.cover} alt={pack.name} loading="lazy" />
                            <span>
                              <strong>{pack.name}</strong>
                              <small>{pack.count} icons</small>
                            </span>
                          </button>
                        ))}
                      </div>
                    )}

                    <div className="macos-filter-row">
                      {categories.map((cat) => (
                        <button
                          key={cat}
                          type="button"
                          className={`macos-pill ${categoryFilter === cat ? "active" : ""}`}
                          onClick={() => setCategoryFilter(cat)}
                        >
                          {cat}
                        </button>
                      ))}
                    </div>

                    {filteredIcons.length === 0 ? (
                      <div className="macos-empty">
                        <p>No matching icons yet.</p>
                        <button type="button" className="macos-glass-btn primary" onClick={openCustomStudio}>
                          Create Custom Icon
                        </button>
                      </div>
                    ) : (
                      <div className="macos-icon-grid">
                        {filteredIcons.map((ic) => {
                          const isFav = favoriteIds.includes(ic.id);
                          return (
                            <div key={ic.id} className="macos-icon-card">
                              <button
                                type="button"
                                className={`macos-fav-btn ${isFav ? "active" : ""}`}
                                aria-label={isFav ? `Unfavourite ${ic.name}` : `Favourite ${ic.name}`}
                                onClick={() => toggleFavorite(ic.id)}
                              >
                                <MacSFIcon name={isFav ? "heartFill" : "favorites"} size={11} />
                              </button>
                              <button
                                type="button"
                                className="macos-icon-card-hit"
                                onClick={() => openPreviewFor(ic)}
                              >
                                {renderIconPreview(ic, 68)}
                                <span className="macos-icon-card-name">{ic.name}</span>
                                <span className="macos-icon-card-cat">{ic.category}</span>
                              </button>
                            </div>
                          );
                        })}
                      </div>
                    )}
                  </div>
                )}

                {/* --- SECTION: MY FOLDERS --- */}
                {inlineRoute === null && section === "myFolders" && (
                  <div className="macos-scroll-view">
                    <div className="macos-view-head">
                      <h3>{appliedCount} customised {appliedCount === 1 ? "folder" : "folders"}</h3>
                      <p>Backups stay local so you can restore the earlier custom icon or macOS default anytime.</p>
                    </div>
                    <div className="macos-folder-list">
                      {folders.map((folder) => (
                        <div key={folder.id} className="macos-folder-row">
                          <div className="macos-folder-row-icon">
                            {folder.applied ? renderIconPreview(folder.applied, 46) : <DefaultMacFolder size={46} />}
                          </div>
                          <div className="macos-folder-row-meta">
                            <div className="macos-folder-row-top">
                              <strong>{folder.name}</strong>
                              <span className={`macos-pill-tag ${folder.applied ? "green" : ""}`}>{folder.status}</span>
                              {folder.previous && <span className="macos-pill-tag">Backup saved</span>}
                            </div>
                            <span className="macos-muted-sm">{folder.path}</span>
                          </div>
                          <div className="macos-folder-row-actions">
                            <button
                              type="button"
                              className="macos-glass-btn"
                              onClick={() => openPreviewFor(folder.applied ?? allPackIcons[0], folder.id)}
                            >
                              Change
                            </button>
                            {folder.applied && (
                              <button
                                type="button"
                                className="macos-glass-btn"
                                onClick={() => restoreFolder(folder.id)}
                              >
                                Restore
                              </button>
                            )}
                          </div>
                        </div>
                      ))}
                    </div>
                  </div>
                )}

                {/* --- SECTION: ICON PACKS --- */}
                {inlineRoute === null && section === "iconPacks" && (
                  <div className="macos-scroll-view">
                    {activePack ? (
                      <>
                        <div className="macos-pack-banner">
                          <img src={activePack.cover} alt={activePack.name} />
                          <div>
                            <h3>{activePack.name}</h3>
                            <p>{activePack.description}</p>
                            <span className="macos-pill-tag green">{activePack.count} icons · Included</span>
                          </div>
                        </div>
                        <div className="macos-icon-grid">
                          {activePack.icons.map((ic) => {
                            const appIcon: AppIcon = {
                              id: ic.id,
                              name: ic.name,
                              category: activePack.name,
                              kind: "image",
                              src: ic.src,
                            };
                            return (
                              <div key={ic.id} className="macos-icon-card">
                                <button
                                  type="button"
                                  className="macos-icon-card-hit"
                                  onClick={() => openPreviewFor(appIcon)}
                                >
                                  {renderIconPreview(appIcon, 68)}
                                  <span className="macos-icon-card-name">{ic.name}</span>
                                  <span className="macos-icon-card-cat">{activePack.name}</span>
                                </button>
                              </div>
                            );
                          })}
                        </div>
                      </>
                    ) : (
                      <div className="macos-packs-grid">
                        {packs.map((pack) => (
                          <button
                            key={pack.id}
                            type="button"
                            className="macos-pack-tile"
                            onClick={() => setSelectedPackId(pack.id)}
                          >
                            <img src={pack.cover} alt={pack.name} loading="lazy" />
                            <div>
                              <strong>{pack.name}</strong>
                              <small>{pack.count} icons</small>
                            </div>
                          </button>
                        ))}
                      </div>
                    )}
                  </div>
                )}

                {/* --- SECTION: CUSTOM ICONS --- */}
                {inlineRoute === null && section === "customIcons" && (
                  <div className="macos-scroll-view">
                    {customIcons.length === 0 ? (
                      <div className="macos-empty">
                        <p>No custom icons saved yet.</p>
                        <button type="button" className="macos-glass-btn primary" onClick={openCustomStudio}>
                          Create Custom Icon
                        </button>
                      </div>
                    ) : (
                      <div className="macos-icon-grid">
                        {customIcons.map((ic) => (
                          <div key={ic.id} className="macos-icon-card">
                            <button
                              type="button"
                              className="macos-icon-card-hit"
                              onClick={() => openPreviewFor(ic)}
                            >
                              {renderIconPreview(ic, 68)}
                              <span className="macos-icon-card-name">{ic.name}</span>
                              <span className="macos-icon-card-cat">Custom</span>
                            </button>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                )}

                {/* --- SECTION: FAVOURITES --- */}
                {inlineRoute === null && section === "favorites" && (
                  <div className="macos-scroll-view">
                    {favoriteIcons.length === 0 ? (
                      <div className="macos-empty">
                        <p>Click the heart icon in Browse to pin favourites here.</p>
                      </div>
                    ) : (
                      <div className="macos-icon-grid">
                        {favoriteIcons.map((ic) => (
                          <div key={ic.id} className="macos-icon-card">
                            <button
                              type="button"
                              className="macos-fav-btn active"
                              onClick={() => toggleFavorite(ic.id)}
                              aria-label={`Unfavourite ${ic.name}`}
                            >
                              <MacSFIcon name="heartFill" size={11} />
                            </button>
                            <button
                              type="button"
                              className="macos-icon-card-hit"
                              onClick={() => openPreviewFor(ic)}
                            >
                              {renderIconPreview(ic, 68)}
                              <span className="macos-icon-card-name">{ic.name}</span>
                              <span className="macos-icon-card-cat">{ic.category}</span>
                            </button>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                )}

                {/* --- SECTION: RECENTLY USED --- */}
                {inlineRoute === null && section === "recentlyUsed" && (
                  <div className="macos-scroll-view">
                    {recentIcons.length === 0 ? (
                      <div className="macos-empty">
                        <p>Icons you apply appear here automatically.</p>
                      </div>
                    ) : (
                      <div className="macos-icon-grid">
                        {recentIcons.map((ic) => (
                          <div key={ic.id} className="macos-icon-card">
                            <button
                              type="button"
                              className="macos-icon-card-hit"
                              onClick={() => openPreviewFor(ic)}
                            >
                              {renderIconPreview(ic, 68)}
                              <span className="macos-icon-card-name">{ic.name}</span>
                              <span className="macos-icon-card-cat">{ic.category}</span>
                            </button>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                )}

                {/* --- SECTION: SETTINGS --- */}
                {inlineRoute === null && section === "settings" && (
                  <div className="macos-scroll-view">
                    <div className="macos-section-card">
                      <span className="macos-card-title">Appearance</span>
                      <div className="macos-theme-cards">
                        {(["light", "dark"] as const).map((mode) => (
                          <button
                            key={mode}
                            type="button"
                            className={`macos-theme-card ${appearance === mode ? "active" : ""}`}
                            onClick={() => {
                              setAppearance(mode);
                              setStudioBackdrop(mode);
                              setPreviewBackdrop(mode);
                            }}
                          >
                            <span className={`macos-theme-swatch ${mode}`} />
                            <strong>{mode === "light" ? "Light" : "Dark"}</strong>
                          </button>
                        ))}
                      </div>
                    </div>

                    <div className="macos-section-card">
                      <div className="macos-card-head">
                        <span className="macos-card-title">Local Backups</span>
                        <button type="button" className="macos-glass-btn danger" onClick={restoreAllFolders}>
                          Restore All
                        </button>
                      </div>
                      <span className="macos-muted-sm">
                        ~/Library/Application Support/FolderMint/ · Zero tracking
                      </span>
                    </div>
                  </div>
                )}

                {/* --- SECTION: ABOUT --- */}
                {inlineRoute === null && section === "about" && (
                  <div className="macos-about">
                    <img
                      src="/images/foldermint-icon.webp"
                      alt="FolderMint app icon"
                      width={82}
                      height={82}
                    />
                    <h3>FolderMint</h3>
                    <p>Make every folder yours.</p>
                    <div className="macos-chip-wrap" style={{ justifyContent: "center" }}>
                      <span className="macos-pill-tag green">Version {version}</span>
                      <span className="macos-pill-tag">{packs.length} Packs</span>
                      <span className="macos-pill-tag">{allPackIcons.length} Icons</span>
                      <span className="macos-pill-tag">MIT Open Source</span>
                    </div>
                  </div>
                )}
              </div>

              {/* Liquid Glass Toast */}
              {toast && (
                <div className="macos-toast" role="status" aria-live="polite">
                  <span className="macos-toast-check">
                    <MacSFIcon name="check" size={12} />
                  </span>
                  <span>{toast}</span>
                </div>
              )}
            </div>
          </div>
        )}
      </div>

      {/* macOS Dock with authentic Finder + FolderMint + SF squircles */}
      <div className="macos-dock-wrap">
        <div className="macos-dock" aria-label="macOS Dock">
          <button
            type="button"
            className="macos-dock-item"
            title="Desktop Folders"
            onClick={() => navigateSidebar("myFolders")}
          >
            <FinderDockIcon size={38} />
          </button>
          <button
            type="button"
            className="macos-dock-item running"
            title="FolderMint"
            onClick={() => setIsMinimized(false)}
          >
            <img src="/images/foldermint-icon.webp" alt="FolderMint" width={38} height={38} />
          </button>
          <button
            type="button"
            className="macos-dock-item"
            title="Icon Packs"
            onClick={() => navigateSidebar("iconPacks")}
          >
            <span className="macos-dock-glyph indigo">
              <MacSFIcon name="iconPacks" size={19} strokeWidth={1.85} />
            </span>
          </button>
          <button
            type="button"
            className="macos-dock-item"
            title="Custom Icon Studio"
            onClick={openCustomStudio}
          >
            <span className="macos-dock-glyph teal">
              <MacSFIcon name="createCustom" size={19} strokeWidth={1.85} />
            </span>
          </button>
          <button
            type="button"
            className="macos-dock-item"
            title="AI Generate"
            onClick={openAIGenerate}
          >
            <span className="macos-dock-glyph purple">
              <MacSFIcon name="aiGenerate" size={19} />
            </span>
          </button>
          <span className="macos-dock-sep" aria-hidden="true" />
          <button
            type="button"
            className="macos-dock-item"
            title="Settings"
            onClick={() => navigateSidebar("settings")}
          >
            <span className="macos-dock-glyph slate">
              <MacSFIcon name="settings" size={19} strokeWidth={1.85} />
            </span>
          </button>
        </div>
      </div>
    </div>
  );
}
