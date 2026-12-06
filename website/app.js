const USER = "unflavoredapp";
const LANG_COLORS = {
  C: "#555555",
  "C++": "#f34b7d",
  "C#": "#178600",
  JavaScript: "#f1e05a",
  Swift: "#f05138",
  Pawn: "#dbb284",
  PHP: "#4f5d95",
  Python: "#3572a5",
  TypeScript: "#3178c6",
  Go: "#00add8",
  Rust: "#dea584",
  Shell: "#89e051",
};

const FALLBACK_PROFILE = {
  public_repos: 18,
  followers: 2,
};

function formatDate(iso) {
  try {
    return new Intl.DateTimeFormat("en-US", {
      month: "short",
      day: "numeric",
      year: "numeric",
      timeZone: "America/New_York",
    }).format(new Date(iso));
  } catch {
    return iso?.slice?.(0, 10) ?? "";
  }
}

async function loadRepos() {
  const status = document.getElementById("repos-status");
  try {
    const res = await fetch(
      `https://api.github.com/users/${USER}/repos?sort=updated&per_page=100`,
      { headers: { Accept: "application/vnd.github+json" } }
    );
    if (!res.ok) throw new Error(`GitHub API ${res.status}`);
    const data = await res.json();
    status.textContent = "Live from GitHub API";
    return data.filter((r) => !r.fork);
  } catch {
    const local = await fetch("./assets/repos.json").then((r) => r.json());
    status.textContent = "Showing sample snapshot (API unavailable)";
    return local;
  }
}

async function loadProfile() {
  try {
    const res = await fetch(`https://api.github.com/users/${USER}`, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!res.ok) throw new Error("profile");
    return await res.json();
  } catch {
    return FALLBACK_PROFILE;
  }
}

function renderRepos(repos) {
  const list = document.getElementById("repo-list");
  list.innerHTML = "";

  if (!repos.length) {
    list.innerHTML = `<div class="repo-row is-visible" role="listitem"><div><p class="repo-row__desc">No repositories matched.</p></div></div>`;
    return;
  }

  const frag = document.createDocumentFragment();
  repos.forEach((repo, index) => {
    const a = document.createElement("a");
    a.className = "repo-row";
    a.href = repo.html_url;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
    a.setAttribute("role", "listitem");
    a.style.transitionDelay = `${Math.min(index, 12) * 40}ms`;

    const lang = repo.language || "—";
    const color = LANG_COLORS[repo.language] || "var(--accent)";

    a.innerHTML = `
      <div>
        <div class="repo-row__name">${escapeHtml(repo.name)}</div>
        <p class="repo-row__desc">${escapeHtml(repo.description || "No description yet.")}</p>
      </div>
      <div class="repo-row__meta">
        <span><i class="lang-dot" style="background:${color}"></i>${escapeHtml(lang)}</span>
        <span>★ ${repo.stargazers_count ?? 0}</span>
        <span>Updated ${formatDate(repo.updated_at)}</span>
      </div>
      <span class="repo-row__arrow" aria-hidden="true">↗</span>
    `;
    frag.appendChild(a);
  });
  list.appendChild(frag);
  observeRows();
}

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function observeRows() {
  const rows = document.querySelectorAll(".repo-row:not(.is-visible)");
  if (!rows.length) return;
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
    rows.forEach((row) => row.classList.add("is-visible"));
    return;
  }
  const io = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add("is-visible");
          io.unobserve(entry.target);
        }
      });
    },
    { threshold: 0.12, rootMargin: "0px 0px -40px 0px" }
  );
  rows.forEach((row) => io.observe(row));
}

function initFilter(allRepos) {
  const input = document.getElementById("repo-filter");
  input.addEventListener("input", () => {
    const q = input.value.trim().toLowerCase();
    const filtered = !q
      ? allRepos
      : allRepos.filter((r) => {
          const hay = `${r.name} ${r.description || ""} ${r.language || ""}`.toLowerCase();
          return hay.includes(q);
        });
    renderRepos(filtered);
  });
}

function initConstellation() {
  const canvas = document.getElementById("constellation");
  if (!canvas) return;
  const ctx = canvas.getContext("2d");
  const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  let width = 0;
  let height = 0;
  let points = [];
  let raf = 0;
  let t = 0;

  function resize() {
    const parent = canvas.parentElement;
    width = parent.clientWidth;
    height = parent.clientHeight;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.floor(width * dpr);
    canvas.height = Math.floor(height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const count = Math.floor((width * height) / 18000);
    points = Array.from({ length: Math.max(18, count) }, () => ({
      x: Math.random() * width,
      y: Math.random() * height,
      r: 1 + Math.random() * 1.8,
      vx: (Math.random() - 0.5) * 0.25,
      vy: (Math.random() - 0.5) * 0.25,
    }));
  }

  function draw() {
    t += 0.004;
    ctx.clearRect(0, 0, width, height);

    for (const p of points) {
      if (!reduced) {
        p.x += p.vx;
        p.y += p.vy;
        if (p.x < 0 || p.x > width) p.vx *= -1;
        if (p.y < 0 || p.y > height) p.vy *= -1;
      }
    }

    for (let i = 0; i < points.length; i++) {
      for (let j = i + 1; j < points.length; j++) {
        const a = points[i];
        const b = points[j];
        const dx = a.x - b.x;
        const dy = a.y - b.y;
        const dist = Math.hypot(dx, dy);
        if (dist < 120) {
          const alpha = (1 - dist / 120) * 0.28;
          ctx.strokeStyle = `rgba(14, 22, 32, ${alpha})`;
          ctx.beginPath();
          ctx.moveTo(a.x, a.y);
          ctx.lineTo(b.x, b.y);
          ctx.stroke();
        }
      }
    }

    for (const p of points) {
      const pulse = reduced ? 1 : 0.65 + Math.sin(t * 4 + p.x) * 0.35;
      ctx.fillStyle = `rgba(0, 143, 120, ${0.35 + pulse * 0.35})`;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.r * pulse, 0, Math.PI * 2);
      ctx.fill();
    }

    if (!reduced) raf = requestAnimationFrame(draw);
  }

  resize();
  draw();
  window.addEventListener("resize", () => {
    cancelAnimationFrame(raf);
    resize();
    draw();
  });
}

async function main() {
  initConstellation();
  const [profile, repos] = await Promise.all([loadProfile(), loadRepos()]);
  document.getElementById("stat-repos").textContent = String(
    profile.public_repos ?? repos.length
  );
  document.getElementById("stat-followers").textContent = String(
    profile.followers ?? FALLBACK_PROFILE.followers
  );
  const sorted = [...repos].sort(
    (a, b) => new Date(b.updated_at) - new Date(a.updated_at)
  );
  renderRepos(sorted);
  initFilter(sorted);
}

main();
