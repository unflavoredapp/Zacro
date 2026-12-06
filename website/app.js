const USER = "unflavoredapp";
const TEXT_EXT =
  /\.(md|txt|json|js|ts|tsx|jsx|css|html|htm|xml|yml|yaml|toml|ini|cfg|cs|gd|py|sh|rs|go|swift|java|c|h|cpp|hpp|m|mm|plist|podspec|sql|gitignore|dockerignore|editorconfig|control)$/i;
const TEXT_NAMES = new Set([
  "readme",
  "license",
  "dockerfile",
  "makefile",
  "gemfile",
  "procfile",
]);

const state = {
  repos: [],
  activeRepo: null,
  treeRoot: null,
  selectedPath: null,
};

const el = {
  status: document.getElementById("status-line"),
  repoNav: document.getElementById("repo-nav"),
  repoFilter: document.getElementById("repo-filter"),
  tree: document.getElementById("tree"),
  treeEmpty: document.getElementById("tree-empty"),
  treeTitle: document.getElementById("tree-title"),
  crumb: document.getElementById("crumb"),
  expandAll: document.getElementById("expand-all"),
  collapseAll: document.getElementById("collapse-all"),
  openGithub: document.getElementById("open-github"),
  previewTitle: document.getElementById("preview-title"),
  previewPath: document.getElementById("preview-path"),
  previewBody: document.getElementById("preview-body"),
};

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function formatBytes(size) {
  if (size == null) return "";
  if (size < 1024) return `${size} B`;
  if (size < 1024 * 1024) return `${(size / 1024).toFixed(1)} KB`;
  return `${(size / (1024 * 1024)).toFixed(1)} MB`;
}

function setStatus(text) {
  el.status.textContent = text;
}

async function loadRepos() {
  try {
    const res = await fetch(
      `https://api.github.com/users/${USER}/repos?sort=updated&per_page=100`,
      { headers: { Accept: "application/vnd.github+json" } }
    );
    if (!res.ok) throw new Error(`repos ${res.status}`);
    const data = await res.json();
    setStatus("Live from GitHub API");
    return data.filter((r) => !r.fork);
  } catch {
    const local = await fetch("./assets/repos.json").then((r) => r.json());
    setStatus("Sample snapshot (API unavailable)");
    return local;
  }
}

function buildHierarchy(flat) {
  const root = { name: "", path: "", type: "tree", children: new Map() };

  for (const entry of flat) {
    const parts = entry.path.split("/");
    let node = root;
    parts.forEach((part, index) => {
      const path = parts.slice(0, index + 1).join("/");
      const isLeaf = index === parts.length - 1;
      if (!node.children.has(part)) {
        node.children.set(part, {
          name: part,
          path,
          type: isLeaf ? entry.type : "tree",
          size: isLeaf ? entry.size : undefined,
          children: new Map(),
        });
      }
      const child = node.children.get(part);
      if (isLeaf) {
        child.type = entry.type;
        child.size = entry.size;
      }
      node = child;
    });
  }

  return root;
}

function sortChildren(map) {
  return [...map.values()].sort((a, b) => {
    if (a.type !== b.type) return a.type === "tree" ? -1 : 1;
    return a.name.localeCompare(b.name);
  });
}

async function loadTree(repoName) {
  const branch = "main";
  try {
    const res = await fetch(
      `https://api.github.com/repos/${USER}/${repoName}/git/trees/${branch}?recursive=1`,
      { headers: { Accept: "application/vnd.github+json" } }
    );
    if (!res.ok) throw new Error(`tree ${res.status}`);
    const data = await res.json();
    if (data.truncated) setStatus(`Live tree · truncated for ${repoName}`);
    else setStatus(`Live tree · ${repoName}`);
    return buildHierarchy(data.tree || []);
  } catch (err) {
    if (repoName === "Zacro") {
      const local = await fetch("./assets/tree-zacro.json").then((r) => r.json());
      setStatus(`Snapshot tree · ${repoName}`);
      return buildHierarchy(local.tree || []);
    }
    throw err;
  }
}

