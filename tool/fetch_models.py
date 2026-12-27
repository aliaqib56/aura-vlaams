#!/usr/bin/env python3
"""
Downloads Belgian Flemish Piper VITS neural voices (Nathalie & RDH) and
Whisper Tiny multilingual int8 ASR models from Hugging Face into assets/models/
during CI build, packaging espeak-ng-data as a fast zip archive.
"""
import shutil
import zipfile
from pathlib import Path
from huggingface_hub import snapshot_download

ROOT = Path(__file__).resolve().parent.parent
MODELS_DIR = ROOT / "assets" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)


def zip_dir(src_dir: Path, out_zip: Path) -> None:
    with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for p in sorted(src_dir.rglob("*")):
            if p.is_file():
                zf.write(p, p.relative_to(src_dir).as_posix())


def main() -> None:
    tmp = ROOT / ".hf_cache"
    tmp.mkdir(exist_ok=True)

    print("1/3 Downloading Belgian Female voice (nl_BE-nathalie-medium)...")
    nat_dir = Path(
        snapshot_download(
            repo_id="csukuangfj/vits-piper-nl_BE-nathalie-medium",
            allow_patterns=[
                "nl_BE-nathalie-medium.onnx",
                "nl_BE-nathalie-medium.onnx.json",
                "tokens.txt",
                "espeak-ng-data/**",
            ],
            local_dir=str(tmp / "nathalie"),
        )
    )
    shutil.copy2(nat_dir / "nl_BE-nathalie-medium.onnx", MODELS_DIR / "nl_BE-nathalie-medium.onnx")
    if (nat_dir / "nl_BE-nathalie-medium.onnx.json").exists():
        shutil.copy2(
            nat_dir / "nl_BE-nathalie-medium.onnx.json",
            MODELS_DIR / "nl_BE-nathalie-medium.onnx.json",
        )
    shutil.copy2(nat_dir / "tokens.txt", MODELS_DIR / "nl_BE-nathalie-medium.tokens.txt")
    zip_dir(nat_dir / "espeak-ng-data", MODELS_DIR / "espeak-ng-data.zip")

    print("2/3 Downloading Belgian Male voice (nl_BE-rdh-medium)...")
    rdh_dir = Path(
        snapshot_download(
            repo_id="csukuangfj/vits-piper-nl_BE-rdh-medium",
            allow_patterns=["nl_BE-rdh-medium.onnx", "tokens.txt"],
            local_dir=str(tmp / "rdh"),
        )
    )
    shutil.copy2(rdh_dir / "nl_BE-rdh-medium.onnx", MODELS_DIR / "nl_BE-rdh-medium.onnx")
    shutil.copy2(rdh_dir / "tokens.txt", MODELS_DIR / "nl_BE-rdh-medium.tokens.txt")

    print("3/3 Downloading Whisper Tiny int8 (Dutch ASR fallback)...")
    wh_dir = Path(
        snapshot_download(
            repo_id="csukuangfj/sherpa-onnx-whisper-tiny",
            allow_patterns=["tiny-encoder.int8.onnx", "tiny-decoder.int8.onnx", "tiny-tokens.txt"],
            local_dir=str(tmp / "whisper"),
        )
    )
    shutil.copy2(wh_dir / "tiny-encoder.int8.onnx", MODELS_DIR / "tiny-encoder.int8.onnx")
    shutil.copy2(wh_dir / "tiny-decoder.int8.onnx", MODELS_DIR / "tiny-decoder.int8.onnx")
    shutil.copy2(wh_dir / "tiny-tokens.txt", MODELS_DIR / "tiny-tokens.txt")

    shutil.rmtree(tmp, ignore_errors=True)
    total_mb = sum(p.stat().st_size for p in MODELS_DIR.iterdir() if p.is_file()) / (1024 * 1024)
    print(f"Prepared assets/models/ ({total_mb:.2f} MB)")


if __name__ == "__main__":
    main()
