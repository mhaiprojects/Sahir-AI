"""Silero VAD model path resolution (repo / env before pipecat bundle)."""

from __future__ import annotations

from pathlib import Path

import agent.vad as vad_mod


def test_find_model_prefers_models_silero(tmp_path, monkeypatch):
    silero = tmp_path / "models" / "silero" / "silero_vad.onnx"
    silero.parent.mkdir(parents=True)
    silero.write_bytes(b"onnx-placeholder")

    fake_vad = tmp_path / "agent" / "vad.py"
    fake_vad.parent.mkdir(parents=True)
    monkeypatch.setattr(vad_mod, "__file__", str(fake_vad))

    found = vad_mod._find_model()
    assert found == silero


def test_find_model_silero_env_overrides_repo(tmp_path, monkeypatch):
    repo_silero = tmp_path / "models" / "silero" / "silero_vad.onnx"
    repo_silero.parent.mkdir(parents=True)
    repo_silero.touch()

    env_path = tmp_path / "custom" / "silero_vad.onnx"
    env_path.parent.mkdir(parents=True)
    env_path.write_bytes(b"from-env")

    fake_vad = tmp_path / "agent" / "vad.py"
    fake_vad.parent.mkdir(parents=True)
    monkeypatch.setattr(vad_mod, "__file__", str(fake_vad))
    monkeypatch.setenv("SILERO_VAD_PATH", str(env_path))

    found = vad_mod._find_model()
    assert found == env_path