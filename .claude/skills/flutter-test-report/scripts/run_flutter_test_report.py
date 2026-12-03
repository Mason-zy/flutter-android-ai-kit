#!/usr/bin/env python3
"""Run Flutter tests, filter coverage, and archive a dated report."""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path


GENERATED_COVERAGE_PATTERNS = [
    "lib/generated/*",
    "*/lib/generated/*",
    "lib/plugins/*",
    "*/lib/plugins/*",
    "debug/*",
    "*/debug/*",
    "trolls/*",
    "*/trolls/*",
    "*.g.dart",
    "*.freezed.dart",
]


@dataclass
class CoverageStats:
    files: int
    lines_found: int
    lines_hit: int

    @property
    def percent(self) -> float:
        if self.lines_found == 0:
            return 0.0
        return (self.lines_hit / self.lines_found) * 100


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run Flutter tests and archive a coverage report.",
    )
    parser.add_argument(
        "--project-root",
        required=True,
        help="Flutter project root directory.",
    )
    parser.add_argument(
        "--target",
        help="Optional test file or directory to run.",
    )
    parser.add_argument(
        "--date",
        help="Archive folder name in YYYY-MM-DD format. Defaults to the local date.",
    )
    parser.add_argument(
        "--report-root",
        help="Directory that stores dated reports. Defaults to <project-root>/coverage.",
    )
    return parser.parse_args()


def current_local_date() -> str:
    return datetime.now().astimezone().date().isoformat()


def ensure_tool(tool_name: str) -> str | None:
    return shutil.which(tool_name)


def resolve_flutter_command(project_root: Path) -> list[str]:
    has_fvmrc = (project_root / ".fvmrc").exists()
    if has_fvmrc and ensure_tool("fvm") is not None:
        return ["fvm", "flutter"]

    if ensure_tool("flutter") is not None:
        return ["flutter"]

    raise RuntimeError(
        "Could not find FVM or Flutter in PATH. Install Flutter or configure FVM first."
    )


def clean_report_dir(report_dir: Path) -> None:
    if report_dir.exists():
        shutil.rmtree(report_dir)
    report_dir.mkdir(parents=True, exist_ok=True)


def append_log(log_path: Path, message: str) -> None:
    with log_path.open("a", encoding="utf-8") as handle:
        handle.write(message)
        if not message.endswith("\n"):
            handle.write("\n")


def run_command(command: list[str], cwd: Path, log_path: Path) -> int:
    append_log(log_path, f"$ {' '.join(command)}")
    append_log(log_path, "")

    with log_path.open("a", encoding="utf-8") as handle:
        process = subprocess.Popen(
            command,
            cwd=str(cwd),
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            bufsize=1,
        )
        assert process.stdout is not None
        for line in process.stdout:
            handle.write(line)
        return process.wait()


def run_lcov_remove(raw_lcov: Path, filtered_lcov: Path, project_root: Path, log_path: Path) -> int:
    if ensure_tool("lcov") is None:
        raise RuntimeError("Could not find `lcov` in PATH, so coverage filtering cannot run.")

    command = [
        "lcov",
        "--remove",
        str(raw_lcov),
        "--ignore-errors",
        "unused",
        *GENERATED_COVERAGE_PATTERNS,
        "--output-file",
        str(filtered_lcov),
    ]
    return run_command(command, project_root, log_path)


def run_genhtml(
    filtered_lcov: Path,
    html_dir: Path,
    project_root: Path,
    log_path: Path,
) -> tuple[bool, str | None]:
    if ensure_tool("genhtml") is None:
        return False, "Could not find `genhtml` in PATH. Skipped HTML coverage generation."

    command = [
        "genhtml",
        str(filtered_lcov),
        "--output-directory",
        str(html_dir),
    ]
    exit_code = run_command(command, project_root, log_path)
    if exit_code != 0:
        return False, f"`genhtml` exited with code {exit_code}."
    return True, None


def read_coverage_stats(lcov_path: Path) -> CoverageStats:
    files = 0
    lines_found = 0
    lines_hit = 0

    with lcov_path.open("r", encoding="utf-8") as handle:
        for raw_line in handle:
            line = raw_line.strip()
            if line.startswith("SF:"):
                files += 1
            elif line.startswith("LF:"):
                lines_found += int(line[3:])
            elif line.startswith("LH:"):
                lines_hit += int(line[3:])

    return CoverageStats(files=files, lines_found=lines_found, lines_hit=lines_hit)


def format_target(target: str | None) -> str:
    return target if target else "test/"


def build_summary(
    report_dir: Path,
    test_command: list[str],
    target: str | None,
    test_exit_code: int,
    raw_lcov_exists: bool,
    filtered_lcov_exists: bool,
    raw_stats: CoverageStats | None,
    filtered_stats: CoverageStats | None,
    html_generated: bool,
    notes: list[str],
) -> str:
    artifacts = [
        f"- `test.log`: {'available' if (report_dir / 'test.log').exists() else 'missing'}",
        "- `summary.md`: available",
        f"- `lcov.raw.info`: {'available' if raw_lcov_exists else 'missing'}",
        f"- `lcov.info`: {'available' if filtered_lcov_exists else 'missing'}",
        f"- `html/index.html`: {'available' if html_generated else 'missing'}",
    ]

    coverage_lines = []
    if raw_stats is not None:
        coverage_lines.append(
            f"- Raw coverage: {raw_stats.percent:.2f}% ({raw_stats.lines_hit}/{raw_stats.lines_found}), files={raw_stats.files}"
        )
    if filtered_stats is not None:
        coverage_lines.append(
            f"- Filtered coverage: {filtered_stats.percent:.2f}% ({filtered_stats.lines_hit}/{filtered_stats.lines_found}), files={filtered_stats.files}"
        )
    if not coverage_lines:
        coverage_lines.append("- Coverage summary unavailable")

    note_lines = [f"- {note}" for note in notes] if notes else ["- None"]

    return "\n".join(
        [
            "# Flutter Test Report",
            "",
            "## Result",
            "",
            f"- Scope: `{format_target(target)}`",
            f"- Command: `{' '.join(test_command)}`",
            f"- Test exit code: `{test_exit_code}`",
            f"- Report directory: `{report_dir}`",
            "",
            "## Coverage",
            "",
            *coverage_lines,
            "",
            "## Ignored Coverage Paths",
            "",
            "- `lib/generated/**`",
            "- `lib/plugins/**`",
            "- `debug/**`",
            "- `trolls/**`",
            "- `**/*.g.dart`",
            "- `**/*.freezed.dart`",
            "",
            "## Artifacts",
            "",
            *artifacts,
            "",
            "## Notes",
            "",
            *note_lines,
            "",
        ]
    )


