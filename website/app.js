const USER = "unflavoredapp";
const TEXT_EXT =
  /\.(md|txt|json|js|ts|tsx|jsx|css|html|htm|xml|yml|yaml|toml|ini|cfg|cs|gd|py|sh|rs|go|swift|java|c|h|cpp|hpp|m|mm|plist|podspec|sql|gitignore|dockerignore|editorconfig|control)$/i;

const state = {
  repos: [],
  repo: null,
  root: null,
  filter: "",
};

const el = {
  status: document.getElementById("status-line"),
  repoSelect: document.getElementById("repo-select"),
  path: document.getElementById("path-crumb"),
  outlineTree: document.getElementById("outline-tree"),
  treeFilter: document.getElementById("tree-filter"),
  expandAll: document.getElementById("expand-all"),
  collapseAll: document.getElementById("collapse-all"),
  previewTitle: document.getElementById("preview-title"),
  previewPath: document.getElementById("preview-path"),
  previewBody: document.getElementById("preview-body"),
  fileHost: document.getElementById("file-host"),
  fileHostLink: document.getElementById("file-host-link"),
};

function escapeHtml(v) {
  return String(v)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function setStatus(text) {
  el.status.textContent = text;
}

function setPath(path) {
  el.path.textContent = state.repo
    ? `${USER}/${state.repo.name}${path ? "/" + path : ""}`
    : "/";
}

async function loadRepos() {
  try {
    const res = await fetch(
      `https://api.github.com/users/${USER}/repos?sort=updated&per_page=100`,
      { headers: { Accept: "application/vnd.github+json" } }
    );
    if (!res.ok) throw new Error("repos");
    setStatus("Live GitHub");
    return (await res.json()).filter((r) => !r.fork);
  } catch {
    setStatus("Snapshot");
    return fetch("./assets/repos.json").then((r) => r.json());
  }
}

function buildHierarchy(flat) {
  const root = { name: "", path: "", type: "tree", children: new Map() };
  for (const entry of flat) {
    const parts = entry.path.split("/");
    let node = root;
    parts.forEach((part, i) => {
      const path = parts.slice(0, i + 1).join("/");
      const leaf = i === parts.length - 1;
      if (!node.children.has(part)) {
        node.children.set(part, {
          name: part,
          path,
          type: leaf ? entry.type : "tree",
          size: leaf ? entry.size : undefined,
          children: new Map(),
        });
      }
      const child = node.children.get(part);
      if (leaf) {
        child.type = entry.type;
        child.size = entry.size;
      }
      node = child;
    });
  }
  return root;
}

function sortChildren(node) {
  return [...node.children.values()].sort((a, b) => {
    if (a.type !== b.type) return a.type === "tree" ? -1 : 1;
    return a.name.localeCompare(b.name);
  });
}

async function loadTree(repoName) {
  try {
    const res = await fetch(
      `https://api.github.com/repos/${USER}/${repoName}/git/trees/main?recursive=1`,
      { headers: { Accept: "application/vnd.github+json" } }
    );
    if (!res.ok) throw new Error("tree");
    const data = await res.json();
    setStatus(data.truncated ? "Live · truncated" : `Live · ${repoName}`);
    return buildHierarchy(data.tree || []);
  } catch {
    if (repoName === "Zacro") {
      const local = await fetch("./assets/tree-zacro.json").then((r) => r.json());
      setStatus(`Snapshot · ${repoName}`);
      return buildHierarchy(local.tree || []);
    }
    throw new Error("no tree");
  }
}

function matchesFilter(path) {
  return !state.filter || path.toLowerCase().includes(state.filter);
}

function nodeVisible(node) {
  if (!state.filter) return true;
  if (matchesFilter(node.path)) return true;
  if (node.type === "blob") return false;
  return sortChildren(node).some(nodeVisible);
}

function renderOutline(node, depth = 0, into = el.outlineTree, { clear = true } = {}) {
  if (clear && into === el.outlineTree) into.innerHTML = "";

  if (!node.name && node.type === "tree") {
    for (const child of sortChildren(node)) {
      if (nodeVisible(child)) renderOutline(child, 0, into, { clear: false });
    }
    return;
  }

  if (!nodeVisible(node)) return;

  const wrap = document.createElement("div");
  const row = document.createElement("button");
  row.type = "button";
  row.className = "tree-row";
  row.dataset.kind = node.type;
  row.style.setProperty("--depth", String(depth));
  const openDefault = state.filter ? true : depth < 1;
  row.innerHTML = `
    <span class="tree-twist" aria-hidden="true">${
      node.type === "tree" ? (openDefault ? "▾" : "▸") : "·"
    }</span>
    <span class="tree-name">${escapeHtml(node.name)}</span>
  `;
  wrap.appendChild(row);

  if (node.type === "tree") {
    const kids = document.createElement("div");
    kids.className = "tree-children";
    kids.hidden = !openDefault;
    for (const child of sortChildren(node)) {
      renderOutline(child, depth + 1, kids, { clear: false });
    }
    wrap.appendChild(kids);
    row.addEventListener("click", () => {
      kids.hidden = !kids.hidden;
      row.querySelector(".tree-twist").textContent = kids.hidden ? "▸" : "▾";
      setPath(node.path);
      highlight(row);
    });
  } else {
    row.addEventListener("click", () => {
      setPath(node.path);
      highlight(row);
      previewFile(node);
    });
  }

  into.appendChild(wrap);
}

function highlight(row) {
  el.outlineTree.querySelectorAll(".tree-row.is-active").forEach((r) => r.classList.remove("is-active"));
  row.classList.add("is-active");
}

function setTreeExpanded(expand) {
  el.outlineTree.querySelectorAll(".tree-children").forEach((g) => {
    g.hidden = !expand;
  });
  el.outlineTree.querySelectorAll('.tree-row[data-kind="tree"]').forEach((row) => {
    const twist = row.querySelector(".tree-twist");
    if (twist) twist.textContent = expand ? "▾" : "▸";
  });
}

function isText(path) {
  const base = path.split("/").pop() || "";
  return TEXT_EXT.test(base) || ["readme", "license", "dockerfile", "makefile"].includes(base.toLowerCase());
}

async function assignFileHost(node) {
  el.fileHost.hidden = true;
  try {
    const res = await fetch(
      `/api/file-id?repo=${encodeURIComponent(state.repo.name)}&path=${encodeURIComponent(node.path)}`
    );
    if (!res.ok) throw new Error("id");
    const data = await res.json();
    el.fileHostLink.textContent = data.host;
    el.fileHostLink.href = data.localUrl || data.url;
    el.fileHostLink.title = data.url;
    el.fileHost.hidden = false;
  } catch {
    el.fileHost.hidden = true;
  }
}

async function previewFile(node) {
  el.previewTitle.textContent = node.name;
  el.previewPath.textContent = node.path;
  el.previewBody.innerHTML = "<code>Loading…</code>";
  assignFileHost(node);

  const raw = `https://raw.githubusercontent.com/${USER}/${state.repo.name}/main/${node.path}`;
  const gh = `https://github.com/${USER}/${state.repo.name}/blob/main/${node.path}`;

  if (!isText(node.path) || (node.size != null && node.size > 400000)) {
    el.previewBody.innerHTML = `<code>Binary or large file.\n<a href="${escapeHtml(
      gh
    )}" target="_blank" rel="noopener noreferrer">Open on GitHub ↗</a></code>`;
    return;
  }

  try {
    const res = await fetch(raw);
    if (!res.ok) throw new Error("raw");
    el.previewBody.innerHTML = `<code>${escapeHtml(await res.text())}</code>`;
  } catch {
    el.previewBody.innerHTML = `<code>Preview unavailable.\n<a href="${escapeHtml(
      gh
    )}" target="_blank" rel="noopener noreferrer">Open on GitHub ↗</a></code>`;
  }
}

async function selectRepo(repo) {
  state.repo = repo;
  setPath("");
  el.previewTitle.textContent = "Preview";
  el.previewPath.textContent = "Select a file";
  el.previewBody.innerHTML = "<code>Open a file from the tree.</code>";
  el.fileHost.hidden = true;
  el.outlineTree.innerHTML = `<p style="padding:1rem;color:var(--ink-soft)">Loading deep tree…</p>`;

  try {
    state.root = await loadTree(repo.name);
    renderOutline(state.root);
    if (state.root.children.get("OpenRealm")) setPath("OpenRealm");
  } catch {
    el.outlineTree.innerHTML = `<p style="padding:1rem;color:var(--ink-soft)">Could not load tree for ${escapeHtml(
      repo.name
    )}.</p>`;
    setStatus(`Failed · ${repo.name}`);
  }
}

function fillRepoSelect(repos) {
  el.repoSelect.innerHTML = repos
    .map((r) => `<option value="${escapeHtml(r.name)}">${escapeHtml(r.name)}</option>`)
    .join("");
  el.repoSelect.addEventListener("change", () => {
    const repo = state.repos.find((r) => r.name === el.repoSelect.value);
    if (repo) selectRepo(repo);
  });
}

async function main() {
  el.expandAll.addEventListener("click", () => setTreeExpanded(true));
  el.collapseAll.addEventListener("click", () => setTreeExpanded(false));
  el.treeFilter.addEventListener("input", () => {
    state.filter = el.treeFilter.value.trim().toLowerCase();
    if (state.root) renderOutline(state.root);
  });

  state.repos = await loadRepos();
  fillRepoSelect(state.repos);
  const preferred = state.repos.find((r) => r.name === "Zacro") || state.repos[0];
  if (preferred) {
    el.repoSelect.value = preferred.name;
    await selectRepo(preferred);
  }
}

main();
