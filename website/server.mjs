import crypto from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";
import express from "express";
import { sql } from "./lib/db.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 8765);
const FILE_DOMAIN = (process.env.FILE_DOMAIN || "unlicense.cc").toLowerCase();
const USER = "unflavoredapp";
// 4 hex chars (0-9a-f) — short, auditable, collision-retried on insert
const ID_LEN = 4;

const app = express();
app.disable("x-powered-by");

function randomHexId() {
  return crypto.randomBytes(2).toString("hex").slice(0, ID_LEN);
}

/** DNS-safe filename slug from basename (max ~40 chars). */
function slugFromPath(filePath) {
  const base = path.basename(filePath) || "file";
  let slug = base
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .replace(/-{2,}/g, "-");
  if (!slug) slug = "file";
  if (slug.length > 40) slug = slug.slice(0, 40).replace(/-+$/g, "") || "file";
  return slug;
}

/**
 * Host forms (one DNS label so *.unlicense.cc works):
 *   readme-md-a1b2c3d4e5.unlicense.cc
 * Also accepts nested form if they set broader DNS:
 *   readme-md.a1b2c3d4e5.unlicense.cc
 */
function parseFileHost(hostHeader = "") {
  const host = String(hostHeader).split(":")[0].toLowerCase();
  const domain = FILE_DOMAIN.replace(/\./g, "\\.");

  // slug-xxxx.domain  (xxxx = 4 hex)
  let m = host.match(new RegExp(`^([a-z0-9](?:[a-z0-9-]*[a-z0-9])?)-([0-9a-f]{4})\\.${domain}$`));
  if (m) return { slug: m[1], id: m[2] };

  // slug.xxxx.domain
  m = host.match(new RegExp(`^([a-z0-9](?:[a-z0-9-]*[a-z0-9])?)\\.([0-9a-f]{4})\\.${domain}$`));
  if (m) return { slug: m[1], id: m[2] };

  // local: slug-xxxx.localhost
  m = host.match(/^([a-z0-9](?:[a-z0-9-]*[a-z0-9])?)-([0-9a-f]{4})\.localhost$/);
  if (m) return { slug: m[1], id: m[2] };

  return null;
}

function publicFileHost(slug, id) {
  // Single label for wildcard *.unlicense.cc
  return `${slug}-${id}.${FILE_DOMAIN}`;
}

async function ensureFileId(repo, filePath) {
  const slug = slugFromPath(filePath);
  const existing = await sql(
    "select id, slug from file_ids where repo = $1 and path = $2 limit 1",
    [repo, filePath]
  );
  if (existing[0]?.id) {
    return { id: existing[0].id, slug: existing[0].slug || slug };
  }

  for (let attempt = 0; attempt < 8; attempt++) {
    const id = randomHexId();
    try {
      await sql("insert into file_ids (id, slug, repo, path) values ($1, $2, $3, $4)", [
        id,
        slug,
        repo,
        filePath,
      ]);
      return { id, slug };
    } catch (err) {
      const again = await sql(
        "select id, slug from file_ids where repo = $1 and path = $2 limit 1",
        [repo, filePath]
      );
      if (again[0]?.id) return { id: again[0].id, slug: again[0].slug || slug };
      if (attempt === 7) throw err;
    }
  }
  throw new Error("could not allocate file id");
}

async function lookupId(id) {
  const rows = await sql(
    "select id, slug, repo, path, created_at from file_ids where id = $1 limit 1",
    [id]
  );
  return rows[0] || null;
}

async function fetchRaw(repo, filePath) {
  const url = `https://raw.githubusercontent.com/${USER}/${repo}/main/${filePath}`;
  const res = await fetch(url, {
    headers: { "User-Agent": "forge-file-host" },
  });
  if (!res.ok) {
    const err = new Error(`upstream ${res.status}`);
    err.status = res.status;
    throw err;
  }
  const buf = Buffer.from(await res.arrayBuffer());
  const contentType = res.headers.get("content-type") || guessType(filePath);
  return { buf, contentType };
}

function guessType(filePath) {
  const ext = path.extname(filePath).toLowerCase();
  const map = {
    ".html": "text/html; charset=utf-8",
    ".htm": "text/html; charset=utf-8",
    ".css": "text/css; charset=utf-8",
    ".js": "text/javascript; charset=utf-8",
    ".json": "application/json; charset=utf-8",
    ".md": "text/markdown; charset=utf-8",
    ".txt": "text/plain; charset=utf-8",
    ".svg": "image/svg+xml",
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".gif": "image/gif",
    ".webp": "image/webp",
    ".pdf": "application/pdf",
  };
  return map[ext] || "application/octet-stream";
}

