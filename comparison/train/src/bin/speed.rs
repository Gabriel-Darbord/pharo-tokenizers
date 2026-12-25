//! Times the BPE trainer of tokenizers 1.0.1 on counts of words, for docs/speed.md.
//!
//!     RAYON_NUM_THREADS=1 speed WORDS.jsonl VOCABULARY_SIZE ORDER.jsonl ANSWER.json
//!
//! comparison/speed.sh runs it.
//!
//! Each line of WORDS is [word, count], as the Pharo library counted them. The trainer is byte
//! level, as for GPT-2: the 256 byte characters are its initial alphabet. The words go in a map
//! whose hash has fixed seeds; ORDER gets them in the order of that map, so that the Pharo library
//! can train on them in the same order. ANSWER gets the vocabulary and the merges.
//!
//! The program prints the time of the training, and the largest memory of the process before and
//! after it.

use ahash::{AHashMap, RandomState};
use compact_str::CompactString;
use serde_json::{Value, json};
use std::collections::{HashMap, HashSet};
use std::io::{BufRead, BufReader, BufWriter, Write};
use std::time::Instant;
use tk_train::BpeTrainer;

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let size: usize = args[2].parse().expect("no vocabulary size");
    let input = BufReader::new(std::fs::File::open(&args[1]).expect("no file of words"));
    let mut map: HashMap<CompactString, u64, RandomState> =
        HashMap::with_hasher(RandomState::with_seeds(1, 2, 3, 4));
    for line in input.lines() {
        let pair: Value = serde_json::from_str(&line.unwrap()).unwrap();
        *map.entry(CompactString::from(pair[0].as_str().unwrap())).or_default() +=
            pair[1].as_u64().unwrap();
    }
    let map: AHashMap<CompactString, u64> = map.into();
    let mut order = BufWriter::new(std::fs::File::create(&args[3]).expect("no file of order"));
    for (word, count) in map.iter() {
        writeln!(order, "{}", json!([word.as_str(), count])).unwrap();
    }
    drop(order);
    let trainer = BpeTrainer::builder()
        .show_progress(false)
        .vocab_size(size)
        .initial_alphabet(byte_characters())
        .build();
    let before = peak_megabytes();
    let start = Instant::now();
    let (vocab, merges, _) = trainer.do_train(&map).unwrap();
    let seconds = start.elapsed().as_secs_f64();
    let after = peak_megabytes();
    let mut vocab: Vec<(String, u32)> = vocab.into_iter().collect();
    vocab.sort_by_key(|(_, id)| *id);
    let answer = json!({ "vocab": vocab, "merges": merges });
    std::fs::write(&args[4], answer.to_string()).expect("no file of answer");
    println!(
        "{}",
        json!({
            "words": map.len(),
            "seconds": (seconds * 10.0).round() / 10.0,
            "peak_megabytes_before": before,
            "peak_megabytes_after": after
        })
    );
}

/// The 256 characters of GPT-2 for the bytes.
fn byte_characters() -> HashSet<char> {
    let mut printable: Vec<u32> = (b'!' as u32..=b'~' as u32).collect();
    printable.extend(0xA1..=0xAC);
    printable.extend(0xAE..=0xFF);
    let mut characters: HashSet<char> = printable.iter().map(|&b| char::from_u32(b).unwrap()).collect();
    let mut next = 0;
    for byte in 0..256u32 {
        if !printable.contains(&byte) {
            characters.insert(char::from_u32(256 + next).unwrap());
            next += 1;
        }
    }
    characters
}

/// The largest resident memory of the process so far.
fn peak_megabytes() -> u64 {
    let mut usage: libc::rusage = unsafe { std::mem::zeroed() };
    unsafe { libc::getrusage(libc::RUSAGE_SELF, &mut usage) };
    let peak = usage.ru_maxrss as u64;
    // macOS gives bytes, Linux kilobytes.
    let bytes = if cfg!(target_os = "macos") { peak } else { peak * 1024 };
    bytes / (1 << 20)
}
