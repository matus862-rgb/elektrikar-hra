// Skutočný kód servera (mp/worker.js) spustený miestne. Treba: npm install miniflare@4.20250705.0 (WIFI_NODE = priečinok s node_modules)
import { createRequire } from "node:module";
import { readFileSync } from "node:fs";
const { Miniflare } = createRequire(process.env.WIFI_NODE + "/")("miniflare");
const [,, port, worker] = process.argv;
const mf = new Miniflare({ port: Number(port), host: "127.0.0.1", modules: true, script: readFileSync(worker, "utf8"), compatibilityDate: "2025-06-01",
  durableObjects: { ROOM: { className: "Room", useSQLite: true }, LOBBY: { className: "Lobby", useSQLite: true } } });
await mf.ready; console.log("server beží", port);
