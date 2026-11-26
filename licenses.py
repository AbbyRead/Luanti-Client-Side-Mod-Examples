
#!/usr/bin/env python3

import os
from pathlib import Path
from urllib.request import Request, urlopen

LICENSE_URL = (
    "https://creativecommons.org/publicdomain/zero/1.0/legalcode.txt"
)
LICENSE_FILENAME = "LICENSE.txt"

HEADER = """Copyright (c) 2026 Abigail Read

CC0 1.0 Universal - Public Domain Dedication

This work is dedicated to the public domain under CC0 1.0 Universal,
to the fullest extent permitted by law.

Canonical URL:
https://creativecommons.org/publicdomain/zero/1.0/

The copyright notice identifies the creator/rightsholder.
CC0 waives copyright and related rights to the extent permitted by law.

============================================================

"""


def download_cc0_text():
    request = Request(
        LICENSE_URL,
        headers={"User-Agent": "CC0-License-Generator/1.0"}
    )

    with urlopen(request, timeout=30) as response:
        text = response.read().decode("utf-8")

    if "CC0 1.0 Universal" not in text:
        raise ValueError("Downloaded content does not appear to be CC0.")

    return text.strip()


def main():
    root = Path.cwd().resolve()

    print(f"Working directory: {root}")
    print("Downloading official CC0 legal text...")

    try:
        cc0_text = download_cc0_text()
    except Exception as error:
        print(f"Could not download CC0 legal text: {error}")
        return

    license_content = HEADER + cc0_text + "\n"

    created = 0
    skipped = 0
    errors = 0

    def report_access_error(error):
        nonlocal errors
        errors += 1
        print(f"Cannot access directory: {error}")

    # Traverse all subdirectories without following symlinks.
    for current_dir, subdirs, files in os.walk(
        root,
        onerror=report_access_error,
        followlinks=False
    ):
        folder = Path(current_dir)

        # Do not create a license in the working directory itself.
        if folder == root:
            continue

        license_path = folder / LICENSE_FILENAME

        # Never overwrite an existing license.
        if license_path.exists():
            skipped += 1
            print(f"Skipped (already exists): {license_path}")
            continue

        try:
            with license_path.open(
                "x",
                encoding="utf-8",
                newline="\n"
            ) as file:
                file.write(license_content)

            created += 1
            print(f"Created: {license_path.relative_to(root)}")

        except OSError as error:
            errors += 1
            print(f"Error creating {license_path}: {error}")

    print("\n========== COMPLETE ==========")
    print(f"Licenses created: {created}")
    print(f"Existing licenses skipped: {skipped}")
    print(f"Errors: {errors}")
    print("==============================")


if __name__ == "__main__":
    main()
