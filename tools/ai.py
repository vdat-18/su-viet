"""Thin client for the vilao OpenAI-compatible API. Keys come from ../.env, never from the game client."""
import base64, json, os, sys, time
from pathlib import Path
import requests

ROOT = Path(__file__).resolve().parent.parent


def _load_env():
    env = {}
    p = ROOT / ".env"
    if p.exists():
        for line in p.read_text(encoding="utf-8").splitlines():
            if "=" in line and not line.startswith("#"):
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip()
    env.update({k: v for k, v in os.environ.items() if k.startswith(("KEY_", "AI_"))})
    return env


ENV = _load_env()
BASE = ENV.get("AI_BASE_URL", "https://api.vilao.ai/v1")
LLM_MODEL = ENV.get("LLM_MODEL", "glm/glm-5.3")
LLM_FAST = ENV.get("LLM_FAST", "glm/glm-5.3")  # flash model was inactive at time of writing
IMAGE_MODEL = ENV.get("IMAGE_MODEL", "gpt-image-2")
TTS_MODEL = ENV.get("TTS_MODEL", "tts-1")
EMBED_MODEL = ENV.get("EMBED_MODEL", "text-embedding-3-large")


def _hdr(kind):
    return {"Authorization": "Bearer " + ENV["KEY_" + kind], "Content-Type": "application/json"}


def llm(messages, model=None, temperature=0.4, max_tokens=3000, timeout=180):
    r = requests.post(BASE + "/chat/completions", headers=_hdr("LLM"), timeout=timeout,
                      json={"model": model or LLM_MODEL, "messages": messages,
                            "temperature": temperature, "max_tokens": max_tokens})
    if r.status_code != 200:
        raise RuntimeError("llm http %s: %s" % (r.status_code, r.text[:300]))
    msg = r.json()["choices"][0]["message"]
    return (msg.get("content") or "").strip()


def embed(texts, timeout=60):
    r = requests.post(BASE + "/embeddings", headers=_hdr("EMBEDDING"), timeout=timeout,
                      json={"model": EMBED_MODEL, "input": texts})
    r.raise_for_status()
    return [d["embedding"] for d in r.json()["data"]]


def image(prompt, out, size="1024x1024", model=None, timeout=240):
    r = requests.post(BASE + "/images/generations", headers=_hdr("IMAGE"), timeout=timeout,
                      json={"model": model or IMAGE_MODEL, "prompt": prompt, "size": size, "n": 1})
    r.raise_for_status()
    d = r.json()["data"][0]
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    if d.get("b64_json"):
        out.write_bytes(base64.b64decode(d["b64_json"]))
    elif d.get("url"):
        out.write_bytes(requests.get(d["url"], timeout=timeout).content)
    else:
        raise RuntimeError("no image in response: " + json.dumps(d)[:200])
    return out


def tts(text, out, voice="hamy.mp3", fmt="mp3", timeout=120):
    r = requests.post(BASE + "/audio/speech", headers=_hdr("TTS"), timeout=timeout,
                      json={"model": TTS_MODEL, "input": text, "voice": voice, "response_format": fmt})
    r.raise_for_status()
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(r.content)
    return out


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "llm"
    if what == "llm":
        print(llm([{"role": "user", "content": "Xin chào, trả lời một câu: Ngô Quyền là ai?"}], max_tokens=200))
    elif what == "embed":
        v = embed(["Bạch Đằng 938"])
        print(len(v[0]))
    elif what == "image":
        print(image("A flat folk-art illustration of a wooden river boat, Dong Ho woodblock style", ROOT / "tools/.cache/test.png"))
    elif what == "tts":
        print(tts("Xin chào các bạn, đây là Bạch Đằng chín trăm ba mươi tám.", ROOT / "tools/.cache/test.mp3"))
