"""serve.py model.gguf port: a tiny local chat server. POST {"messages":[...], "temperature":, "max_tokens":, "n":} -> {"text", "ms"}"""
import sys, json, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from llama_cpp import Llama
m=Llama(sys.argv[1],n_ctx=int(sys.argv[3]) if len(sys.argv)>3 else 4096,n_threads=4,verbose=False)
class H(BaseHTTPRequestHandler):
    def do_POST(s):
        q=json.loads(s.rfile.read(int(s.headers["Content-Length"]))); t=time.time(); a=dict(max_tokens=q.get("max_tokens",80),temperature=q.get("temperature",.7),top_p=q.get("top_p",.95),min_p=q.get("min_p",.05),repeat_penalty=q.get("repeat_penalty",1.0),seed=q.get("seed",1),stop=q.get("stop"))
        if q.get("format"): a["response_format"]=q["format"]
        r=m.create_chat_completion(q["messages"],**a); b=json.dumps({"text":r["choices"][0]["message"]["content"],"ms":round(1000*(time.time()-t)),"in":r["usage"]["prompt_tokens"],"out":r["usage"]["completion_tokens"]},ensure_ascii=False).encode()
        s.send_response(200); s.end_headers(); s.wfile.write(b)
    def log_message(s,*a): pass
print("ready",flush=True); HTTPServer(("127.0.0.1",int(sys.argv[2])),H).serve_forever()
