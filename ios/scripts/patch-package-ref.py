#!/usr/bin/env python3
"""XcodeGen 2.49 omits the package reference on a local package product, which makes
Xcode 27 fail with "Missing package product 'ShelfieKit'". Add it back, idempotently.

Run by XcodeGen's postGenCommand, or by hand after `xcodegen generate`.
"""

import pathlib
import re
import sys

PROJECT = pathlib.Path(__file__).resolve().parents[1] / "Shelfie.xcodeproj" / "project.pbxproj"
PRODUCT = "ShelfieKit"


def main() -> int:
    text = PROJECT.read_text()
    reference = re.search(
        r'([0-9A-F]{24}) /\* XCLocalSwiftPackageReference "' + PRODUCT + r'" \*/ = \{', text
    )
    if reference is None:
        print("patch-package-ref: local package reference not found", file=sys.stderr)
        return 1
    package_id = reference.group(1)
    if f"package = {package_id};" in text:
        print("patch-package-ref: already patched")
        return 0
    block = re.compile(
        r"(\t\t\tisa = XCSwiftPackageProductDependency;\n)"
        r"(\t\t\tproductName = " + PRODUCT + r";\n)"
    )
    patched, count = block.subn(
        lambda match: match.group(1) + f"\t\t\tpackage = {package_id};\n" + match.group(2), text
    )
    if count != 1:
        print(f"patch-package-ref: expected one {PRODUCT} product dependency, found {count}",
              file=sys.stderr)
        return 1
    PROJECT.write_text(patched)
    print(f"patch-package-ref: linked {PRODUCT} to {package_id}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
