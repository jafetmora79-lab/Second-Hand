// Drives a headless Chrome over its debugging port (CDP_PORT, 9533): node tools/web_drive.mjs <out.png> [steps...]
// steps: go:URL wait:sec click:x,y move:x,y rclick:x,y mdrag:x1,y1,x2,y2 key:k down:k up:k size:w,h shot:file gaps:sec fps idb putsave
import { writeFileSync } from "node:fs";
const [out, ...steps] = process.argv.slice(2);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let list; for (let i = 0; i < 60; i++) { try { list = await (await fetch("http://127.0.0.1:" + (process.env.CDP_PORT || 9533) + "/json")).json(); break; } catch { await sleep(500); } }
const ws = new WebSocket(list.find((t) => t.type === "page").webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r));
let id = 0; const pending = new Map();
const send = (method, params = {}) => new Promise((res) => { const i = ++id; pending.set(i, res); ws.send(JSON.stringify({ id: i, method, params })); });
ws.addEventListener("message", (ev) => { const m = JSON.parse(ev.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m.result); pending.delete(m.id); return; }
  if (m.method === "Runtime.consoleAPICalled") { const t = m.params.args.map((a) => a.value ?? a.description ?? "").join(" "); if (/ERROR|rror/.test(t)) console.log(t.slice(0, 200)); }
  if (m.method === "Runtime.exceptionThrown") console.log("[exception]", m.params.exceptionDetails.text); });
