// One small store shape, two homes: a folder on this computer (try.mjs,
// REVIEW_STORE_DIR) and private Vercel blobs once Claude puts it up.
// @vercel/blob is loaded only when it's actually used, so the local try
// needs no packages at all.

import fs from "node:fs";
import path from "node:path";

function folderStore(dir) {
  const full = (p) => {
    const f = path.join(dir, p);
    if (!f.startsWith(path.resolve(dir) + path.sep)) throw new Error("outside the store");
    return f;
  };
  return {
    async put(p, text) {
      const f = full(p);
      fs.mkdirSync(path.dirname(f), { recursive: true });
      fs.writeFileSync(f, text);
    },
    async get(p) {
      try {
        return fs.readFileSync(full(p), "utf8");
      } catch {
        return null;
      }
    },
    async list(prefix) {
      const out = [];
      const walk = (d, rel) => {
        let entries;
        try {
          entries = fs.readdirSync(d, { withFileTypes: true });
        } catch {
          return;
        }
        for (const e of entries) {
          const r = rel ? `${rel}/${e.name}` : e.name;
          if (e.isDirectory()) walk(path.join(d, e.name), r);
          else if (r.startsWith(prefix)) out.push(r);
        }
      };
      walk(dir, "");
      return out.sort();
    },
  };
}

function blobStore() {
  let sdk = null;
  const load = async () => (sdk ??= await import("@vercel/blob"));
  return {
    async put(p, text) {
      const { put } = await load();
      await put(p, text, {
        access: "private",
        addRandomSuffix: false,
        allowOverwrite: true,
        contentType: "application/json",
      });
    },
    async get(p) {
      const { get } = await load();
      const result = await get(p, { access: "private", useCache: false });
      if (!result || result.statusCode !== 200 || !result.stream) return null;
      return await new Response(result.stream).text();
    },
    async list(prefix) {
      const { list } = await load();
      const out = [];
      let cursor;
      do {
        const page = await list({ prefix, cursor, limit: 1000 });
        out.push(...page.blobs.map((b) => b.pathname));
        cursor = page.hasMore ? page.cursor : undefined;
      } while (cursor);
      return out.sort();
    },
  };
}

export function getStore(env = process.env) {
  return env.REVIEW_STORE_DIR ? folderStore(env.REVIEW_STORE_DIR) : blobStore();
}
