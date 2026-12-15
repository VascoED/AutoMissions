/*
 * AutoMissions — plugin Vencord que completa automaticamente as Quests do Discord.
 * Copyright (C) 2025 PyTao
 *
 * Este programa é software livre: você pode redistribuí-lo e/ou modificá-lo
 * sob os termos da GNU General Public License, versão 3, conforme publicada
 * pela Free Software Foundation.
 *
 * Este programa é distribuído na esperança de que seja útil,
 * mas SEM QUALQUER GARANTIA; sem mesmo a garantia implícita de
 * COMERCIALIZAÇÃO ou ADEQUAÇÃO A UM DETERMINADO FIM.
 * Veja a GNU General Public License para mais detalhes:
 * https://www.gnu.org/licenses/gpl-3.0.txt
 *
 * GitHub: https://github.com/SEU_USUARIO/auto-missions-vencord
 * Source original (injeção no console): source/base.js
 */

import { definePluginSettings } from "@api/Settings";
import { DataStore } from "@api/index";
import { Button, LinkButton } from "@components/Button";
import { Flex } from "@components/Flex";
import { Text } from "@components/Text";
import { FluxDispatcher, React, useEffect, useState } from "@webpack/common";
import { findByPropsLazy, findStoreLazy } from "@webpack";
import { ModalContent, ModalFooter, ModalHeader, ModalRoot, ModalSize, openModal } from "@utils/modal";
import definePlugin from "@utils/types";

/*
 * NOTA: o Vencord atual proíbe `import ... from "react"` (plugin ban-imports).
 * React e hooks devem vir de @webpack/common, que é a fonte canônica do mod.
 * `Forms` tambem nao e mais exportado (@webpack/common); por isso replicamos
 * os tres componentes basicos localmente, mantendo a mesma API solicitada.
 */

const FormTitle = ({ children }: { children?: React.ReactNode }) => (
    <Text tag="h3" size="lg" weight="semibold" style={{ marginBottom: 6 }}>
        {children}
    </Text>
);

const FormText = ({ children, style }: { children?: React.ReactNode; style?: React.CSSProperties }) => (
    <Text size="sm" style={{ marginBottom: 4, ...style }}>
        {children}
    </Text>
);

const FormSection = ({ children }: { children?: React.ReactNode }) => (
    <div style={{ marginBottom: 20 }}>{children}</div>
);


/**
 * Declaração mínima do global do app desktop.
 * TODO: verificar assinatura exata caso o Vencord mude o tipo.
 */
declare const DiscordNative: unknown;

/** Checa se estamos no app desktop sem lançar ReferenceError. */
function emDesktop(): boolean {
    return typeof DiscordNative !== "undefined";
}

/* -------------------------------------------------------------------------- */
/* 2. Tipagem                                                                  */
/* -------------------------------------------------------------------------- */

interface HistoryEntry {
    questName: string;
    taskName: string;
    completedAt: number;
}

interface CurrentQuest {
    name: string;
    taskName: string;
    progress: number;
    total: number;
}

interface Stats {
    running: boolean;
    completedCount: number;
    history: HistoryEntry[];
    currentQuest: CurrentQuest | null;
    logs: string[];
}

type Subscriber = (stats: Stats) => void;

// Tipos internos do Discord — espelham exatamente a source base.js.
interface QuestUserStatus {
    enrolledAt?: number | string | null;
    completedAt?: number | string | null;
    progress?: Record<string, { value?: number }>;
    streamProgressSeconds?: number;
}

interface TaskData {
    target?: number;
    applications?: Array<{ id?: string }>;
    [chave: string]: unknown;
}

interface TaskConfig {
    tasks: Record<string, TaskData>;
    [chave: string]: unknown;
}

interface QuestConfig {
    expiresAt?: number | string | null;
    configVersion?: number;
    application?: { id?: string };
    taskConfig?: TaskConfig;
    taskConfigV2?: TaskConfig;
    messages?: { questName?: string };
    [chave: string]: unknown;
}

interface Quest {
    id: string;
    config?: QuestConfig;
    userStatus?: QuestUserStatus;
    [chave: string]: unknown; // tipo interno do Discord (campos extras)
}

interface ApiResponse {
    body?: any; // corpo variável conforme o endpoint (tipo interno do Discord)
}

const TIPOS_SUPORTADOS = [
    "WATCH_VIDEO",
    "WATCH_VIDEO_ON_MOBILE",
    "PLAY_ON_DESKTOP",
    "STREAM_ON_DESKTOP",
    "PLAY_ACTIVITY",
] as const;

type TaskName = (typeof TIPOS_SUPORTADOS)[number];

const CHAVES = {
    completedCount: "autoMissions.completedCount",
    history: "autoMissions.history",
} as const;

/* -------------------------------------------------------------------------- */
/* 3. Store reativo + hook                                                     */
/* -------------------------------------------------------------------------- */