function renderRepos(repos) {
  el.repoNav.innerHTML = "";
  if (!repos.length) {
    el.repoNav.innerHTML = `<p class="tree-empty">No repositories matched.</p>`;
    return;
  }

  const frag = document.createDocumentFragment();
  for (const repo of repos) {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = `repo-item${state.activeRepo?.name === repo.name ? " is-active" : ""}`;
    btn.innerHTML = `
      <span class="repo-item__name">${escapeHtml(repo.name)}</span>
      <span class="repo-item__meta">${escapeHtml(repo.language || "—")} · ★ ${
      repo.stargazers_count ?? 0
    }</span>
    `;
    btn.addEventListener("click", () => selectRepo(repo));
    frag.appendChild(btn);
  }
  el.repoNav.appendChild(frag);
}

function renderTreeNode(node, depth = 0, expanded = depth < 1) {
  if (!node.name && node.children) {
    const wrap = document.createDocumentFragment();
    for (const child of sortChildren(node.children)) {
      wrap.appendChild(renderTreeNode(child, 0, false));
    }
    return wrap;
  }

  const item = document.createElement("div");
  item.className = "tree-node";
  item.style.setProperty("--depth", String(depth));
  item.dataset.path = node.path;
  item.dataset.kind = node.type;

  const row = document.createElement("button");
  row.type = "button";
  row.className = "tree-row";
  row.dataset.kind = node.type;
  row.setAttribute("role", "treeitem");
  row.setAttribute("aria-expanded", node.type === "tree" ? String(expanded) : "false");
  if (node.type !== "tree") row.setAttribute("aria-selected", "false");

  const isDir = node.type === "tree";
  row.innerHTML = `
    <span class="tree-twist" aria-hidden="true">${isDir ? (expanded ? "▾" : "▸") : "·"}</span>
    <span class="tree-icon" aria-hidden="true">${isDir ? "▣" : "▤"}</span>
    <span class="tree-name">${escapeHtml(node.name)}</span>
    ${
      !isDir && node.size != null
        ? `<span class="tree-size">${escapeHtml(formatBytes(node.size))}</span>`
        : ""
    }
  `;

  item.appendChild(row);

  if (isDir) {
    const kids = document.createElement("div");
    kids.className = "tree-children";
    kids.setAttribute("role", "group");
    kids.hidden = !expanded;
    for (const child of sortChildren(node.children)) {
      kids.appendChild(renderTreeNode(child, depth + 1, false));
    }
    item.appendChild(kids);

    row.addEventListener("click", () => {
      const open = kids.hidden;
      kids.hidden = !open;
      row.setAttribute("aria-expanded", String(open));
      row.querySelector(".tree-twist").textContent = open ? "▾" : "▸";
      el.crumb.textContent = node.path || "/";
    });
  } else {
    row.addEventListener("click", () => selectFile(node, row));
  }

  return item;
}

function setTreeExpanded(expand) {
  el.tree.querySelectorAll(".tree-children").forEach((group) => {
    group.hidden = !expand;
  });
  el.tree.querySelectorAll('.tree-row[data-kind="tree"]').forEach((row) => {
    row.setAttribute("aria-expanded", String(expand));
    const twist = row.querySelector(".tree-twist");
    if (twist) twist.textContent = expand ? "▾" : "▸";
  });
}

