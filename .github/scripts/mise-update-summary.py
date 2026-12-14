import subprocess
import sys
import tomllib
from pathlib import Path


def versions_by_tool(content):
    return {
        name: ", ".join(sorted({entry["version"] for entry in entries}))
        for name, entries in tomllib.loads(content).get("tools", {}).items()
    }


def main():
    print("Refresh the pinned development and CI tools managed by mise.")
    for path in sys.argv[1:]:
        previous = subprocess.check_output(
            ["git", "show", f"HEAD:{path}"], encoding="utf-8"
        )
        before = versions_by_tool(previous)
        after = versions_by_tool(Path(path).read_text(encoding="utf-8"))
        changes = [
            f"- `{name}`: `{before.get(name, 'not locked')}` → `{after.get(name, 'not locked')}`"
            for name in sorted(before.keys() | after.keys())
            if before.get(name) != after.get(name)
        ]
        if changes:
            print(f"\n**`{path}`**\n")
            print("\n".join(changes))


if __name__ == "__main__":
    main()