function timestamp(): string {
    return `[${new Date().toLocaleTimeString("pt-BR", { hour12: false })}]`;
}

class AutoMissionsStore {
    private stats: Stats = {
        running: false,
        completedCount: 0,
        history: [],
        currentQuest: null,
        logs: [],
    };

    private subscribers = new Set<Subscriber>();

    subscribe(cb: Subscriber): () => void {
        this.subscribers.add(cb);
        cb(this.stats);
        return () => {
            this.subscribers.delete(cb);
        };
    }

    getStats(): Stats {
        return this.stats;
    }

    update(patch: Partial<Stats>): void {
        this.stats = { ...this.stats, ...patch };
        this.emit();
    }

    /** Log com timestamp e prefixo, espelhado no console. */
    log(msg: string): void {
        const linha = `${timestamp()} ${msg}`;
        console.log("[AutoMissions]", linha);
        const logs = [...this.stats.logs, linha].slice(-50);
        this.stats = { ...this.stats, logs };
        this.emit();
    }

    /** Histórico limitado a 100 entradas e persistido logo em seguida. */
    pushHistory(h: HistoryEntry): void {
        const history = [h, ...this.stats.history].slice(0, 100);
        const completedCount = this.stats.completedCount + 1;
        this.stats = { ...this.stats, history, completedCount };
        savePersisted();
        this.emit();
    }

    private emit(): void {
        for (const cb of this.subscribers) {
            try {
                cb(this.stats);
            } catch (err) {
                console.error("[AutoMissions] Erro em subscriber:", err);
            }
        }
    }
}

const store = new AutoMissionsStore();

/** Hook React — inscreve e garante cleanup no unmount. */
function useStats(): Stats {
    const [stats, setStats] = useState<Stats>(() => store.getStats());

    useEffect(() => store.subscribe(setStats), []);

    return stats;
}

/* -------------------------------------------------------------------------- */
/* 4. Persistência                                                             */
/* -------------------------------------------------------------------------- */

function loadPersisted(): void {
    try {
        const countRaw = DataStore.get(CHAVES.completedCount);
        const historyRaw = DataStore.get(CHAVES.history);

        const completedCount =
            typeof countRaw === "number" && Number.isFinite(countRaw) ? countRaw : 0;

        let history: HistoryEntry[] = [];
        // tipo interno do DataStore: unknown → validação antes de usar
        if (Array.isArray(historyRaw)) {
            history = (historyRaw as unknown[])
                .filter((item): item is HistoryEntry => {
                    if (typeof item !== "object" || item === null) return false;
                    const h = item as Record<string, unknown>;
                    return (
                        typeof h.questName === "string" &&
                        typeof h.taskName === "string" &&
                        typeof h.completedAt === "number"
                    );
                })
                .slice(0, 100);
        }

        store.update({ completedCount, history });
        store.log(`Estado carregado (${completedCount} missões concluídas).`);
    } catch (err) {
        console.error("[AutoMissions] Falha ao carregar persistência:", err);
        store.log("Falha ao carregar dados persistidos — iniciando do zero.");
    }
}

function savePersisted(): void {
    try {
        const stats = store.getStats();
        DataStore.set(CHAVES.completedCount, stats.completedCount);
        DataStore.set(CHAVES.history, stats.history);
    } catch (err) {
        console.error("[AutoMissions] Falha ao salvar persistência:", err);
    }
}

/* -------------------------------------------------------------------------- */
/* 5. Módulos do Discord                                                       */
/* -------------------------------------------------------------------------- */

const QuestsStore = findStoreLazy("QuestsStore");
// Fallback: em versoes recentes o displayName muda; a source base.js
// localizava o store pelo metodo getQuest. findByPropsLazy ja esta importado.
const QuestsStoreFallback = findByPropsLazy("getQuest");
const QuestsStoreFallback2 = findByPropsLazy("getQuests");
const RunningGameStore = findStoreLazy("RunningGameStore");
const ApplicationStreamingStore = findStoreLazy("ApplicationStreamingStore");
const ChannelStore = findStoreLazy("ChannelStore");
const GuildChannelStore = findStoreLazy("GuildChannelStore");
const API = findByPropsLazy("get", "post");
// O Vencord localiza o RestAPI por m -> m.del && m.put. Um findByPropsLazy
// simples ("get","post") pode cair num modulo auxiliar; este e mais estrito.
const APIReal = findByPropsLazy("get", "post", "put", "del", "patch");

