#!/usr/bin/env bash
# Fetch the files of the comparison, and write what the Python libraries answer.
#
#     comparison/references.sh FOLDER [--every N]
#
# With --every, the models get only one text of each N. Two virtual environments
# are made in FOLDER/python, one for each version of tokenizers. The trainers of
# tokenizers 1.0.1 are in Rust only: cargo builds comparison/train/ to run them.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
folder=$1
shift
mkdir -p "$folder/python"

for version in 0.23.2 1.0.1; do
	python=$folder/python/$version
	if [ ! -d "$python" ]; then
		python3 -m venv "$python"
		"$python/bin/pip" install --quiet --requirement "$here/requirements-$version.txt"
	fi
done

python3 "$here/fetch.py" "$folder"
python3 "$here/texts.py" "$folder"
# The cases of training: the words that 0.23.2 counts, and what the trainers of 1.0.1
# answer. One thread, so that the sums of Unigram are made in one order.
"$folder/python/0.23.2/bin/python" "$here/training.py" "$folder"
cargo build --quiet --release --manifest-path "$here/train/Cargo.toml"
RAYON_NUM_THREADS=1 "$here/train/target/release/train-reference" "$folder/training/cases.jsonl" "$folder/training/answers.jsonl"
# The small files come before the references: these are written for every file.
"$folder/python/0.23.2/bin/python" "$here/steps.py" "$folder"
"$folder/python/1.0.1/bin/python" "$here/steps.py" "$folder"
"$folder/python/0.23.2/bin/python" "$here/reference.py" "$folder" "$@" &
"$folder/python/1.0.1/bin/python" "$here/reference.py" "$folder" "$@"
wait $!
"$folder/python/1.0.1/bin/python" "$here/reference_tiktoken.py" "$folder"
