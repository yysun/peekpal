"""One-time Windows setup. Run with the installed Qwen venv's Python."""
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

# Install only the export/runtime additions alongside the pinned Qwen environment.
# Resolving a separate PyTorch distribution here could shadow the CUDA build.
PACKAGES = (
    "openvino==2026.5.1", "openvino-tokenizers==2026.5.1.0", "openvino-telemetry==2026.5.1",
    "optimum==2.3.1", "optimum-intel==2.4.1", "nncf==3.5.0", "networkx==3.6.1",
    "ninja==1.13.2", "pydot==4.0.1", "pyparsing==3.3.4", "onnx==1.24.0",
    "onnxscript==0.7.2", "onnx-ir==1.2.0", "ml-dtypes==0.7.0",
)


def setup():
    home = Path(sys.prefix).parent
    source = home / "model"
    target = home / "openvino"
    if not (source / "model.safetensors").is_file():
        raise SystemExit("Run with the PeekPal Qwen venv after installing CustomVoice.")
    if (target / "model").exists():
        print("OpenVINO model already installed.")
        return
    target.mkdir(exist_ok=True)
    lib = target / "lib"
    if not lib.exists():
        with TemporaryDirectory(dir=target) as temp:
            packages = Path(temp) / "lib"
            subprocess.run([sys.executable, "-I", "-m", "pip", "install", "--only-binary=:all:",
                            "--no-deps", "--target", str(packages), *PACKAGES], check=True)
            packages.rename(lib)

    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1",
                      OPENVINO_TELEMETRY_DISABLED="1")
    sys.path.insert(0, str(lib))
    from optimum.exporters.openvino import main_export
    from optimum.intel.openvino import OVConfig

    # A running viewer must never see a partially exported model.
    with TemporaryDirectory(dir=target) as temp:
        output = Path(temp) / "model"
        main_export(str(source), output=output, library_name="qwen3_tts", task="text-to-audio",
                    ov_config=OVConfig(dtype="fp16"), local_files_only=True)
        output.rename(target / "model")
    print("OpenVINO CPU model installed.")


if __name__ == "__main__":
    setup()
