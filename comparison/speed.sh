#!/usr/bin/env bash
# Measure a BPE training of 32,000 tokens on 100 MB of text, for docs/speed.md.
#
#     comparison/speed.sh FOLDER PHARO IMAGE
#
# PHARO is the virtual machine, and IMAGE an image with the group Comparison
# of the baseline loaded. The text is enwik8, the first 100 MB of an English
# Wikipedia of 2006 (licence of Wikipedia, GFDL), fetched into FOLDER. Each
# step runs in its own process, and /usr/bin/time gives its largest memory:
#
# 1. Pharo counts the words, in bytes as GPT-2 does, into FOLDER/words.jsonl.
# 2. The trainer of tokenizers 1.0.1 trains on them with one thread.
# 3. Each design of the Pharo library trains on them in the same order, and must
#    give the same tokens and merges.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
folder=$(mkdir -p "$1" && cd "$1" && pwd)
pharo=$2
image=$3
size=32000

if [ ! -f "$folder/text" ]; then
	curl --silent --show-error --fail --location --output "$folder/enwik8.zip" https://mattmahoney.net/dc/enwik8.zip
	unzip -q -o "$folder/enwik8.zip" -d "$folder"
	mv "$folder/enwik8" "$folder/text"
fi

# GNU time says "Maximum resident set size (kbytes)", BSD time "maximum resident set size" in bytes.
measure() {
	/usr/bin/time "$(if [ "$(uname)" = Darwin ]; then echo -l; else echo -v; fi)" "$@" 2> "$folder/time.txt"
	grep -iE "maximum resident set size|elapsed \(wall| real " "$folder/time.txt" | sed 's/^ */    /'
}

measure "$pharo" --headless "$image" eval "TokBPESpeed writeWordsIn: '$folder'"
cargo build --quiet --release --manifest-path "$here/train/Cargo.toml"
RAYON_NUM_THREADS=1 measure "$here/train/target/release/speed" "$folder/words.jsonl" "$size" "$folder/order.jsonl" "$folder/answer.json"
for design in TokBPETraining TokBPELoggedTraining; do
	measure "$pharo" --headless "$image" eval "TokBPESpeed report: '$design' in: '$folder' size: $size"
done
