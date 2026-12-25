(() => {
  "use strict";

  const announcer = document.getElementById("live-announcer");
  const announce = (msg) => {
    if (!announcer) return;
    announcer.textContent = "";
    window.setTimeout(() => { announcer.textContent = msg; }, 20);
  };

  // Theme toggle (persisted in localStorage, respects prefers-color-scheme)
  const root = document.documentElement;
  const themeBtn = document.getElementById("theme-toggle");
  const themeIcon = document.getElementById("theme-icon");
  const applyTheme = (theme) => {
    root.setAttribute("data-theme", theme);
    if (themeBtn && themeIcon) {
      const next = theme === "dark" ? "light" : "dark";
      themeIcon.textContent = theme === "dark" ? "☀" : "☾";
      themeBtn.setAttribute("aria-label", `Switch to ${next} theme`);
    }
  };
  const savedTheme = (() => {
    try { return window.localStorage.getItem("helixrt-theme"); } catch { return null; }
  })();
  const initialTheme = savedTheme || (window.matchMedia("(prefers-color-scheme: light)").matches ? "light" : "dark");
  applyTheme(initialTheme);
  if (themeBtn) {
    themeBtn.addEventListener("click", () => {
      const next = root.getAttribute("data-theme") === "dark" ? "light" : "dark";
      applyTheme(next);
      try { window.localStorage.setItem("helixrt-theme", next); } catch { /* ignore */ }
      announce(`Switched to ${next} theme.`);
    });
  }

  // Accessible WAI-ARIA tab groups (click + Left/Right/Home/End)
  const activateTab = (group, tab) => {
    const tabs = Array.from(group.querySelectorAll('[role="tab"]'));
    for (const t of tabs) {
      const selected = t === tab;
      t.setAttribute("aria-selected", selected ? "true" : "false");
      t.tabIndex = selected ? 0 : -1;
      const panel = document.getElementById(t.getAttribute("aria-controls") || "");
      if (panel) panel.hidden = !selected;
    }
  };

  for (const group of document.querySelectorAll('[role="tablist"]')) {
    const tabs = Array.from(group.querySelectorAll('[role="tab"]'));
    for (const tab of tabs) {
      tab.addEventListener("click", () => activateTab(group, tab));
      tab.addEventListener("keydown", (ev) => {
        const idx = tabs.indexOf(tab);
        let targetIdx = null;
        if (ev.key === "ArrowRight") targetIdx = (idx + 1) % tabs.length;
        else if (ev.key === "ArrowLeft") targetIdx = (idx - 1 + tabs.length) % tabs.length;
        else if (ev.key === "Home") targetIdx = 0;
        else if (ev.key === "End") targetIdx = tabs.length - 1;
        if (targetIdx !== null) {
          ev.preventDefault();
          activateTab(group, tabs[targetIdx]);
          tabs[targetIdx].focus();
        }
      });
    }
  }

  // Auto-detect OS for Download card
  const detectedLabel = document.getElementById("detected-os");
  const ua = `${navigator.userAgent} ${navigator.platform || ""}`.toLowerCase();
  let detected = "linux";
  let prettyOs = "Linux detected";
  if (ua.includes("win")) {
    detected = "windows";
    prettyOs = "Windows detected";
  } else if (ua.includes("mac")) {
    detected = "macos";
    prettyOs = "macOS detected";
  } else if (ua.includes("linux")) {
    detected = "linux";
    prettyOs = ua.includes("aarch64") || ua.includes("arm64") ? "Linux ARM64" : "Linux x86_64";
  }
  if (detectedLabel) detectedLabel.textContent = prettyOs;
  const dlGroup = document.querySelector('[data-tabgroup="dl"]');
  const initialTab = dlGroup ? dlGroup.querySelector(`[data-os="${detected}"]`) : null;
  if (dlGroup && initialTab) activateTab(dlGroup, initialTab);

  // Copy-to-clipboard buttons
  for (const btn of document.querySelectorAll(".copy-btn")) {
    btn.addEventListener("click", async () => {
      const target = document.getElementById(btn.getAttribute("data-copy-target") || "");
      if (!target) return;
      const text = target.textContent ? target.textContent.trim() : "";
      try {
        if (navigator.clipboard && navigator.clipboard.writeText) {
          await navigator.clipboard.writeText(text);
        } else {
          const ta = document.createElement("textarea");
          ta.value = text;
          ta.className = "sr-only";
          document.body.appendChild(ta);
          ta.select();
          document.execCommand("copy");
          document.body.removeChild(ta);
        }
        const orig = btn.textContent;
        btn.textContent = "Copied!";
        btn.classList.add("copied");
        announce("Copied to clipboard.");
        window.setTimeout(() => {
          btn.textContent = orig;
          btn.classList.remove("copied");
        }, 1800);
      } catch {
        announce("Could not copy automatically. Select the command text manually.");
      }
    });
  }

  const formatBytes = (bytes) => {
    if (!Number.isFinite(bytes) || bytes <= 0) return null;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(0)} KiB`;
    return `${(bytes / (1024 * 1024)).toFixed(2)} MiB`;
  };

  const isPublishedArtifact = (artifact) =>
    Boolean(artifact && artifact.url && /^[0-9a-f]{64}$/i.test(artifact.sha256 || ""));

  const setLink = (id, artifact, fallbackLabel) => {
    const el = document.getElementById(id);
    if (!el || !artifact) return;
    if (!isPublishedArtifact(artifact)) {
      el.removeAttribute("href");
      el.setAttribute("aria-disabled", "true");
      el.classList.add("is-unavailable");
      el.textContent = fallbackLabel ? `${fallbackLabel} (coming soon)` : "Coming soon";
      return;
    }
    el.href = artifact.url;
    el.removeAttribute("aria-disabled");
    el.classList.remove("is-unavailable");
    if (fallbackLabel) {
      const size = formatBytes(artifact.size_bytes);
      el.textContent = size ? `${fallbackLabel} — ${size}` : fallbackLabel;
    }
  };

  const findArtifact = (manifest, platform, kind) => {
    const entry = manifest?.platforms?.[platform];
    if (!entry || !Array.isArray(entry.artifacts)) return null;
    return entry.artifacts.find((a) => a.kind === kind) || entry.artifacts[0] || null;
  };

  // Hydrate release badge, download links, and container tags from ./releases/latest.json
  fetch("./releases/latest.json")
    .then((r) => (r.ok ? r.json() : null))
    .then((rel) => {
      if (!rel || rel.schema_version !== "helixrt.public.releases/v1") return;
      const badge = document.getElementById("release-badge");
      if (badge && rel.tag) badge.textContent = `Release ${rel.tag} · Ed25519 Signed`;
      const allLink = document.getElementById("all-releases-link");
      if (allLink && rel.release_url) allLink.href = rel.release_url;
      const pubkey = document.getElementById("pubkey-hex");
      if (pubkey && rel.manifest_pubkey_ed25519_hex) pubkey.textContent = rel.manifest_pubkey_ed25519_hex;

      setLink("dl-linux-deb", findArtifact(rel, "linux-x86_64", "deb"), "Download .deb (x86_64)");
      setLink("dl-linux-portable", findArtifact(rel, "linux-x86_64", "portable"), "Portable .tar.gz");
      setLink("dl-linux-arm64", findArtifact(rel, "linux-arm64", "deb"), "ARM64 .deb");
      setLink("dl-win-msi", findArtifact(rel, "windows-x86_64", "msi"), "Download Windows Installer (.msi)");
      setLink("dl-win-zip", findArtifact(rel, "windows-x86_64", "zip"), "Portable .zip");
      setLink("dl-mac-arm64", findArtifact(rel, "macos-arm64", "dmg"), "Download Apple Silicon (.dmg)");
      setLink("dl-mac-x86", findArtifact(rel, "macos-x86_64", "dmg"), "Intel Mac (.dmg)");
      setLink("dl-mac-tar", findArtifact(rel, "macos-arm64", "portable"), "Portable .tar.gz");

      const slsa = document.getElementById("cmd-verify-slsa");
      if (slsa && rel.checksums_url) {
        slsa.textContent = `curl -fsSLO ${rel.checksums_url}`;
      }
    })
    .catch(() => { /* keep static fallback */ });

  // Hydrate MicroVM Image Catalog safely via textContent (zero innerHTML)
  const catalogEl = document.getElementById("image-catalog");
  if (catalogEl) {
    fetch("./config/images-catalog.json")
      .then((r) => (r.ok ? r.json() : null))
      .then((cat) => {
        if (!cat || !Array.isArray(cat.images) || cat.images.length === 0) return;
        catalogEl.textContent = "";
        for (const img of cat.images) {
          const card = document.createElement("article");
          card.className = "card catalog-card";

          const top = document.createElement("div");
          const badge = document.createElement("span");
          badge.className = "badge";
          badge.textContent = img.id === cat.default_image_id ? `${img.course || "CORE"} · DEFAULT` : (img.course || img.arch || "IMAGE");
          top.appendChild(badge);
          card.appendChild(top);

          const title = document.createElement("h3");
          title.textContent = img.name || img.id;
          card.appendChild(title);

          const desc = document.createElement("p");
          desc.textContent = img.description || "";
          card.appendChild(desc);

          const meta = document.createElement("div");
          meta.className = "catalog-meta";
          const chips = [
            img.arch || "x86_64",
            `${img.vcpus || 2} vCPU`,
            `${img.ram_mib || 512} MiB RAM`,
            img.network_mode || "deny",
          ];
          const initSize = formatBytes(img.initramfs?.size_bytes);
          if (initSize) chips.push(initSize);
          for (const c of chips) {
            const chip = document.createElement("span");
            chip.className = "catalog-chip";
            chip.textContent = c;
            meta.appendChild(chip);
          }
          card.appendChild(meta);

          const sha = img.initramfs?.sha256;
          if (sha) {
            const p = document.createElement("p");
            p.className = "hint";
            p.textContent = `SHA-256: ${sha.slice(0, 16)}…${sha.slice(-8)}`;
            card.appendChild(p);
          }
          catalogEl.appendChild(card);
        }
      })
      .catch(() => { /* keep fallback note */ });
  }
})();
