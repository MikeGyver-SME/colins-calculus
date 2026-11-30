export default { async fetch(request, env) {
 const url = new URL(request.url); const path = url.pathname;
 if (!['GET','HEAD'].includes(request.method)) return new Response('Method not allowed',{status:405});
 if (['/api/lessons','/api/today','/health'].includes(path)) {
  const obj = await env.BANK.get('lessons.json'); if (!obj) return new Response('Feed not published',{status:503});
  const raw = await obj.text(); const feed = JSON.parse(raw);
  const day = new Intl.DateTimeFormat('en-CA',{timeZone:'America/Chicago',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date());
  const data = path === '/api/lessons' ? raw : JSON.stringify(path === '/health' ? {status:'ok',lessons:feed.lessons.length} : feed.lessons.filter(l=>l.date<=day).at(-1) ?? null);
  return new Response(request.method==='HEAD'?null:data,{headers:{'Content-Type':'application/json','Cache-Control':'no-cache'}});
 }
 if (!/^\/(videos|audio)\/[a-zA-Z0-9_.-]+$/.test(path)) return new Response('Not found',{status:404});
 const key=path.slice(1); const meta=await env.BANK.head(key); if(!meta) return new Response('Not found',{status:404});
 const h=new Headers({'Content-Type':path.startsWith('/videos/')?'video/mp4':'audio/mpeg','Accept-Ranges':'bytes','Content-Length':String(meta.size)});
 if(request.method==='HEAD') return new Response(null,{headers:h});
 const range=request.headers.get('Range');
 if(range){const m=/^bytes=(\d*)-(\d*)$/.exec(range); if(!m||(!m[1]&&!m[2])) return new Response(null,{status:416,headers:{'Content-Range':`bytes */${meta.size}`}}); const start=m[1]?Number(m[1]):Math.max(0,meta.size-Number(m[2])); const end=m[1]&&m[2]?Math.min(Number(m[2]),meta.size-1):meta.size-1; if(start>end||start>=meta.size) return new Response(null,{status:416,headers:{'Content-Range':`bytes */${meta.size}`}}); const obj=await env.BANK.get(key,{range:{offset:start,length:end-start+1}}); h.set('Content-Range',`bytes ${start}-${end}/${meta.size}`);h.set('Content-Length',String(end-start+1));return new Response(obj.body,{status:206,headers:h});}
 const obj=await env.BANK.get(key); return new Response(obj.body,{headers:h});
}};
