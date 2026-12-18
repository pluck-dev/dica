const task = await browser.session('portal-ref');
const { id } = await task.open('https://www.instagram.com/ux_han/reel/DgwyUz9Sgrf/');
await new Promise(r => setTimeout(r, 6000));
try { await task.click(id, 'text=더 보기'); } catch (e) {}
await new Promise(r => setTimeout(r, 1000));
const info = await task.js(id, `(() => {
  const vs = [...document.querySelectorAll('video')].map(v => ({src: v.currentSrc, dur: v.duration, w: v.videoWidth, h: v.videoHeight, r: v.getBoundingClientRect().toJSON()}));
  const res = performance.getEntriesByType('resource').map(e => e.name).filter(n => /\\.mp4/.test(n));
  return { url: location.href, vs, res: [...new Set(res.map(n => n.replace(/&bytestart=\\d+&byteend=\\d+/, '')))], text: document.body.innerText.slice(0, 5000) };
})()`);
console.log(JSON.stringify(info, null, 1));