/** Diagnostico: mostra no console quais stores o Discord conseguiu resolver. */
function diagnosticar(): void {
    // Toca a propriedade "quests" de verdade: um proxyLazy nao resolvido
    // parece nao-nulo, mas lanca ao ser acessado.
    const checkQuests = (nome: string, store: unknown): void => {
        try {
            const fonte = (store as { quests?: unknown } | null)?.quests;
            console.log(`[AutoMissions] ${fonte ? "OK" : "VAZIO"}: ${nome}`);
        } catch (err) {
            console.log(`[AutoMissions] FALHOU: ${nome} -> ${String(err)}`);
        }
    };
    const check = (nome: string, valor: unknown): void => {
        console.log(`[AutoMissions] ${valor != null ? "OK" : "FALHOU"}: ${nome}`);
    };
    checkQuests("QuestsStore (findStoreLazy)", QuestsStore);
    checkQuests("QuestsStoreFallback (getQuest)", QuestsStoreFallback);
    checkQuests("QuestsStoreFallback2 (getQuests)", QuestsStoreFallback2);
    check("RunningGameStore", RunningGameStore);
    check("ApplicationStreamingStore", ApplicationStreamingStore);
    check("ChannelStore", ChannelStore);
    check("GuildChannelStore", GuildChannelStore);
    check("API (get/post)", API);
    console.log("[AutoMissions] Ambiente desktop:", emDesktop());
}

/* -------------------------------------------------------------------------- */
/* 6. getQuests() + doJob() com as 5 tasks                                     */
/* -------------------------------------------------------------------------- */

/** Variável global cooperativa — qualquer loop a checa antes de continuar. */
let abort = false;

/** Guarda das funções interceptadas para restauração garantida. */
const patches: Array<() => void> = [];

/** Flag para evitar duas filas simultâneas. */
let jobRunning = false;

/** Fila de quests elegíveis (pop() como na source original). */
let fila: Quest[] = [];

function getQuests(): Quest[] {
    // Cada store e tentado isoladamente: um proxyLazy nao resolvido lanca
    // "Reflect.get called on non-object" ao acessar uma propriedade, e isso
    // nao pode impedir os fallbacks seguintes.
    const candidatos: Array<[string, unknown]> = [
        ["QuestsStore (findStoreLazy)", QuestsStore],
        ["getQuest", QuestsStoreFallback],
        ["getQuests", QuestsStoreFallback2],
    ];

    for (const [nome, candidato] of candidatos) {
        let fonte: unknown = null;
        try {
            fonte = (candidato as { quests?: unknown } | null)?.quests ?? null;
        } catch (err) {
            store.log(`Falha ao resolver ${nome}: ${String(err)}`);
            continue;
        }

        // Alguns stores expoem getQuests() em vez da propriedade quests
        if (!fonte) {
            try {
                const getter = (candidato as { getQuests?: () => unknown } | null)?.getQuests;
                if (typeof getter === "function") fonte = getter.call(candidato);
            } catch (err) {
                store.log(`Falha em getQuests() de ${nome}: ${String(err)}`);
            }
        }
        if (!fonte) continue;

        let todas: Quest[] = [];
        if (fonte instanceof Map) {
            todas = Array.from(fonte.values()) as Quest[];
        } else if (Array.isArray(fonte)) {
            todas = fonte as Quest[];
        } else if (typeof fonte === "object") {
            todas = Object.values(fonte as Record<string, unknown>).filter(
                (q): q is Quest => typeof q === "object" && q !== null
            );
        }
        const tipo = fonte instanceof Map ? "Map" : Array.isArray(fonte) ? "Array" : typeof fonte;
        const tamanho = fonte instanceof Map
            ? fonte.size
            : Array.isArray(fonte)
                ? fonte.length
                : typeof fonte === "object" && fonte !== null
                    ? Object.keys(fonte as object).length
                    : 0;
        store.log(`${nome}: tipo=${tipo}, entradas=${tamanho}, quests=${todas.length}`);
        if (todas.length > 0) return todas;
    }

    store.log("Nenhum store de quests forneceu dados.");
    return [];
}

/** Quest elegível: inscrita, não concluída, não expirada e com task suportada. */
function questElegivel(q: Quest): boolean {
    const status = q.userStatus;
    const config = q.config;
    if (!status?.enrolledAt || status.completedAt) return false;
    if (!config?.expiresAt) return false;
    if (new Date(config.expiresAt).getTime() <= Date.now()) return false;

    return obterTaskName(q) !== null;
}

/** taskConfig pode vir de taskConfig ou taskConfigV2 (base.js). */
function obterTaskConfig(q: Quest): TaskConfig | null {
    const config = q.config;
    const cfg = config?.taskConfig ?? config?.taskConfigV2;
    if (!cfg || typeof cfg.tasks !== "object" || cfg.tasks === null) return null;
    return cfg;
}

function obterTaskName(q: Quest): TaskName | null {
    const cfg = obterTaskConfig(q);
    if (!cfg) return null;
    for (const t of TIPOS_SUPORTADOS) {
        if (cfg.tasks[t] != null) return t;
    }
    return null;
}

