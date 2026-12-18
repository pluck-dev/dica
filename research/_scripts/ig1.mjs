console.log(JSON.stringify(await browser.profiles()));
const task = await browser.session('portal-ref');
const { id } = await task.open('https://www.instagram.com/share/Jq5B_aKcL');
await new Promise(r => setTimeout(r, 6000));
const info = await task.js(id, `(() => {
  const v = document.querySelector('video');
  const metas = [...document.querySelectorAll('meta')].map(m => (m.getAttribute('property')||m.getAttribute('name')||'') + '=' + (m.content||'').slice(0,400)).filter(s=>/og:|description/.test(s));
  return { url: location.href, title: document.title, vsrc: v && (v.currentSrc || v.src), dur: v && v.duration, metas, text: document.body.innerText.slice(0, 3000) };
})()`);
console.log(JSON.stringify(info, null, 1));
await task.screenshot(id, 'D:/dev/work/dica/research/portal_ref/page.png');