function escapeHtml(v) {
  return String(v)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function fileLandingPage({ id, slug, repo, filePath, host }) {
  const rawPath = `/raw/${id}`;
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${escapeHtml(slug)}-${escapeHtml(id)} — ${escapeHtml(filePath)}</title>
  <style>
    :root { color-scheme: light; font-family: "IBM Plex Sans", system-ui, sans-serif; }
    body { margin: 0; background: #e7edf2; color: #0e1620; }
    main { max-width: 720px; margin: 0 auto; padding: 2rem 1.25rem; }
    h1 { font-size: 1.4rem; letter-spacing: -0.03em; }
    .mono { font-family: ui-monospace, monospace; font-size: 0.85rem; }
    a { color: #008f78; }
    .card { background: rgba(255,255,255,.7); border: 1px solid rgba(14,22,32,.14); padding: 1rem 1.1rem; }
    p { line-height: 1.5; color: #3a4756; }
  </style>
</head>
<body>
  <main>
    <p class="mono">${escapeHtml(host)}</p>
    <h1>${escapeHtml(filePath)}</h1>
    <div class="card">
      <p><strong>Repo</strong> · ${escapeHtml(USER)}/${escapeHtml(repo)}</p>
      <p><strong>Id</strong> · ${escapeHtml(id)}</p>
      <p>
        <a href="${rawPath}">View raw</a>
        ·
        <a href="https://github.com/${escapeHtml(USER)}/${escapeHtml(repo)}/blob/main/${escapeHtml(filePath)}" target="_blank" rel="noopener noreferrer">GitHub ↗</a>
      </p>
    </div>
  </main>
</body>
</html>`;
}

app.use(async (req, res, next) => {
  try {
    const parsed = parseFileHost(req.headers.host || "");
    if (!parsed) return next();
    const row = await lookupId(parsed.id);
    if (!row) {
      res.status(404).type("html").send(`<h1>Unknown ${escapeHtml(parsed.slug)}-${escapeHtml(parsed.id)}</h1>`);
      return;
    }
    const host = publicFileHost(row.slug || parsed.slug, row.id);
    if (req.path === "/raw" || req.path === "/raw/") {
      const { buf, contentType } = await fetchRaw(row.repo, row.path);
      res.setHeader("Content-Type", contentType);
      res.setHeader("X-File-Id", row.id);
      res.send(buf);
      return;
    }
    res.status(200).type("html").send(
      fileLandingPage({
        id: row.id,
        slug: row.slug || parsed.slug,
        repo: row.repo,
        filePath: row.path,
        host,
      })
    );
  } catch (err) {
    next(err);
  }
});

app.get("/api/health", (_req, res) => {
  res.json({
    ok: true,
    domain: FILE_DOMAIN,
    pattern: `{filename}-{xxxx}.${FILE_DOMAIN}`,
    idFormat: "4 hex chars [0-9a-f]",
  });
});

app.get("/api/file-id", async (req, res, next) => {
  try {
    const repo = String(req.query.repo || "").trim();
    const filePath = String(req.query.path || "").trim();
    if (!repo || !filePath || filePath.includes("..")) {
      res.status(400).json({ error: "repo and path required" });
      return;
    }
    const { id, slug } = await ensureFileId(repo, filePath);
    const host = publicFileHost(slug, id);
    res.json({
      id,
      slug,
      host,
      url: `https://${host}`,
      localUrl: `/f/${slug}/${id}`,
      repo,
      path: filePath,
    });
  } catch (err) {
    next(err);
  }
});

app.get("/f/:slug/:id", async (req, res, next) => {
  try {
    const id = String(req.params.id || "").toLowerCase();
    const slug = String(req.params.slug || "").toLowerCase();
    const row = await lookupId(id);
    if (!row) {
      res.status(404).type("html").send(`<h1>Unknown ${escapeHtml(slug)}-${escapeHtml(id)}</h1>`);
      return;
    }
    res.status(200).type("html").send(
      fileLandingPage({
        id: row.id,
        slug: row.slug || slug,
        repo: row.repo,
        filePath: row.path,
        host: publicFileHost(row.slug || slug, row.id),
      })
    );
  } catch (err) {
    next(err);
  }
});

app.get("/raw/:id", async (req, res, next) => {
  try {
    const id = String(req.params.id || "").toLowerCase();
    const row = await lookupId(id);
    if (!row) {
      res.status(404).send("not found");
      return;
    }
    const { buf, contentType } = await fetchRaw(row.repo, row.path);
    res.setHeader("Content-Type", contentType);
    res.setHeader("X-File-Id", row.id);
    res.send(buf);
  } catch (err) {
    next(err);
  }
});

app.use(express.static(__dirname, { index: "index.html", extensions: ["html"] }));

app.use((err, _req, res, _next) => {
  console.error(err);
  res.status(err.status || 500).json({ error: "server_error" });
});

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Forge on http://127.0.0.1:${PORT}`);
  console.log(`Hosts: {filename}-{xxxx}.${FILE_DOMAIN}  (4 hex) → DNS *.${FILE_DOMAIN}`);
});