def validate_target(project_root: Path, target: str | None) -> str | None:
    if target is None:
        return None

    target_path = project_root / target
    if not target_path.exists():
        raise FileNotFoundError(f"Target path does not exist: {target_path}")
    return target


def main() -> int:
    args = parse_args()
    project_root = Path(args.project_root).resolve()
    if not project_root.exists():
        print(f"Project root does not exist: {project_root}", file=sys.stderr)
        return 2

    report_root = Path(args.report_root).resolve() if args.report_root else project_root / "coverage"
    archive_date = args.date or current_local_date()
    report_dir = report_root / archive_date
    log_path = report_dir / "test.log"
    summary_path = report_dir / "summary.md"
    raw_lcov_path = report_dir / "lcov.raw.info"
    filtered_lcov_path = report_dir / "lcov.info"
    html_dir = report_dir / "html"
    flutter_raw_lcov = project_root / "coverage" / "lcov.info"

    notes: list[str] = []
    raw_stats: CoverageStats | None = None
    filtered_stats: CoverageStats | None = None
    html_generated = False
    genhtml_failed = False
    test_exit_code = 1

    try:
        validated_target = validate_target(project_root, args.target)
        flutter_command = resolve_flutter_command(project_root)
        test_command = [*flutter_command, "test"]
        if validated_target:
            test_command.append(validated_target)
        test_command.append("--coverage")

        clean_report_dir(report_dir)
        append_log(log_path, f"Started at: {datetime.now().astimezone().isoformat()}")
        append_log(log_path, f"Project root: {project_root}")
        append_log(log_path, f"Archive date: {archive_date}")
        append_log(log_path, "")

        if flutter_raw_lcov.exists():
            flutter_raw_lcov.unlink()

        test_exit_code = run_command(test_command, project_root, log_path)
        if test_exit_code != 0:
            notes.append(f"`flutter test` exited with code {test_exit_code}. See `test.log` for details.")

        raw_lcov_exists = flutter_raw_lcov.exists()
        filtered_lcov_exists = False

        if raw_lcov_exists:
            shutil.copy2(flutter_raw_lcov, raw_lcov_path)
            raw_stats = read_coverage_stats(raw_lcov_path)

            lcov_exit_code = run_lcov_remove(
                raw_lcov_path,
                filtered_lcov_path,
                project_root,
                log_path,
            )
            if lcov_exit_code != 0:
                notes.append(f"`lcov --remove` exited with code {lcov_exit_code}. Filtered coverage is unavailable.")
            else:
                filtered_lcov_exists = filtered_lcov_path.exists()
                if filtered_lcov_exists:
                    filtered_stats = read_coverage_stats(filtered_lcov_path)
                    html_generated, genhtml_note = run_genhtml(
                        filtered_lcov_path,
                        html_dir,
                        project_root,
                        log_path,
                    )
                    if genhtml_note is not None:
                        notes.append(genhtml_note)
                        if "exited with code" in genhtml_note:
                            genhtml_failed = True
                else:
                    notes.append("`lcov --remove` completed but no filtered `lcov.info` was produced.")
        else:
            raw_lcov_exists = False
            filtered_lcov_exists = False
            notes.append("Flutter did not produce `coverage/lcov.info`; coverage artifacts are unavailable.")

        summary = build_summary(
            report_dir=report_dir,
            test_command=test_command,
            target=validated_target,
            test_exit_code=test_exit_code,
            raw_lcov_exists=raw_lcov_exists,
            filtered_lcov_exists=filtered_lcov_exists,
            raw_stats=raw_stats,
            filtered_stats=filtered_stats,
            html_generated=html_generated,
            notes=notes,
        )
        summary_path.write_text(summary, encoding="utf-8")

        append_log(log_path, "")
        append_log(log_path, f"Finished at: {datetime.now().astimezone().isoformat()}")

        if test_exit_code != 0:
            return test_exit_code
        if raw_lcov_exists and not filtered_lcov_exists:
            return 1
        if genhtml_failed:
            return 1
        return 0
    except Exception as error:
        report_dir.mkdir(parents=True, exist_ok=True)
        if not log_path.exists():
            log_path.touch()
        append_log(log_path, f"[fatal] {error}")
        notes.append(str(error))
        summary = build_summary(
            report_dir=report_dir,
            test_command=[],
            target=args.target,
            test_exit_code=test_exit_code,
            raw_lcov_exists=raw_lcov_path.exists(),
            filtered_lcov_exists=filtered_lcov_path.exists(),
            raw_stats=raw_stats,
            filtered_stats=filtered_stats,
            html_generated=html_generated,
            notes=notes,
        )
        summary_path.write_text(summary, encoding="utf-8")
        return 1


if __name__ == "__main__":
    sys.exit(main())
