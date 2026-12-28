// Yamalı worker.js'i Node'da çalıştırır: R2 = yerel klasör, DB = tek kullanıcı (id 7, satın almış). Kullanım: node mock-server.mjs <worker.mjs> <r2-klasör> <port>
import http from "node:http"; import fs from "node:fs"; import path from "node:path";
const [, , workerPath, r2dir, port] = process.argv;
const worker = (await import(path.resolve(workerPath))).default;
const R2 = { async get(k) {
  const p = path.join(r2dir, k); if (!fs.existsSync(p)) return null; const b = fs.readFileSync(p);
  return { body: b, size: b.length, json: async () => JSON.parse(b), text: async () => b.toString(), arrayBuffer: async () => b };
} };
const user = { id: 7, email: "a@b.c", username: "u", named: 1 };
const DB = { prepare: sql => ({ bind: (...a) => ({
  first: async () => sql.includes("FROM sessions") ? user : sql.includes("FROM purchases") ? (a[0] === 7 ? { x: 1 } : null) : null,
  all: async () => ({ results: [] }) }) }) };
const env = { R2, DB, DOWNLOAD_SECRET: "test-secret", ADMIN_EMAIL: "x@y.z" };
http.createServer(async (rq, rs) => {
  const h = new Headers(); for (const [k, v] of Object.entries(rq.headers)) h.set(k, v);
  const r = await worker.fetch(new Request(`http://127.0.0.1:${port}${rq.url}`, { method: rq.method, headers: h }), env);
  rs.writeHead(r.status, Object.fromEntries(r.headers)); rs.end(Buffer.from(await r.arrayBuffer()));
}).listen(Number(port), "127.0.0.1", () => console.log("hazır"));
