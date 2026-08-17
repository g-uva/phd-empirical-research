# Original EnergAIzer source snapshot

- Canonical repository: <https://github.com/kyungmi-lee/energaizer-ispass26-artifact>
- Default branch observed: `main`
- Pinned revision: `c816608e154cbdb441d4ab5a78242f5350021476`
- Snapshot: `energaizer-ispass26-artifact-c816608e.zip`
- Snapshot SHA-256: `f4a57c6588e072adbc2e498adaec213355ba25f19efcd8cf734866371a0cce72`
- Snapshot method: deterministic `git archive --format=zip` with prefix
  `energaizer-ispass26-artifact-c816608e/`
- Licence: MIT, preserved in the snapshot and flattened artifact
- Citation metadata: no `CITATION.cff` or equivalent file was present

The upstream repository contains one Git submodule declaration:
`database/code/cublas/3rdParty/argparse`, pointing to
<https://github.com/p-ranav/argparse.git> at
`d924b84eba1f0f0adf38b20b7b4829f6f65b6570`. Its contents are not embedded in
the snapshot or flattened artifact. Clone it separately at the pinned revision
only when exercising the fresh-database path.

The pre-collected database and NeuSight weights are downloaded from Google
Drive by `misc/download_files.sh`; the upstream documentation does not publish
their checksums. They are therefore external inputs rather than part of this
source snapshot.
