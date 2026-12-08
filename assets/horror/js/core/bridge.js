// Flutter bridge. In the app, flutter_inappwebview injects window.flutter_inappwebview and Flutter registers
//   controller.addJavaScriptHandler(handlerName: 'gameResult', callback: (args) => Navigator.pop(context, args.first))
// The game calls gameResult({result:'win'|'lose'|'quit', reachedTime:'h:mm'}). Flutter then returns to the leaderboard.
let ready = !!(window.flutter_inappwebview && window.flutter_inappwebview.callHandler);
const queue = [];
window.addEventListener('flutterInAppWebViewPlatformReady', () => { ready = true; while (queue.length) send(queue.shift()); });
function send(payload) {
  try { return window.flutter_inappwebview.callHandler('gameResult', payload); } catch (e) { console.warn('[bridge] callHandler failed', e); }
}
export function gameResult(result, reachedTime) {
  const payload = { result, reachedTime: reachedTime || null };
  console.log('[bridge] gameResult', JSON.stringify(payload));
  if (window.flutter_inappwebview && window.flutter_inappwebview.callHandler) return send(payload);
  if (!ready) queue.push(payload);
}
// Test stub: ?stub=1 (or tests) installs a fake flutter_inappwebview that records calls in window.__bridgeLog.
export function installStub() {
  window.__bridgeLog = [];
  window.flutter_inappwebview = { callHandler: (name, ...args) => { window.__bridgeLog.push({ name, args }); return Promise.resolve(true); } };
  ready = true; window.dispatchEvent(new Event('flutterInAppWebViewPlatformReady'));
}
