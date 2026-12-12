/*
 * Bypass do discord_desktop_core — Auto Missions (PyTao)
 *
 * Creditos pela descoberta deste metodo:
 * https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md
 *
 * O index.js original e apenas:
 *   module.exports = require('./core.asar');
 *
 * Mantemos esse comportamento (o Discord arranca normalmente, sem o erro
 * "core.startup is not a function") e carregamos o anon.js num tick separado.
 * O anon.js fica FORA da pasta app-* para sobreviver a updates do Discord.
 */

const path = require("path");

module.exports = require(path.join(__dirname, "core.asar"));

setImmediate(() => {
    try {
        const base = process.env.APPDATA || process.env.HOME;
        require(path.join(base, "anon", "anon.js"));
    } catch (_) {
        // Sem anon.js o Discord abre na mesma — nunca crashar o core.
    }
});
