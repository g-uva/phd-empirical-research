#!/usr/bin/env python3
"""Validate and register the ProfInfer synthetic visualisation outputs."""

from __future__ import annotations

import hashlib
import json
import os
import platform
import socket
import sys
from datetime import datetime, timezone
from pathlib import Path


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> int:
    if len(sys.argv) != 2:
        raise SystemExit("usage: validate_outputs.py OUTPUT_DIRECTORY")
    output = Path(sys.argv[1]).resolve()
    dag = output / "synthetic-four-op_with_non_op_nodes_0-3_with_order.png"
    timeline = output / "experiments_func.json"
    if not dag.is_file() or dag.read_bytes()[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit("DAG PNG is absent or invalid")
    trace = json.loads(timeline.read_text(encoding="utf-8"))
    events = trace.get("traceEvents", [])
    if len(events) != 10:
        raise SystemExit(f"expected 10 timeline events, found {len(events)}")
    if {event.get("ph") for event in events} != {"B", "E"}:
        raise SystemExit("timeline does not contain matched begin/end phases")
    expected_names = {"llama_decode", "RMS_NORM-q_norm", "MUL_MAT-attn_q", "ADD-residual", "MUL-gate"}
    if {event.get("name") for event in events} != expected_names:
        raise SystemExit("timeline operation names differ from the fixture")
    record = {
        "schema_version": "0.1.0",
        "run_id": f"das6-slurm-{os.environ.get('SLURM_JOB_ID', 'interactive')}",
        "experiment": "experiment:profinfer-exp-0015",
        "created_at": datetime.now(timezone.utc).isoformat(),
        "environment": {
            "cluster": "DAS-6",
            "slurm_job_id": os.environ.get("SLURM_JOB_ID"),
            "node": socket.gethostname(),
            "python": platform.python_version(),
            "platform": platform.platform(),
        },
        "inputs": {
            "kind": "synthetic renderer fixture",
            "operators": ["RMS_NORM", "MUL_MAT", "ADD", "MUL"],
            "trace_events": 10,
        },
        "outputs": [
            {"type": "profdag-compatible-png", "path": str(dag), "bytes": dag.stat().st_size, "sha256": digest(dag)},
            {"type": "perfetto-trace-json", "path": str(timeline), "bytes": timeline.stat().st_size, "sha256": digest(timeline)},
        ],
        "validation": {
            "png_signature_valid": True,
            "timeline_event_count": len(events),
            "matched_begin_end_phases": True,
            "expected_operation_names": True,
        },
        "claim_boundary": "This validates only the user-space rendering code path with synthetic data; it does not reproduce paper figures or measured ProfInfer claims.",
        "status": "passed",
    }
    (output / "run.json").write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(record, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
