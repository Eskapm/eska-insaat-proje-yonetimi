import path from "node:path";
import { fileURLToPath } from "node:url";
import windowsServiceModule from "node-windows";

const { Service } = windowsServiceModule;

const serverDir = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

const svc = new Service({
  name: "EskaYapiSunucusu",
  script: path.join(serverDir, "dist", "index.js"),
});

svc.on("uninstall", () => {
  console.log("Servis kaldırıldı: EskaYapiSunucusu.");
});

svc.on("error", (err) => {
  console.error("Servis kaldırılırken hata oluştu:", err);
});

svc.uninstall();
