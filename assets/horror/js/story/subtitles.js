// Yellow RTL Arabic subtitles (bottom centre). Rakan never speaks aloud: his lines are text only.
const el = () => document.getElementById('sub');
let timer = 0;
export function say(text, ms = 3500, speaker = '') {
  const e = el(); e.innerHTML = (speaker ? `<b>${speaker}:</b> ` : '') + text; e.classList.add('show');
  clearTimeout(timer); timer = setTimeout(() => e.classList.remove('show'), ms);
}
export function clearSub() { el().classList.remove('show'); }
