"""Replay modeled combat without mounting the game or executing third-party code."""
from pathlib import Path
import argparse
import os
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", default="godot")
    parser.add_argument("--candidate", type=Path, required=True)
    args = parser.parse_args()
    engine = shutil.which(args.engine) or str(Path(args.engine).resolve())
    with tempfile.TemporaryDirectory(prefix="minihud-director-") as directory:
        project = Path(directory)
        (project / "project.godot").write_text(
            '[application]\nconfig/name="Disposable Mini HUD fixture"\n'
            '[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
        )
        with zipfile.ZipFile(args.candidate) as vmz:
            for name in vmz.namelist():
                if name.startswith("rtv-mini-hud/") and name.endswith(".gd"):
                    filename = Path(name).name
                    if name != "rtv-mini-hud/" + filename:
                        raise SystemExit("Unexpected GDScript archive path")
                    (project / "rtv-mini-hud").mkdir(exist_ok=True)
                    (project / "rtv-mini-hud" / filename).write_bytes(vmz.read(name))
        for filename in ("FakeAI.gd", "FixtureVariant.gd", "FixtureSensor.gd"):
            shutil.copy2(ROOT / "tests/native" / filename, project / filename)
        aliases = {
            "DirectorAgentFixture.gd": "mods/AIDirector/AIDirectorAI.gd",
            "DirectorHostFixture.gd": "mods/AIDirector/AIDirectorMod.gd",
        }
        for p in (ROOT / "tests/director").glob("*.gd"):
            target = project / aliases.get(p.name, p.name)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, target)
        env = os.environ.copy()
        for key in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
            env[key] = str(project / key)
            (project / key).mkdir()
        result = subprocess.run(
            [engine, "--headless", "--path", str(project), "--script", "res://Test.gd"],
            env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30,
        )
        print(result.stdout, end="")
        records = [line for line in result.stdout.splitlines() if line.startswith("DIRECTOR_RESULT ")]
        import json
        passing = len(records) == 1 and (report := json.loads(records[0].split(" ", 1)[1]))
        if (result.returncode != 0 or not passing or report["checks"] < 1
                or report["failures"] != 0 or "ERROR:" in result.stdout):
            raise SystemExit(1)


if __name__ == "__main__":
    main()