function taskData(q: Quest, task: TaskName): TaskData {
    return obterTaskConfig(q)!.tasks[task]!;
}

function applicationId(q: Quest, task: TaskName): string {
    return (
        q.config?.application?.id ??
        taskData(q, task).applications?.[0]?.id ??
        "0"
    );
}

function alvoDaQuest(q: Quest, task: TaskName): number {
    const n = Number(taskData(q, task).target);
    return Number.isFinite(n) && n > 0 ? n : 1;
}

function nomeDaQuest(q: Quest): string {
    return q.config?.messages?.questName ?? q.id ?? "Quest desconhecida";
}

function progressoAtual(q: Quest, task: TaskName): number {
    const status = q.userStatus;
    if (!status) return 0;
    if (q.config?.configVersion === 1) {
        return status.streamProgressSeconds ?? 0;
    }
    return Math.floor(status.progress?.[task]?.value ?? 0);
}

/** Restaura TODOS os patches registrados (chamado no finally de cada job). */
function restaurarPatches(): void {
    while (patches.length > 0) {
        const restore = patches.pop();
        try {
            restore?.();
        } catch (err) {
            store.log(`Erro ao restaurar patch: ${String(err)}`);
        }
    }
}

/** Aguarda cooperativamente, respeitando abort. */
function esperar(ms: number): Promise<void> {
    return new Promise(resolve => {
        const inicio = Date.now();
        const tick = (): void => {
            if (abort || Date.now() - inicio >= ms) {
                resolve();
                return;
            }
            // checagem curta mantém o abort responsivo
            setTimeout(tick, Math.min(250, ms));
        };
        tick();
    });
}

/** Escuta o heartbeat bem-sucedido do Discord para quests de jogo/stream. */
function aguardarHeartbeat(timeoutMs: number): Promise<boolean> {
    return new Promise(resolve => {
        let done = false;
        const finalizar = (ok: boolean): void => {
            if (done) return;
            done = true;
            FluxDispatcher.unsubscribe("QUESTS_SEND_HEARTBEAT_SUCCESS", handler);
            clearTimeout(timer);
            resolve(ok);
        };

        // tipo interno do Discord — payload do dispatcher
        const handler = (data: any): void => {
            // o progresso real vem no payload; guardamos em cache para o job
            ultimoHeartbeat = data;
            finalizar(true);
        };
        const timer = setTimeout(() => finalizar(false), timeoutMs);

        FluxDispatcher.subscribe("QUESTS_SEND_HEARTBEAT_SUCCESS", handler);
    });
}

/** Último payload recebido de QUESTS_SEND_HEARTBEAT_SUCCESS (tipo interno). */
let ultimoHeartbeat: any = null;

function heartbeatProgress(task: TaskName): number {
    const data = ultimoHeartbeat as { userStatus?: QuestUserStatus } | null;
    const status = data?.userStatus;
    if (!status) return 0;
    if (status.streamProgressSeconds != null) return status.streamProgressSeconds;
    return Math.floor(status.progress?.[task]?.value ?? 0);
}

function concluir(q: Quest, task: TaskName): void {
    store.log(`Missão concluída: ${nomeDaQuest(q)} [${task}]`);
    store.pushHistory({
        questName: nomeDaQuest(q),
        taskName: task,
        completedAt: Date.now(),
    });
}

/* ----- TASK: WATCH_VIDEO / WATCH_VIDEO_ON_MOBILE --------------------------- */

async function jobWatchVideo(q: Quest, task: TaskName): Promise<void> {
    const secondsNeeded = alvoDaQuest(q, task);
    let secondsDone = progressoAtual(q, task);
    const speed = 7; // velocidade usada na source original
    let completed = false;

    store.update({
        currentQuest: { name: nomeDaQuest(q), taskName: task, progress: secondsDone, total: secondsNeeded },
    });

    while (!abort && secondsDone < secondsNeeded) {
        const remaining = Math.min(speed, secondsNeeded - secondsDone);
        await esperar(remaining * 1000);
        if (abort) break;

        try {
            // timestamp com jitter aleatório, igual à source original
            const timestampVideo = secondsDone + speed;
            const res = (await API.post({
                url: `/quests/${q.id}/video-progress`,
                body: { timestamp: Math.min(secondsNeeded, timestampVideo + Math.random()) },
            })) as ApiResponse;

            completed = res.body?.completed_at != null;
            secondsDone = Math.min(secondsNeeded, timestampVideo);
            store.update({
                currentQuest: { name: nomeDaQuest(q), taskName: task, progress: secondsDone, total: secondsNeeded },
            });
            store.log(`Vídeo: ${secondsDone}/${secondsNeeded}s`);

            if (timestampVideo >= secondsNeeded) break;
        } catch (err) {
            store.log(`Falha no video-progress: ${String(err)}`);
            break; // a fila segue
        }
    }

    if (abort) return;

    if (!completed) {
        try {
            await API.post({
                url: `/quests/${q.id}/video-progress`,
                body: { timestamp: secondsNeeded },
            });
        } catch (err) {
            store.log(`Falha no video-progress final: ${String(err)}`);
        }
    }
    concluir(q, task);
}

