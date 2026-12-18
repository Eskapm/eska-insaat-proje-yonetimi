import path from "node:path";
import { fileURLToPath } from "node:url";
import windowsServiceModule from "node-windows";

const { Service } = windowsServiceModule;

const serverDir = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

const svc = new Service({
  name: "EskaYapiSunucusu",
  description: "Eska Yapı İnşaat Proje Yönetim Sistemi - API sunucusu",
  script: path.join(serverDir, "dist", "index.js"),
  nodeOptions: ["--env-file-if-exists=.env"],
  workingDirectory: serverDir,
});

svc.on("install", () => {
  console.log("Servis kuruldu: EskaYapiSunucusu. Başlatılıyor...");
  svc.start();
});

svc.on("alreadyinstalled", () => {
  console.log("Servis zaten kurulu. Başlatılıyor...");
  svc.start();
});

svc.on("start", () => {
  console.log("Servis başlatıldı. Artık PC açıldığında otomatik çalışacak.");
  console.log("Durumu kontrol etmek için: Get-Service EskaYapiSunucusu");
});

svc.on("error", (err) => {
  console.error("Servis kurulumunda hata oluştu:", err);
});

svc.install();
