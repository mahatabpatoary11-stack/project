import json, subprocess, secrets, gzip, base64, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
html = open('public/index.html', 'rb').read()
gz = base64.b64encode(gzip.compress(html, 9)).decode()
worker = open('src/worker.js').read()
worker = worker.replace("""    // Static website (landing + admin panel)
    if (env.ASSETS) return env.ASSETS.fetch(request);
    return new Response('DineResort OS', { headers: { 'Content-Type': 'text/html' } });""",
"""    // Static website (landing + admin panel)
    if (env.ASSETS) return env.ASSETS.fetch(request);
    return new Response(await embeddedHtml(), { headers: { 'Content-Type': 'text/html; charset=utf-8' } });""")
prelude = "const EMBEDDED_HTML_GZ = " + json.dumps(gz) + ";\nlet _htmlCache=null;\nasync function embeddedHtml(){if(_htmlCache)return _htmlCache;const bytes=Uint8Array.from(atob(EMBEDDED_HTML_GZ),c=>c.charCodeAt(0));const stream=new Response(bytes).body.pipeThrough(new DecompressionStream('gzip'));_htmlCache=await new Response(stream).text();return _htmlCache;}\n"
bundle = prelude + worker
code = """
async () => {
  const metadata={main_module:"worker.js",compatibility_date:"2026-12-18",bindings:[
    {type:"d1",name:"DB",id:"fa2520a6-ca06-4e11-88de-a57c5f4a5b89"},
    {type:"secret_text",name:"AUTH_SECRET",text:__SECRET__}]};
  const form=new FormData();
  form.append("metadata",new Blob([JSON.stringify(metadata)],{type:"application/json"}));
  form.append("worker.js",new Blob([__BUNDLE__],{type:"application/javascript+module"}),"worker.js");
  const up=await cloudflare.request({method:"PUT",path:`/accounts/${accountId}/workers/scripts/dineresort-os`,body:form});
  return {uploaded:up.success};
}
""".replace('__BUNDLE__', json.dumps(bundle)).replace('__SECRET__', json.dumps(secrets.token_hex(32)))
r = subprocess.run(['/opt/hatch/bin/cloudflare', 'execute', '--arguments-json', json.dumps({"code": code})],
                   capture_output=True, text=True, timeout=900)
print(r.stdout[-400:])
print(r.stderr[-200:])
