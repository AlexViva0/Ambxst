pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Temporizador de foco + tareas + historial para la "isla".
// Los datos se guardan en <config de ambxst>/focus.json (aislado en el lab).
// Control por IPC (desde terminal):
//   qs -p <shell.qml> ipc call focus start "Título" 25
//   qs -p <shell.qml> ipc call focus toggle | done | cancel | add "Tarea 16:30"
Singleton {
    id: root

    // ---- Sesión activa ----
    property string title: ""
    property string taskId: ""
    property int totalSecs: 0
    property bool running: false
    property double endsAtMs: 0       // válido si running
    property int pausedRemaining: 0   // válido si !running
    property double nowMs: Date.now()
    property bool inputFocused: false

    readonly property bool active: totalSecs > 0
    readonly property int remaining: !active ? 0 : (running ? Math.max(0, Math.ceil((endsAtMs - nowMs) / 1000)) : pausedRemaining)
    readonly property real progress: totalSecs > 0 ? 1 - remaining / totalSecs : 0
    readonly property int minutesLeft: Math.ceil(remaining / 60)
    readonly property string timeLeftText: {
        const m = Math.floor(remaining / 60), s = remaining % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }
    readonly property string endsAtText: Qt.formatTime(new Date(nowMs + remaining * 1000), "HH:mm")
    // Minutos por defecto: los del pomodoro de Ambxst
    readonly property int defaultMinutes: Math.max(1, Math.round((Config.system.pomodoro.workTime || 1500) / 60))
    property int selectedMinutes: defaultMinutes

    // ---- Datos ----
    // tasks: { id, title, time:"HH:mm"|"", color, done, doneAt, day:"yyyy-MM-dd" }
    property var tasks: []
    // sessions: { title, secs, at (ms) }
    property var sessions: []

    readonly property string todayStr: Qt.formatDate(new Date(nowMs), "yyyy-MM-dd")
    readonly property var pendingToday: tasks
        .filter(t => !t.done && (t.day === todayStr || !t.day))
        .sort((a, b) => (a.time || "99:99").localeCompare(b.time || "99:99"))
    readonly property var nextTask: pendingToday.length > 0 ? pendingToday[0] : null

    readonly property var sessionsToday: sessions.filter(s => Qt.formatDate(new Date(s.at), "yyyy-MM-dd") === todayStr)
    readonly property int focusMinutesToday: Math.round(sessionsToday.reduce((a, s) => a + s.secs, 0) / 60)

    // Minutos de foco de los últimos 7 días (más antiguo primero): [{label, minutes, today}]
    readonly property var weekStats: {
        const out = [];
        const names = ["D", "L", "M", "M", "J", "V", "S"];
        for (let i = 6; i >= 0; i--) {
            const d = new Date(nowMs - i * 86400000);
            const key = Qt.formatDate(d, "yyyy-MM-dd");
            const mins = Math.round(sessions.filter(s => Qt.formatDate(new Date(s.at), "yyyy-MM-dd") === key).reduce((a, s) => a + s.secs, 0) / 60);
            out.push({ label: names[d.getDay()], minutes: mins, today: i === 0 });
        }
        return out;
    }

    readonly property var palette: ["#7c6cf0", "#f0a23b", "#e5534b", "#3fa7f5", "#3fb950"]

    // ---- Acciones ----
    function start(newTitle, minutes, fromTaskId) {
        title = newTitle || "Foco";
        taskId = fromTaskId || "";
        totalSecs = Math.max(1, Math.round((minutes || selectedMinutes || defaultMinutes) * 60));
        nowMs = Date.now();
        endsAtMs = nowMs + totalSecs * 1000;
        running = true;
        save();
    }
    function startTask(id) {
        const t = tasks.find(x => x.id === id);
        if (t) start(t.title, selectedMinutes || defaultMinutes, t.id);
    }
    function startQuick(minutes) {
        const mins = minutes || selectedMinutes || defaultMinutes;
        if (nextTask !== null) {
            start(nextTask.title, mins, nextTask.id);
        } else {
            start("Sesión de foco", mins, "");
        }
    }
    function extend(minutes) {
        if (!active) return;
        const addSecs = Math.max(1, Math.round((minutes || 5) * 60));
        totalSecs += addSecs;
        if (running) {
            endsAtMs += addSecs * 1000;
        } else {
            pausedRemaining += addSecs;
        }
        nowMs = Date.now();
        save();
    }
    function toggle() {
        if (!active) return;
        nowMs = Date.now();
        if (running) {
            pausedRemaining = remaining;
            running = false;
        } else {
            endsAtMs = nowMs + pausedRemaining * 1000;
            running = true;
        }
        save();
    }
    function cancel() {
        running = false; totalSecs = 0; pausedRemaining = 0; title = ""; taskId = "";
        save();
    }
    // Termina la sesión: la guarda en el historial y marca la tarea como hecha.
    function done(natural) {
        if (!active) return;
        const elapsed = Math.max(60, totalSecs - remaining);
        const t = title, id = taskId, shownMins = Math.round(totalSecs / 60);
        sessions = sessions.concat([{ title: t, secs: natural ? totalSecs : elapsed, at: Date.now() }]);
        if (id !== "") completeTask(id, false);
        cancel();
        if (natural) {
            Notifications.notifyInternal({
                summary: "Sesión de foco terminada",
                body: t + " · " + shownMins + " min",
                appName: "Foco",
                replaceKey: "focus-finished"
            });
        }
        save();
    }
    function addTask(text) {
        if (!text || text.trim() === "") return;
        // Acepta "Llamar a mamá 16:30" → hora opcional al final
        let title = text.trim(), time = "";
        const m = title.match(/\s(\d{1,2}):(\d{2})$/);
        if (m) {
            time = (m[1].length === 1 ? "0" : "") + m[1] + ":" + m[2];
            title = title.replace(/\s\d{1,2}:\d{2}$/, "");
        }
        tasks = tasks.concat([{
            id: "t" + Date.now() + Math.floor(Math.random() * 1000),
            title: title, time: time,
            color: palette[tasks.length % palette.length],
            done: false, doneAt: 0, day: todayStr
        }]);
        save();
    }
    function completeTask(id, doSave) {
        tasks = tasks.map(t => t.id === id ? Object.assign({}, t, { done: true, doneAt: Date.now() }) : t);
        if (doSave !== false) save();
    }
    function removeTask(id) {
        tasks = tasks.filter(t => t.id !== id);
        save();
    }

    // ---- Persistencia ----
    property bool loaded: false
    FileView {
        id: store
        path: Config.configDir + "/../focus.json"
        onLoaded: root.restore(text())
        onLoadFailed: error => root.seedDefaults()
    }
    function seedDefaults() {
        // Primera ejecución: empieza vacío
        loaded = true;
        save();
    }
    function restore(raw) {
        try {
            const d = JSON.parse(raw);
            tasks = d.tasks || [];
            sessions = d.sessions || [];
            const a = d.active;
            if (a && a.totalSecs > 0) {
                title = a.title; taskId = a.taskId || ""; totalSecs = a.totalSecs;
                nowMs = Date.now();
                if (a.running) {
                    endsAtMs = a.endsAtMs; running = true;
                    if (endsAtMs <= nowMs) { done(true); }   // terminó mientras la shell estaba apagada
                } else {
                    pausedRemaining = a.pausedRemaining; running = false;
                }
            }
            loaded = true;
        } catch (e) {
            seedDefaults();
        }
    }
    function save() {
        if (!loaded && tasks.length === 0 && sessions.length === 0 && !active) return;
        const cutoff = Date.now() - 60 * 86400000;
        store.setText(JSON.stringify({
            tasks: tasks.filter(t => !t.done || t.doneAt > cutoff),
            sessions: sessions.filter(s => s.at > cutoff),
            active: active ? { title: title, taskId: taskId, totalSecs: totalSecs, running: running, endsAtMs: endsAtMs, pausedRemaining: pausedRemaining } : null
        }, null, 2));
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            root.nowMs = Date.now();
            if (root.remaining <= 0) root.done(true);
        }
    }
    // Refresca el reloj cada minuto aunque no haya sesión (para "hoy" y la semana)
    Timer {
        interval: 60000
        repeat: true
        running: !root.running
        onTriggered: root.nowMs = Date.now()
    }

    IpcHandler {
        target: "focus"
        function start(title: string, minutes: int): void { root.start(title, minutes); }
        function toggle(): void { root.toggle(); }
        function done(): void { root.done(false); }
        function cancel(): void { root.cancel(); }
        function extend(minutes: int): void { root.extend(minutes); }
        function add(text: string): void { root.addTask(text); }
    }
}
