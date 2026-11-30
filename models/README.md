# Local model files (gitignored)

Download scripts:

| Asset | Path | Script |
|--------|------|--------|
| Silero VAD (voice WebSocket) | `models/silero/silero_vad.onnx` | `scripts/setup_silero.sh` (Docker entrypoint; MIT, not committed) |
| Piper voice | `models/piper/` | `scripts/setup_models.sh` |
| Kokoro + user lexicon | `models/kokoro/` | `scripts/setup_kokoro.sh`; copy `docs/examples/kokoro_user_lexicon.txt` → `models/kokoro/user_lexicon.txt` |
| Moonshine tiny int8 (live STT) | `models/moonshine/sherpa-onnx-moonshine-tiny-en-int8/` | `scripts/fetch_moonshine.py` |
| KWS zipformer gigaspeech (wake) | `models/kws/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01/` | `scripts/fetch_kws.py` |

Moonshine release: [sherpa-onnx-moonshine-tiny-en-int8.tar.bz2](https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-moonshine-tiny-en-int8.tar.bz2)  
SHA-256: `d5fe6ec4334fef36255b2a4010412cad4c007e33103fec62fb5d17cad88086f2`

KWS (English wake phrases): [sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2](https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2)  
SHA-256: `f170013b4716e41b62b9bfd809687c207cef798ef9bc6534d524e17af9b6561a`