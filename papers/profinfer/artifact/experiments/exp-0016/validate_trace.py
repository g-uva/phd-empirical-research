#!/usr/bin/env python3
"""Validate the scoped ProfInfer Linux CPU trace for exp-0016."""

import argparse
import csv
import json
from collections import Counter
from pathlib import Path


EVENT_PAIRS = ((10, 15), (20, 25), (30, 35))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("run_dir", type=Path)
    args = parser.parse_args()

    trace_files = sorted(args.run_dir.glob("trace_*.csv"))
    if len(trace_files) != 1:
        raise SystemExit(f"expected one trace CSV, found {len(trace_files)}")

    counts: Counter[int] = Counter()
    pids: set[int] = set()
    with trace_files[0].open(newline="") as handle:
        for row in csv.DictReader(handle):
            counts[int(row["type"])] += 1
            pids.add(int(row["pid"]))

    metrics = json.loads((args.run_dir / "metrics.json").read_text())
    pairs_match = all(counts[start] == counts[end] > 0 for start, end in EVENT_PAIRS)
    validation = {
        "trace_rows": sum(counts.values()),
        "event_type_counts": {str(key): counts[key] for key in sorted(counts)},
        "matched_start_end_pairs": pairs_match,
        "observed_pids": sorted(pids),
        "metrics_present": all(
            key in metrics
            for key in (
                "load_time",
                "sampling_speed",
                "prefill_speed",
                "decode_speed",
                "n_output_tokens",
                "n_input_tokens",
            )
        ),
        "output_tokens": metrics.get("n_output_tokens"),
    }
    validation["passed"] = (
        validation["trace_rows"] > 0
        and validation["matched_start_end_pairs"]
        and validation["metrics_present"]
        and validation["output_tokens"] == 100
    )
    print(json.dumps(validation, indent=2, sort_keys=True))
    return 0 if validation["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