async function selectRepo(repo) {
  state.activeRepo = repo;
  state.selectedPath = null;
  renderRepos(
    state.repos.filter((r) =>
      !el.repoFilter.value
        ? true
        : `${r.name} ${r.description || ""} ${r.language || ""}`
            .toLowerCase()
            .includes(el.repoFilter.value.trim().toLowerCase())
    )
  );

  el.treeTitle.textContent = repo.name;
  el.crumb.textContent = `${USER}/${repo.name}`;
  el.tree.innerHTML = `<p class="tree-empty">Loading folder hierarchy…</p>`;
  el.treeEmpty.hidden = true;
  el.expandAll.disabled = true;
  el.collapseAll.disabled = true;
  el.openGithub.hidden = false;
  el.openGithub.href = repo.html_url || `https://github.com/${USER}/${repo.name}`;
  el.previewTitle.textContent = "Preview";
  el.previewPath.textContent = "No file selected";
  el.previewBody.innerHTML = "<code>Select a file in the tree.</code>";

  try {
    const root = await loadTree(repo.name);
    state.treeRoot = root;
    el.tree.innerHTML = "";
    el.tree.appendChild(renderTreeNode(root));
    // Open top-level folders one level for orientation
    el.tree.querySelectorAll(":scope > .tree-node > .tree-children").forEach((g) => {
      g.hidden = false;
    });
    el.tree.querySelectorAll(":scope > .tree-node > .tree-row").forEach((row) => {
      if (row.dataset.kind === "tree") {
        row.setAttribute("aria-expanded", "true");
        const twist = row.querySelector(".tree-twist");
        if (twist) twist.textContent = "▾";
      }
    });
    el.expandAll.disabled = false;
    el.collapseAll.disabled = false;
  } catch (err) {
    el.tree.innerHTML = "";
    el.treeEmpty.hidden = false;
    el.treeEmpty.textContent = `Could not load hierarchy for ${repo.name}.`;
    setStatus(`Tree failed · ${repo.name}`);
  }
}

function isProbablyText(path) {
  const base = path.split("/").pop() || "";
  if (TEXT_EXT.test(base)) return true;
  if (TEXT_NAMES.has(base.toLowerCase())) return true;
  if (base.startsWith(".") && !base.includes(".", 1)) return true;
  return false;
}

async function selectFile(node, row) {
  state.selectedPath = node.path;
  el.tree.querySelectorAll(".tree-row.is-selected").forEach((r) => {
    r.classList.remove("is-selected");
    r.setAttribute("aria-selected", "false");
  });
  row.classList.add("is-selected");
  row.setAttribute("aria-selected", "true");

  el.crumb.textContent = node.path;
  el.previewTitle.textContent = node.name;
  el.previewPath.textContent = node.path;
  el.previewBody.innerHTML = "<code>Loading…</code>";
  el.previewBody.closest(".pane")?.scrollIntoView({ block: "nearest", behavior: "smooth" });

  const rawUrl = `https://raw.githubusercontent.com/${USER}/${state.activeRepo.name}/main/${node.path}`;
  const githubUrl = `https://github.com/${USER}/${state.activeRepo.name}/blob/main/${node.path}`;

  if (!isProbablyText(node.path) || (node.size != null && node.size > 400_000)) {
    el.previewBody.innerHTML = `<code>Binary or large file.\n<a href="${escapeHtml(
      githubUrl
    )}" target="_blank" rel="noopener noreferrer">Open on GitHub ↗</a></code>`;
    return;
  }

  try {
    const res = await fetch(rawUrl);
    if (!res.ok) throw new Error(String(res.status));
    const text = await res.text();
    el.previewBody.innerHTML = `<code>${escapeHtml(text)}</code>`;
  } catch {
    el.previewBody.innerHTML = `<code>Preview unavailable.\n<a href="${escapeHtml(
      githubUrl
    )}" target="_blank" rel="noopener noreferrer">Open on GitHub ↗</a></code>`;
  }
}

function initFilter() {
  el.repoFilter.addEventListener("input", () => {
    const q = el.repoFilter.value.trim().toLowerCase();
    const filtered = !q
      ? state.repos
      : state.repos.filter((r) =>
          `${r.name} ${r.description || ""} ${r.language || ""}`.toLowerCase().includes(q)
        );
    renderRepos(filtered);
  });
}

async function main() {
  initFilter();
  el.expandAll.addEventListener("click", () => setTreeExpanded(true));
  el.collapseAll.addEventListener("click", () => setTreeExpanded(false));

  state.repos = await loadRepos();
  renderRepos(state.repos);

  const preferred =
    state.repos.find((r) => r.name === "Zacro") || state.repos[0] || null;
  if (preferred) await selectRepo(preferred);
}

main();
