#!/usr/bin/env python3
"""Generate a compilable AngelScript contract from AS_API/v2 headers.

The headers are the engine-side declaration of the Warfork script API. The
compile-gate uses these declarations so shipped scripts are checked against the
actual repository copy of the API, not against a hand-maintained approximation.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys

BASIC_TYPES = {
    "bool",
    "double",
    "float",
    "int",
    "int8",
    "int16",
    "int32",
    "int64",
    "uint",
    "uint8",
    "uint16",
    "uint32",
    "uint64",
    "void",
    "String",
    "Vec3",
    "array",
    "dictionary",
}


def strip_comments(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def normalize(text: str) -> str:
    return re.sub(r"\s+", " ", text.strip())


def split_params(params: str) -> list[str]:
    parts: list[str] = []
    depth = 0
    start = 0
    for index, char in enumerate(params):
        if char == "<":
            depth += 1
        elif char == ">":
            depth -= 1
        elif char == "," and depth == 0:
            parts.append(params[start:index])
            start = index + 1
    if params.strip():
        parts.append(params[start:])
    return [normalize(part) for part in parts if part.strip()]


def named_param(param: str, index: int, known_types: set[str]) -> str:
    # Handle parameters: "Entity @", "Entity @owner", "const String @+"
    match = re.match(r"^(.*?)@\+?\s*([A-Za-z_]\w*)?$", param)
    if match and "@" in param:
        base = match.group(1) + "@"
        name = match.group(2)
        return base + (name or f"a{index}")

    # Reference parameters: "const String &in", "Vec3 &out", optional name.
    match = re.match(r"^(.*?)&\s*(?:(inout|in|out)\s*)?([A-Za-z_]\w*)?$", param)
    if match and "&" in param:
        base = match.group(1) + "&"
        direction = match.group(2) or ""
        name = match.group(3)
        if name:
            return f"{base}{direction} {name}" if direction else f"{base} {name}"
        return f"{base}{direction} a{index}" if direction else f"{base} a{index}"

    # Value parameters: last identifier is the parameter name unless the text
    # only names a type ("const String", "array<Entity>").
    match = re.match(r"^(.*?)([A-Za-z_]\w*)$", param)
    if match:
        prefix = match.group(1).strip()
        last = match.group(2)
        if prefix in ("", "const") and last in known_types:
            return f"{param} a{index}"
        if prefix == "":
            return f"{param} a{index}"
        return param
    return f"{param} a{index}"


def params_with_names(params: str, known_types: set[str]) -> str:
    return ", ".join(named_param(param, index, known_types)
                     for index, param in enumerate(split_params(params), start=1))


def function_parts(signature: str) -> tuple[str, str, str] | None:
    signature = normalize(signature)
    match = re.match(r"^(.*?)\b([A-Za-z_]\w*)\s*\((.*)\)\s*$", signature)
    if not match:
        return None
    return match.group(1).strip(), match.group(2), match.group(3)


def default_return(ret_type: str) -> str:
    ret_type = ret_type.strip()
    if ret_type == "void":
        return ""
    if "@" in ret_type:
        return " return null;"
    if ret_type == "bool":
        return " return false;"
    if ret_type in {
        "int", "int8", "int16", "int32", "int64",
        "uint", "uint8", "uint16", "uint32", "uint64",
        "float", "double",
    }:
        return " return 0;"
    return f" return {ret_type}();"


def emit_class(name: str, body: str, known_types: set[str]) -> list[str]:
    raw_members: list[str] = []
    member = ""
    for line in body.splitlines():
        line = line.strip()
        if not line or line == "public:" or line.startswith("/*"):
            continue
        member += " " + line
        if ";" not in member:
            continue
        raw_members.append(normalize(member).rstrip(";"))
        member = ""

    field_names: set[str] = set()
    inferred_properties: list[tuple[str, str]] = []
    for declaration in raw_members:
        if "(" in declaration:
            match = re.match(r"^(.*?)\bget_([A-Za-z_]\w*)\s*\(\s*\)\s*const$", declaration)
            if match:
                prop_type = match.group(1).strip()
                if prop_type.startswith("const "):
                    prop_type = prop_type[len("const "):].strip()
                inferred_properties.append((prop_type, match.group(2)))
        else:
            match = re.match(r"^(.*?)([A-Za-z_]\w*)$", declaration)
            if match:
                field_names.add(match.group(2))

    declarations: list[str] = []
    for declaration in raw_members:
        if "(" in declaration and not declaration.startswith("funcdef"):
            match = re.match(r"^(.*?)\b([A-Za-z_]\w*)\s*\((.*)\)\s*(const)?$", declaration)
            if not match:
                raise ValueError(f"cannot parse method: {name}: {declaration}")
            ret, method_name, params, is_const = (
                match.group(1).strip(), match.group(2), match.group(3),
                match.group(4) or "",
            )
            params = params_with_names(params, known_types)
            suffix = " const" if is_const else ""
            declarations.append(
                f"    {ret} {method_name}({params}){suffix} "
                f"{{{default_return(ret)}}}"
            )
        else:
            match = re.match(r"^(.*?)([A-Za-z_]\w*)$", declaration)
            if not match:
                raise ValueError(f"cannot parse property: {name}: {declaration}")
            prop_type = match.group(1).strip()
            prop_name = match.group(2)
            # AngelScript has no const data members. Keep the property
            # readable under the same name as the engine API; mutability is
            # checked by runtime tests and by compiler errors on method use.
            if prop_type.startswith("const "):
                prop_type = prop_type[len("const "):].strip()
            declarations.append(f"    {prop_type} {prop_name};")

    method_names = set()
    for declaration in raw_members:
        match = re.match(r"^(.*?)\b([A-Za-z_]\w*)\s*\(", declaration)
        if match:
            method_names.add(match.group(2))
    # Native engine classes expose zero-argument get_X() functions as the
    # property x too. Script classes need a real field to support that syntax.
    for prop_type, prop_name in inferred_properties:
        if prop_name not in field_names and prop_name not in method_names:
            declarations.append(f"    {prop_type} {prop_name};")

    lines = [f"class {name} {{"]
    lines.extend(declarations)
    lines.extend(["}", ""])
    return lines


def emit_header(path: pathlib.Path, known_types: set[str]) -> list[str]:
    text = strip_comments(path.read_text(encoding="utf-8"))
    lines: list[str] = []

    for match in re.finditer(r"funcdef\s+(.*?);", text, flags=re.S):
        parts = function_parts(match.group(1))
        if not parts:
            raise ValueError(f"cannot parse funcdef in {path.name}: {match.group(1)!r}")
        ret, name, params = parts
        lines.append(
            f"funcdef {ret} {name}({params_with_names(params, known_types)});"
        )

    for match in re.finditer(
        r"typedef\s+enum\s*\{(.*?)\}\s*([A-Za-z_]\w*)\s*;", text, flags=re.S
    ):
        lines.append(f"enum {match.group(2)} {{")
        values = [normalize(value) for value in match.group(1).split(",") if value.strip()]
        for index, value in enumerate(values):
            lines.append(f"    {value}{',' if index + 1 < len(values) else ''}")
        lines.extend(["};", ""])

    for match in re.finditer(
        r"class\s+([A-Za-z_]\w*)\s*\{(.*?)\}\s*;", text, flags=re.S
    ):
        lines.extend(emit_class(match.group(1), match.group(2), known_types))

    remaining = re.sub(
        r"typedef\s+enum\s*\{.*?\}\s*\w+\s*;", "", text, flags=re.S
    )
    remaining = re.sub(r"class\s+\w+\s*\{.*?\}\s*;", "", remaining, flags=re.S)
    remaining = re.sub(r"funcdef\s+.*?;", "", remaining, flags=re.S)
    for match in re.finditer(r"([^;{}]+);", remaining, flags=re.S):
        declaration = normalize(match.group(1))
        if not declaration:
            continue
        if "(" in declaration:
            parts = function_parts(declaration)
            if not parts:
                raise ValueError(f"cannot parse global function in {path.name}: {declaration}")
            ret, name, params = parts
            lines.append(
                f"{ret} {name}({params_with_names(params, known_types)}) "
                f"{{{default_return(ret)}}}"
            )
        else:
            match = re.match(r"^(.*?)\b([A-Za-z_]\w*)$", declaration)
            if not match:
                raise ValueError(f"cannot parse global variable in {path.name}: {declaration}")
            typ = match.group(1).strip()
            name = match.group(2)
            if re.search(r"\b(int|uint|float|double|bool)", typ):
                initializer = "0"
            elif "@" in typ:
                initializer = "null"
            elif typ in ("String", "Vec3"):
                initializer = f"{typ}()"
            else:
                initializer = f"{typ}()"
            lines.append(f"{typ} {name} = {initializer};")

    lines.append("")
    return lines


def generate(api_dir: pathlib.Path, constants_only: bool = False) -> tuple[str, int]:
    headers = sorted(api_dir.glob("*.h"))
    if not headers:
        raise SystemExit(f"no API headers in {api_dir}")
    texts = {path: strip_comments(path.read_text(encoding="utf-8")) for path in headers}
    known_types = set(BASIC_TYPES)
    for text in texts.values():
        known_types.update(re.findall(r"class\s+([A-Za-z_]\w*)", text))
        known_types.update(
            re.findall(r"typedef\s+enum\s*\{.*?\}\s*([A-Za-z_]\w*)", text, flags=re.S)
        )

    lines: list[str] = []
    if constants_only:
        lines.extend([
            "// Generated constants from AS_API/v2 by tests/as/tools/generate_contract.py.",
            "// Do not edit by hand.",
            "",
        ])
        for path in headers:
            text = texts[path]
            for match in re.finditer(
                r"typedef\s+enum\s*\{(.*?)\}\s*([A-Za-z_]\w*)\s*;", text, flags=re.S
            ):
                lines.append(f"enum {match.group(2)} {{")
                values = [
                    normalize(value)
                    for value in match.group(1).split(",")
                    if value.strip()
                ]
                for index, value in enumerate(values):
                    lines.append(
                        f"    {value}{',' if index + 1 < len(values) else ''}"
                    )
                lines.extend(["};", ""])
    else:
        lines.extend([
            "// Generated from AS_API/v2 headers by tests/as/tools/generate_contract.py.",
            "// Do not edit by hand. This model is compile-only.",
            "",
        ])
        for path in headers:
            lines.append(f"// ---- {path.name} ----")
            lines.extend(emit_header(path, known_types))
    return "\n".join(lines) + "\n", sum(1 for line in lines if line.strip())


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--api", type=pathlib.Path, default=pathlib.Path("AS_API/v2"))
    parser.add_argument("--out", type=pathlib.Path)
    parser.add_argument("--constants-only", action="store_true")
    args = parser.parse_args()
    text, count = generate(args.api, args.constants_only)
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8")
    else:
        sys.stdout.write(text)
    if args.out:
        print(f"generated {count} lines from {args.api}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
