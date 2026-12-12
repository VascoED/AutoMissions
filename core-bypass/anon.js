/*
 * anon.js — payload do bypass do discord_desktop_core.
 * Auto Missions por PyTao — https://github.com/VascoED/AutoMissions
 *
 * Creditos do bypass:
 * https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md
 *
 * Roda no processo principal (main) do Electron. O unico trabalho e injetar
 * o codigo Auto Missions (base.js) no renderer, onde o webpack do Discord vive.
 * O base.js fica em <APPDATA|HOME>/anon/base.js, fora da pasta app-*.
 */

const fs = require("fs");
const path = require("path");
const { app, BrowserWindow } = require("electron");

const base = process.env.APPDATA || process.env.HOME || ".";
const diretorioAnon = path.join(base, "anon");
const payloadPath = path.join(diretorioAnon, "base.js");

let payload = "";
try {
    payload = fs.readFileSync(payloadPath, "utf8");
} catch (_) {
    // Sem payload nao ha nada a injetar — o Discord continua normal.
}

function injetar(win) {
    if (!win || win.isDestroyed()) return;
    const wc = win.webContents;

    const executar = () => {
        if (!wc || wc.isDestroyed() || !payload) return;
        try {
            // Promise rejeitada e normal se o renderer ainda nao terminou de carregar.
            const r = wc.executeJavaScript(payload);
            if (r && typeof r.catch === "function") r.catch(() => {});
        } catch (_) {
            // Nunca deixar o main process quebrar por causa do payload.
        }
    };

    try {
        wc.on("dom-ready", executar);
    } catch (_) {
        // webContents pode ja ter sido destruido.
    }
    // Tambem tenta uma vez logo, para janelas ja prontas.
    setTimeout(executar, 2000);
}

app.whenReady().then(() => {
    BrowserWindow.getAllWindows().forEach(injetar);
    app.on("browser-window-created", (_, win) => injetar(win));
});