await send("Runtime.enable"); await send("Page.enable");
const KEYS = { c: ["KeyC", 67], Escape: ["Escape", 27], z: ["KeyZ", 90], v: ["KeyV", 86], q: ["KeyQ", 81], e: ["KeyE", 69], f: ["KeyF", 70], r: ["KeyR", 82], a: ["KeyA", 65], d: ["KeyD", 68], w: ["KeyW", 87], s: ["KeyS", 83], " ": ["Space", 32] };
const shot = async (p) => { const r = await send("Page.captureScreenshot", { format: "png" }); writeFileSync(p, Buffer.from(r.data, "base64")); };
for (const s of steps) {
  const i = s.indexOf(":"), k = i < 0 ? s : s.slice(0, i), v = i < 0 ? "" : s.slice(i + 1), n = v.split(",").map(Number);
  if (k === "go") { await send("Network.enable"); await send("Network.setCacheDisabled", { cacheDisabled: true }); await send("Page.navigate", { url: v }); await sleep(500); }
  else if (k === "wait") await sleep(n[0] * 1000);
  else if (k === "mobile") { await send("Emulation.setDeviceMetricsOverride", { width: n[0], height: n[1], deviceScaleFactor: 1, mobile: true }); await send("Emulation.setTouchEmulationEnabled", { enabled: true }); }
  else if (k === "click") { for (const type of ["mouseMoved", "mousePressed", "mouseReleased"]) { await send("Input.dispatchMouseEvent", { type, x: n[0], y: n[1], button: "left", clickCount: 1 }); await sleep(60); } }
  else if (k === "move") await send("Input.dispatchMouseEvent", { type: "mouseMoved", x: n[0], y: n[1] });
  else if (k === "mdrag") { await send("Input.dispatchMouseEvent", { type: "mouseMoved", x: n[0], y: n[1] }); await send("Input.dispatchMouseEvent", { type: "mousePressed", x: n[0], y: n[1], button: "left", buttons: 1, clickCount: 1 }); for (let j = 1; j <= 14; j++) { await sleep(40); await send("Input.dispatchMouseEvent", { type: "mouseMoved", x: n[0] + (n[2] - n[0]) * j / 14, y: n[1] + (n[3] - n[1]) * j / 14, button: "left", buttons: 1 }); } await send("Input.dispatchMouseEvent", { type: "mouseReleased", x: n[2], y: n[3], button: "left", clickCount: 1 }); }
  else if (k === "rclick") { for (const type of ["mouseMoved", "mousePressed", "mouseReleased"]) { await send("Input.dispatchMouseEvent", { type, x: n[0], y: n[1], button: "right", clickCount: 1 }); await sleep(60); } }
  else if (k === "wheel") await send("Input.dispatchMouseEvent", { type: "mouseWheel", x: n[0], y: n[1], deltaX: 0, deltaY: n[2] });
  else if (k === "tap") { await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: n[0], y: n[1] }] }); await sleep(90); await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); }
  else if (k === "key") { const [code, vk] = KEYS[v]; await send("Input.dispatchKeyEvent", { type: v.length > 1 ? "rawKeyDown" : "keyDown", key: v, code, windowsVirtualKeyCode: vk, text: v.length > 1 ? undefined : v }); await sleep(100); await send("Input.dispatchKeyEvent", { type: "keyUp", key: v, code, windowsVirtualKeyCode: vk }); }
  else if (k === "swipe") { await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: n[0], y: n[1] }] }); for (let j = 1; j <= 12; j++) { await sleep(30); await send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x: n[0] + (n[2] - n[0]) * j / 12, y: n[1] + (n[3] - n[1]) * j / 12 }] }); } await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); }
  else if (k === "press") { await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: n[0], y: n[1] }] }); await sleep(n[2] || 700); await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); }
  else if (k === "drag2") { const pts = (t) => [{ x: n[0] + (n[2] - n[0]) * t, y: n[1] + (n[3] - n[1]) * t, id: 0 }, { x: n[0] + 60 + (n[2] - n[0]) * t, y: n[1] + (n[3] - n[1]) * t, id: 1 }]; await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: pts(0) }); for (let j = 1; j <= 12; j++) { await sleep(30); await send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: pts(j / 12) }); } await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); }
  else if (k === "hold") { const [hk, ms] = v.split(","); const [code, vk] = KEYS[hk]; await send("Input.dispatchKeyEvent", { type: "keyDown", key: hk, code, windowsVirtualKeyCode: vk }); await sleep(Number(ms)); await send("Input.dispatchKeyEvent", { type: "keyUp", key: hk, code, windowsVirtualKeyCode: vk }); }
  else if (k === "idb") { const r = await send("Runtime.evaluate", { expression: "new Promise(res=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>{const s=q.result.transaction('FILE_DATA').objectStore('FILE_DATA').getAllKeys();s.onsuccess=()=>res(s.result.join(' | '))};q.onerror=()=>res('no db')})", awaitPromise: true, returnByValue: true }); console.log("idb", r.result?.value); }
  else if (k === "putsave") { const r = await send("Runtime.evaluate", { expression: "(async()=>{const b=new Uint8Array(await (await fetch('_test.save')).arrayBuffer());return await new Promise(res=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>{const t=q.result.transaction('FILE_DATA','readwrite');for(const d of ['/userfs/godot','/userfs/godot/app_userdata','/userfs/godot/app_userdata/Second Hand'])t.objectStore('FILE_DATA').put({timestamp:new Date(),mode:16895},d);t.objectStore('FILE_DATA').put({timestamp:new Date(),mode:33206,contents:b},'/userfs/godot/app_userdata/Second Hand/week.save');t.oncomplete=()=>res(b.length);t.onerror=()=>res('fail')}})})()", awaitPromise: true, returnByValue: true }); console.log("put", r.result?.value); }
  else if (k === "down" || k === "up") { const [code, vk] = KEYS[v]; await send("Input.dispatchKeyEvent", { type: k === "down" ? "keyDown" : "keyUp", key: v, code, windowsVirtualKeyCode: vk }); }
  else if (k === "gaps") { const r = await send("Runtime.evaluate", { expression: "new Promise(res=>{const g=[];let last=performance.now();const t0=last;(function f(){const n=performance.now();if(n-last>45)g.push(Math.round(n-last)+'@'+((n-t0)/1000).toFixed(1));last=n;if(n-t0<" + (n[0]*1000) + ")requestAnimationFrame(f);else res(g.join(' '))})()})", awaitPromise: true, returnByValue: true }); console.log("gaps", v + "s:", r.result?.value); }
  else if (k === "size") await send("Emulation.setDeviceMetricsOverride", { width: n[0], height: n[1], deviceScaleFactor: 1, mobile: false });
  else if (k === "shot") await shot(v);
  else if (k === "fps") { const r = await send("Runtime.evaluate", { expression: "new Promise(r=>{let n=0;const t=performance.now();(function f(){n++;if(performance.now()-t<3000)requestAnimationFrame(f);else r(n/3)})()})", awaitPromise: true }); console.log("fps", r.result?.value); }
}
await shot(out); ws.close(); process.exit(0);
