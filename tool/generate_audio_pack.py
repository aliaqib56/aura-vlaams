#!/usr/bin/env python3
"""
Pre-renders crisp Belgian Flemish (nl-BE) MP3 audio files for every sentence
and vocabulary item in tool/audio_texts.json during CI build.

Primary engine: Microsoft Edge Neural TTS (nl-BE-DenaNeural & nl-BE-ArnaudNeural)
Automatic local fallback: Piper nl_BE-nathalie-medium.onnx + ffmpeg -> MP3
"""
import asyncio
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

try:
    import edge_tts
except ImportError:
    edge_tts = None


ROOT = Path(__file__).resolve().parent.parent
TEXTS_FILE = ROOT / "tool" / "audio_texts.json"
AUDIO_DIR = ROOT / "assets" / "audio"
MANIFEST_FILE = AUDIO_DIR / "manifest.json"
PIPER_MODEL = ROOT / "assets" / "models" / "nl_BE-nathalie-medium.onnx"


def piper_fallback(text: str, out_mp3: Path, slow: bool) -> bool:
    if not PIPER_MODEL.exists() or not shutil.which("piper"):
        return False
    wav_tmp = out_mp3.with_suffix(".wav")
    length_scale = "1.32" if slow else "1.02"
    try:
        subprocess.run(
            [
                "piper",
                "--model",
                str(PIPER_MODEL),
                "--length_scale",
                length_scale,
                "--output_file",
                str(wav_tmp),
            ],
            input=text.encode("utf-8"),
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        if shutil.which("ffmpeg"):
            subprocess.run(
                [
                    "ffmpeg",
                    "-y",
                    "-i",
                    str(wav_tmp),
                    "-codec:a",
                    "libmp3lame",
                    "-b:a",
                    "96k",
                    str(out_mp3),
                ],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            wav_tmp.unlink(missing_ok=True)
        else:
            wav_tmp.replace(out_mp3)
        return out_mp3.exists() and out_mp3.stat().st_size > 200
    except Exception:
        wav_tmp.unlink(missing_ok=True)
        return False


async def synth_edge(text: str, voice: str, rate: str, out_mp3: Path) -> bool:
    if edge_tts is None:
        return False
    for attempt in range(2):
        try:
            comm = edge_tts.Communicate(text, voice, rate=rate)
            await asyncio.wait_for(comm.save(str(out_mp3)), timeout=20)
            if out_mp3.exists() and out_mp3.stat().st_size > 200:
                return True
        except Exception:
            await asyncio.sleep(0.6 * (attempt + 1))
    return False


async def process_item(sem: asyncio.Semaphore, item: dict, idx: int) -> tuple[str, dict]:
    item_id = item["id"]
    text = item["text"]
    cat = item.get("category", "")
    # Alternate Belgian male/female voices for natural ear training
    voice = (
        "nl-BE-ArnaudNeural"
        if (cat in ("scenario_turn", "quiz", "rule_example") and idx % 2 == 1)
        else "nl-BE-DenaNeural"
    )

    normal_rel = f"assets/audio/{item_id}_n.mp3"
    slow_rel = f"assets/audio/{item_id}_s.mp3"
    normal_path = ROOT / normal_rel
    slow_path = ROOT / slow_rel

    async with sem:
        ok_n = await synth_edge(text, voice, "+0%", normal_path)
        if not ok_n:
            ok_n = piper_fallback(text, normal_path, slow=False)

        ok_s = await synth_edge(text, voice, "-25%", slow_path)
        if not ok_s:
            ok_s = piper_fallback(text, slow_path, slow=True)

    entry = {}
    if ok_n:
        entry["normal"] = normal_rel
    if ok_s:
        entry["slow"] = slow_rel
    return text, entry


async def main() -> None:
    if not TEXTS_FILE.exists():
        print(f"Missing {TEXTS_FILE}", file=sys.stderr)
        sys.exit(1)

    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    items = json.loads(TEXTS_FILE.read_text(encoding="utf-8"))
    print(f"Synthesizing {len(items)} Belgian Flemish (nl-BE) phrase pairs...")

    sem = asyncio.Semaphore(8)
    tasks = [process_item(sem, item, i) for i, item in enumerate(items)]
    results = await asyncio.gather(*tasks)

    manifest = {text: paths for text, paths in results if paths}
    MANIFEST_FILE.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    total_bytes = sum(
        p.stat().st_size for p in AUDIO_DIR.glob("*.mp3") if p.is_file()
    )
    print(
        f"Generated {len(manifest)}/{len(items)} phrase entries "
        f"({total_bytes / (1024 * 1024):.2f} MB total MP3 audio)"
    )


if __name__ == "__main__":
    asyncio.run(main())
