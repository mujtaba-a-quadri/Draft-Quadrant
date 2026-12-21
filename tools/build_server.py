#!/usr/bin/env python3
"""Build the lobby server bundle: a tiny Godot project holding only scripts/net
(no game, no art, no autoloads) plus server_main.gd, as build/draft-server.tar.gz.

    python tools/build_server.py

Copy it to the server and run server/install.sh there (see server/README.md).
"""
import os, shutil, tarfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "server")
NET = ["lobby_server.gd", "websocket_server.gd", "transport.gd", "server_main.gd"]

PROJECT = """config_version=5

[application]

config/name="Draft Quadrant lobby server"
config/features=PackedStringArray("4.7")

[display]

window/stretch/mode="disabled"

[rendering]

renderer/rendering_method="gl_compatibility"
"""


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(os.path.join(OUT, "scripts", "net"))
    with open(os.path.join(OUT, "project.godot"), "w", newline="\n") as f:
        f.write(PROJECT)
    for name in NET:
        src = os.path.join(ROOT, "scripts", "net", name)
        dst = os.path.join(OUT, name if name == "server_main.gd" else os.path.join("scripts", "net", name))
        shutil.copyfile(src, dst)
    tar_path = os.path.join(ROOT, "build", "draft-server.tar.gz")
    with tarfile.open(tar_path, "w:gz") as tar:
        tar.add(OUT, arcname="server")
    print("built", tar_path, os.path.getsize(tar_path), "bytes")


if __name__ == "__main__":
    main()
