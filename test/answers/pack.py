"""Gibbon reads an agent's answers as JSON. The scenes here are kept as .js so people can read them. This writes the .json beside each one."""
import json, sys
from pathlib import Path
for file in Path(sys.argv[1] if len(sys.argv) > 1 else __file__).resolve().parent.glob("*/scene-*.js"):
    file.with_suffix(".json").write_text(json.dumps({"code": file.read_text()}))