/* ----- TASK: PLAY_ON_DESKTOP ---------------------------------------------- */

async function jobPlayOnDesktop(q: Quest): Promise<void> {
    if (!emDesktop()) {
        store.log("PLAY_ON_DESKTOP requer o app desktop — pulando quest.");
        return;
    }

    const secondsNeeded = alvoDaQuest(q, "PLAY_ON_DESKTOP");
    const started = progressoAtual(q, "PLAY_ON_DESKTOP");
    const appId = applicationId(q, "PLAY_ON_DESKTOP");
    const pid = Math.floor(Math.random() * 30_000) + 1000;

    store.update({
        currentQuest: { name: nomeDaQuest(q), taskName: "PLAY_ON_DESKTOP", progress: started, total: secondsNeeded },
    });

    let appData: { name?: string; executables?: Array<{ os?: string; name?: string }> } = {};
    store.log(`Debug quest: appId=${appId}, configVersion=${q.config?.configVersion}, task=${JSON.stringify(taskData(q, "PLAY_ON_DESKTOP")).slice(0, 300)}`);
    try {
        const urlApp = `/applications/public?application_ids=${appId}`;
        const res = (await API.get({ url: urlApp })) as ApiResponse;
        store.log(`Debug applications/public (API): ${JSON.stringify(res?.body).slice(0, 300)}`);
        let resReal: ApiResponse | null = null;
        try {
            resReal = (await APIReal.get({ url: urlApp })) as ApiResponse;
            store.log(`Debug applications/public (APIReal): ${JSON.stringify(resReal?.body).slice(0, 300)}`);
        } catch (err) {
            store.log(`Debug APIReal falhou: ${String(err)}`);
        }
        appData = (resReal?.body?.[0] ?? res?.body?.[0] ?? {}) as typeof appData;
    } catch (err) {
        store.log(`Falha ao buscar aplicação ${appId}: ${String(err)}`);
    }

    // Se /applications/public nao responder, usa o nome da propria quest
    // (ex.: "ANIIMO SEASON 2") em vez de um nome generico.
    const appName = appData.name ?? nomeDaQuest(q);
    const exeName =
        appData.executables?.find(x => x.os === "win32")?.name?.replace(">", "") ??
        appName.replace(/[\/\\:*?"<>|]/g, "");

    // Jogo falso com a mesma forma da source original
    const fakeGame = {
        cmdLine: `C:\\Program Files\\${appName}\\${exeName}`,
        exeName,
        exePath: `c:/program files/${appName.toLowerCase()}/${exeName}`,
        hidden: false,
        isLauncher: false,
        id: appId,
        name: appName,
        pid,
        pidPath: [pid],
        processName: appName,
        start: Date.now(),
    };

    const storeAny = RunningGameStore as unknown as {
        getRunningGames: () => unknown;
        getGameForPID: (pid: number) => unknown;
    };

    const realGetRunningGames = storeAny.getRunningGames;
    const realGetGameForPID = storeAny.getGameForPID;
    if (typeof realGetRunningGames !== "function" || typeof realGetGameForPID !== "function") {
        store.log("RunningGameStore não expôs os getters esperados — pulando.");
        return;
    }

    let concluido = false;
    try {
        const realGames = realGetRunningGames.call(RunningGameStore);
        const fakeGames = [fakeGame];

        storeAny.getRunningGames = () => fakeGames;
        patches.push(() => {
            storeAny.getRunningGames = realGetRunningGames;
        });

        storeAny.getGameForPID = (pidProcurado: number) => fakeGames.find(x => x.pid === pidProcurado);
        patches.push(() => {
            storeAny.getGameForPID = realGetGameForPID;
        });

        FluxDispatcher.dispatch({
            type: "RUNNING_GAMES_CHANGE",
            removed: realGames,
            added: [fakeGame],
            games: fakeGames,
        });

        store.log(`Jogo simulado como ${appName}; aguardando heartbeats.`);
        store.log(`Espere mais ${Math.ceil((secondsNeeded - started) / 60)} min.`);

        while (!abort) {
            const ok = await aguardarHeartbeat(22_000);
            if (abort) break;
            if (!ok) {
                store.log("Heartbeat não recebido; reenviando RUNNING_GAMES_CHANGE.");
                FluxDispatcher.dispatch({
                    type: "RUNNING_GAMES_CHANGE",
                    removed: [],
                    added: [fakeGame],
                    games: fakeGames,
                });
                continue;
            }

            const progress = heartbeatProgress("PLAY_ON_DESKTOP");
            store.update({
                currentQuest: {
                    name: nomeDaQuest(q),
                    taskName: "PLAY_ON_DESKTOP",
                    progress,
                    total: secondsNeeded,
                },
            });
            store.log(`Jogo: ${progress}/${secondsNeeded}s`);

            if (progress >= secondsNeeded) {
                concluido = true;
                break;
            }
        }
    } catch (err) {
        store.log(`Erro em PLAY_ON_DESKTOP: ${String(err)}`);
    } finally {
        // SEMPRE restaura, mesmo em erro ou abort
        restaurarPatches();
        FluxDispatcher.dispatch({
            type: "RUNNING_GAMES_CHANGE",
            removed: [fakeGame],
            added: [],
            games: [],
        });
    }

    if (concluido && !abort) concluir(q, "PLAY_ON_DESKTOP");
}

/* ----- TASK: STREAM_ON_DESKTOP ------------------------------------------- */

async function jobStreamOnDesktop(q: Quest): Promise<void> {
    if (!emDesktop()) {
        store.log("STREAM_ON_DESKTOP requer o app desktop — pulando quest.");
        return;
    }

    const secondsNeeded = alvoDaQuest(q, "STREAM_ON_DESKTOP");
    const started = progressoAtual(q, "STREAM_ON_DESKTOP");
    const appId = applicationId(q, "STREAM_ON_DESKTOP");
    const pid = Math.floor(Math.random() * 30_000) + 1000;

    store.update({
        currentQuest: { name: nomeDaQuest(q), taskName: "STREAM_ON_DESKTOP", progress: started, total: secondsNeeded },
    });

    const storeAny = ApplicationStreamingStore as unknown as {
        getStreamerActiveStreamMetadata: () => unknown;
    };
    const realFunc = storeAny.getStreamerActiveStreamMetadata;
    if (typeof realFunc !== "function") {
        store.log("ApplicationStreamingStore não expôs o getter esperado — pulando.");
        return;
    }

    let concluido = false;
    try {
        storeAny.getStreamerActiveStreamMetadata = () => ({
            id: appId,
            pid,
            sourceName: null,
        });
        patches.push(() => {
            storeAny.getStreamerActiveStreamMetadata = realFunc;
        });

        store.log("Stream simulada; transmita qualquer janela em um canal de voz.");
        store.log("Lembre-se: precisa de pelo menos 1 outra pessoa na call.");

        while (!abort) {
            const ok = await aguardarHeartbeat(22_000);
            if (abort) break;
            if (!ok) {
                store.log("Sem heartbeat de stream — verifique se há alguém na call.");
                continue;
            }

            const progress = heartbeatProgress("STREAM_ON_DESKTOP");
            store.update({
                currentQuest: {
                    name: nomeDaQuest(q),
                    taskName: "STREAM_ON_DESKTOP",
                    progress,
                    total: secondsNeeded,
                },
            });
            store.log(`Stream: ${progress}/${secondsNeeded}s`);

            if (progress >= secondsNeeded) {
                concluido = true;
                break;
            }
        }
    } catch (err) {
        store.log(`Erro em STREAM_ON_DESKTOP: ${String(err)}`);
    } finally {
        restaurarPatches();
    }

    if (concluido && !abort) concluir(q, "STREAM_ON_DESKTOP");
}

/* ----- TASK: PLAY_ACTIVITY ------------------------------------------------ */

function descobrirChannelId(): string {
    try {
        const cs = ChannelStore as unknown as {
            getSortedPrivateChannels?: () => Array<{ id?: string }>;
        };
        const privado = cs.getSortedPrivateChannels?.()[0]?.id;
        if (privado) return privado;

        const gs = GuildChannelStore as unknown as {
            getAllGuilds?: () => Record<string, { VOCAL?: Array<{ channel?: { id?: string } }> }>;
        };
        const guilds = gs.getAllGuilds?.() ?? {};
        for (const g of Object.values(guilds)) {
            if (g?.VOCAL && g.VOCAL.length > 0) {
                const id = g.VOCAL[0]?.channel?.id;
                if (id) return id;
            }
        }
    } catch (err) {
        store.log(`Não foi possível resolver canal de voz: ${String(err)}`);
    }
    return "0";
}

async function jobPlayActivity(q: Quest): Promise<void> {
    const secondsNeeded = alvoDaQuest(q, "PLAY_ACTIVITY");
    const channelId = descobrirChannelId();
    // stream_key exigido pelo Discord para atividades em call
    const streamKey = `call:${channelId}:1`;
    let progress = 0;

    store.update({
        currentQuest: { name: nomeDaQuest(q), taskName: "PLAY_ACTIVITY", progress: 0, total: secondsNeeded },
    });

    while (!abort && progress < secondsNeeded) {
        try {
            // Heartbeat a cada 20s (intervalo usado pela source original):
            // mais rápido é descartado pelo servidor do Discord.
            const res = (await API.post({
                url: `/quests/${q.id}/heartbeat`,
                body: { stream_key: streamKey, terminal: false },
            })) as ApiResponse;

            progress = res.body?.progress?.PLAY_ACTIVITY?.value ?? progress + 1;
            store.update({
                currentQuest: {
                    name: nomeDaQuest(q),
                    taskName: "PLAY_ACTIVITY",
                    progress,
                    total: secondsNeeded,
                },
            });
            store.log(`Atividade: ${progress}/${secondsNeeded}s (${streamKey})`);
        } catch (err) {
            store.log(`Falha no heartbeat de atividade: ${String(err)}`);
            break; // a fila segue
        }
        if (abort) break;
        await esperar(20_000);
    }

    if (abort || progress < secondsNeeded) return;

    // heartbeat final com terminal: true encerra a atividade
    try {
        await API.post({
            url: `/quests/${q.id}/heartbeat`,
            body: { stream_key: streamKey, terminal: true },
        });
    } catch (err) {
        store.log(`Falha no heartbeat final: ${String(err)}`);
    }
    concluir(q, "PLAY_ACTIVITY");
}

/* ----- Fila principal ----------------------------------------------------- */

async function doJob(): Promise<void> {
    if (jobRunning || abort) return;
    jobRunning = true;

    try {
        fila = getQuests().filter(questElegivel);

        if (fila.length === 0) {
            store.log("Você não tem nenhuma missão incompleta!");
            store.update({ currentQuest: null });
            // O QuestsStore pode ser populado depois do startup. Sem esse
            // retry a fila pararia para sempre se a quest chegasse mais tarde.
            if (!abort) setTimeout(() => void doJob(), 30_000);
            return;
        }

        const quest = fila.pop()!;
        const task = obterTaskName(quest);
        if (!task) {
            setTimeout(() => void doJob(), 1000);
            return;
        }

        store.log(`Processando: ${nomeDaQuest(quest)} [${task}]`);

        try {
            switch (task) {
                case "WATCH_VIDEO":
                case "WATCH_VIDEO_ON_MOBILE":
                    await jobWatchVideo(quest, task);
                    break;
                case "PLAY_ON_DESKTOP":
                    await jobPlayOnDesktop(quest);
                    break;
                case "STREAM_ON_DESKTOP":
                    await jobStreamOnDesktop(quest);
                    break;
                case "PLAY_ACTIVITY":
                    await jobPlayActivity(quest);
                    break;
            }
        } catch (err) {
            // falha em uma quest não pode travar a fila
            store.log(`Erro ao processar quest: ${String(err)}`);
        } finally {
            restaurarPatches();
        }

        if (!abort) {
            store.update({ currentQuest: null });
            // ao terminar, chama doJob() de novo para a próxima da fila
            setTimeout(() => void doJob(), 1000);
        }
    } finally {
        jobRunning = false;
    }
}

/* -------------------------------------------------------------------------- */
/* 7. ProgressBar, DashboardModal, SettingsPanel                              */
/* -------------------------------------------------------------------------- */

function ProgressBar({ progress, total }: { progress: number; total: number }): React.ReactElement {
    const pct = total > 0 ? Math.min(100, Math.max(0, (progress / total) * 100)) : 0;

    return (
        <div style={{ background: "var(--background-modifier-accent)", borderRadius: 8, overflow: "hidden", height: 12 }}>
            <div
                style={{
                    width: `${pct}%`,
                    background: "var(--brand-experiment)",
                    transition: "width 0.3s",
                    height: "100%",
                }}
            />
        </div>
    );
}

function StatusLinha({ stats }: { stats: Stats }): React.ReactElement {
    return (
        <FormText>
            {stats.running ? "🟢 Rodando" : "🔴 Parado"} — {stats.completedCount} missões concluídas
        </FormText>
    );
}

function MissaoAtual({ stats }: { stats: Stats }): React.ReactElement | null {
    if (!stats.currentQuest) return null;
    const c = stats.currentQuest;

    return (
        <div style={{ marginTop: 12 }}>
            <FormText>
                <strong>{c.name}</strong> — {c.taskName}
            </FormText>
            <div style={{ marginTop: 6 }}>
                <ProgressBar progress={c.progress} total={c.total} />
            </div>
            <FormText style={{ marginTop: 4 }}>
                {c.progress}/{c.total}s
            </FormText>
        </div>
    );
}

/** Props repassadas pelo openModal ao ModalRoot (tipo interno do Discord). */
interface ModalRootProps {
    onClose: () => void;
    [chave: string]: unknown;
}

export function DashboardModal({ rootProps }: { rootProps: ModalRootProps }): React.ReactElement {
    const stats = useStats();

    return (
        <ModalRoot {...rootProps} size={ModalSize.MEDIUM}>
            <ModalHeader>AutoMissions — Dashboard</ModalHeader>
            <ModalContent>
                <CabecalhoAutor />
                <FormSection>
                    <FormTitle>Status</FormTitle>
                    <StatusLinha stats={stats} />
                    <MissaoAtual stats={stats} />
                </FormSection>

                <FormSection>
                    <FormTitle>Histórico (últimas 10)</FormTitle>
                    {stats.history.slice(0, 10).length === 0 ? (
                        <FormText>Nenhuma missão concluída ainda.</FormText>
                    ) : (
                        stats.history.slice(0, 10).map((h, i) => (
                            <FormText key={`${h.completedAt}-${i}`}>
                                {new Date(h.completedAt).toLocaleString("pt-BR")} — {h.questName} ({h.taskName})
                            </FormText>
                        ))
                    )}
                </FormSection>

                <FormSection>
                    <FormTitle>Logs</FormTitle>
                    <div
                        style={{
                            fontFamily: "monospace",
                            maxHeight: 200,
                            overflowY: "auto",
                        }}
                    >
                        {stats.logs.slice(-20).map((linha, i) => (
                            <div key={`${i}-${linha}`}>{linha}</div>
                        ))}
                    </div>
                </FormSection>
            </ModalContent>
            <ModalFooter>
                <Flex gap={8}>
                    <Button
                        variant={stats.running ? "dangerPrimary" : "primary"}
                        onClick={() => (stats.running ? stopJobs() : startJobs())}
                    >
                        {stats.running ? "Parar" : "Iniciar"}
                    </Button>
                    <Button onClick={() => rootProps.onClose()}>Fechar</Button>
                </Flex>
            </ModalFooter>
        </ModalRoot>
    );
}

/** Link do repositório e avatar do autor (PyTao). */
const AUTOR_AVATAR = "https://avatars.githubusercontent.com/u/352389315?v=4&size=64";
const AUTOR_GITHUB = "https://github.com/VascoED/AutoMissions";

function CabecalhoAutor(): React.ReactElement {
    return (
        <Flex gap={12} style={{ alignItems: "center", marginBottom: 12 }}>
            <img
                src={AUTOR_AVATAR}
                alt="Avatar do PyTao"
                width={40}
                height={40}
                style={{ borderRadius: "50%" }}
            />
            <div>
                <FormText style={{ margin: 0 }}>Feito por PyTao</FormText>
                <LinkButton href={AUTOR_GITHUB} variant="link" size="small">
                    GitHub do autor
                </LinkButton>
            </div>
        </Flex>
    );
}

export function SettingsPanel(): React.ReactElement {
    const stats = useStats();

    return (
        <>
            <CabecalhoAutor />
            <FormTitle>AutoMissions</FormTitle>
            <FormText>Conclui automaticamente as missões (Quests) do Discord com dashboard integrado.</FormText>

            <div style={{ marginTop: 12 }}>
                <StatusLinha stats={stats} />
                <MissaoAtual stats={stats} />
            </div>

            <Flex gap={8} style={{ marginTop: 16 }}>
                <Button
                    variant={stats.running ? "dangerPrimary" : "primary"}
                    onClick={() => (stats.running ? stopJobs() : startJobs())}
                >
                    {stats.running ? "Parar" : "Iniciar"}
                </Button>
                <Button onClick={() => openModal(p => <DashboardModal rootProps={p} />)}>
                    Abrir Dashboard
                </Button>
            </Flex>
        </>
    );
}

const settings = definePluginSettings({});

/* -------------------------------------------------------------------------- */
/* 8. startJobs() / stopJobs()                                                 */
/* -------------------------------------------------------------------------- */

function startJobs(): void {
    if (store.getStats().running) return;
    abort = false;
    store.update({ running: true });
    store.log("Automação iniciada.");
    void doJob();
}

function stopJobs(): void {
    abort = true;
    restaurarPatches();
    store.update({ running: false, currentQuest: null });
    store.log("Automação parada.");
}

/* -------------------------------------------------------------------------- */
/* 9. definePlugin                                                            */
/* -------------------------------------------------------------------------- */

export default definePlugin({
    name: "AutoMissions",
    description: "Conclui automaticamente missões (Quests) do Discord com dashboard integrado.",
    authors: [{ name: "SEU_NOME", id: 0n }],
    settings,
    settingsAboutComponent: SettingsPanel,
    start() {
        loadPersisted();
        store.log("Plugin carregado.");
        diagnosticar();
        store.update({ running: false });
        // Aguarda o Discord carregar os stores antes de começar
        setTimeout(startJobs, 3000);
    },
    stop() {
        abort = true;
        restaurarPatches();
        store.update({ running: false, currentQuest: null });
        store.log("Plugin descarregado.");
    }
});
