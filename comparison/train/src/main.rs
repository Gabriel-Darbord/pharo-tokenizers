//! Runs the trainers of tokenizers 1.0.1 on cases written by the Pharo library.
//!
//!     train-reference CASES.jsonl ANSWERS.jsonl
//!
//! Each line of CASES is a case: {"name", "trainer", "options", "words": [[word, count], ...]}.
//! Each line of ANSWERS gives the runs of a case. A run of BPE or WordPiece gives the order in
//! which the trainer saw the words, the vocabulary and the merges. A run of WordLevel gives the
//! vocabulary. A run of Unigram gives the pieces with their scores, and the unknown id.
//!
//! The words of BPE and WordPiece are in a map whose hash has fixed seeds, so that the Pharo
//! library can see them in the same order. The trainers also make maps of their own, whose hash
//! is random: each case runs several times, to show what changes from one run to the next.
//!
//! With a prefix or a suffix, which WordPiece always has, the trainer numbers the tokens that
//! carry them in the order of the words, which is the order of the map: the numbers, and so the
//! order of equal pairs, change with the seeds. Such a case also gives "shuffled" runs, whose
//! map has random seeds as in the Python library, to show that change.
//! Unigram gets the words in the order of the case. Run it with RAYON_NUM_THREADS=1, so that its
//! sums are made in this order.
//!
//! When a trainer panics, as Unigram does on a corpus without words, the run gives the message.

use ahash::{AHashMap, AHashSet, RandomState};
use compact_str::CompactString;
use serde_json::{Value, json};
use std::collections::{HashMap, HashSet};
use std::io::{BufRead, BufReader, BufWriter, Write};
use tk_encode::models::unigram::Unigram;
use tk_encode::models::wordlevel::WordLevel;
use tk_encode::vocab::AddedToken;
use tk_train::{BpeTrainer, Trainer, UnigramTrainer, WordLevelTrainer};

const RUNS: usize = 3;
const SHUFFLED_RUNS: usize = 6;

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let cases = BufReader::new(std::fs::File::open(&args[1]).expect("no file of cases"));
    let mut out = BufWriter::new(std::fs::File::create(&args[2]).expect("no file of answers"));
    for line in cases.lines() {
        let line = line.unwrap();
        if line.trim().is_empty() {
            continue;
        }
        let case: Value = serde_json::from_str(&line).unwrap();
        let runs: Vec<Value> = (0..RUNS).map(|_| guarded_run(&case, false)).collect();
        let mut answer = json!({ "name": case["name"], "runs": runs });
        if has_affix(&case) {
            let shuffled: Vec<Value> = (0..SHUFFLED_RUNS).map(|_| guarded_run(&case, true)).collect();
            answer["shuffled"] = json!(shuffled);
        }
        writeln!(out, "{answer}").unwrap();
    }
}

fn words(case: &Value) -> Vec<(String, u64)> {
    case["words"]
        .as_array()
        .unwrap()
        .iter()
        .map(|pair| (pair[0].as_str().unwrap().to_string(), pair[1].as_u64().unwrap()))
        .collect()
}

fn special_tokens(options: &Value) -> Vec<AddedToken> {
    options["special_tokens"]
        .as_array()
        .map(|tokens| tokens.iter().map(|t| AddedToken::from(t.as_str().unwrap(), true)).collect())
        .unwrap_or_default()
}

fn alphabet(options: &Value) -> HashSet<char> {
    options["initial_alphabet"]
        .as_array()
        .map(|chars| chars.iter().map(|c| c.as_str().unwrap().chars().next().unwrap()).collect())
        .unwrap_or_default()
}

/// Whether the trainer adds a prefix or a suffix to the tokens of characters.
fn has_affix(case: &Value) -> bool {
    let options = &case["options"];
    match case["trainer"].as_str().unwrap() {
        "wordpiece" => true,
        "bpe" => options["continuing_subword_prefix"].is_string() || options["end_of_word_suffix"].is_string(),
        _ => false,
    }
}

fn guarded_run(case: &Value, shuffled: bool) -> Value {
    std::panic::set_hook(Box::new(|_| {}));
    let answer = std::panic::catch_unwind(|| run(case, shuffled));
    let _ = std::panic::take_hook();
    answer.unwrap_or_else(|payload| {
        let message = payload
            .downcast_ref::<String>()
            .cloned()
            .or_else(|| payload.downcast_ref::<&str>().map(|s| s.to_string()))
            .unwrap_or_default();
        json!({ "panic": message })
    })
}

fn run(case: &Value, shuffled: bool) -> Value {
    let options = &case["options"];
    match case["trainer"].as_str().unwrap() {
        "bpe" => bpe(case, options, None, shuffled),
        "wordpiece" => bpe(case, options, Some("##"), shuffled),
        "wordlevel" => wordlevel(case, options),
        "unigram" => unigram(case, options),
        other => panic!("unknown trainer {other}"),
    }
}

/// A run of BPE. The words go in a map with fixed seeds, or with random ones when shuffled.
fn bpe(case: &Value, options: &Value, wordpiece_prefix: Option<&str>, shuffled: bool) -> Value {
    let mut builder = BpeTrainer::builder()
        .show_progress(false)
        .special_tokens(special_tokens(options))
        .initial_alphabet(alphabet(options));
    if let Some(n) = options["vocab_size"].as_u64() {
        builder = builder.vocab_size(n as usize);
    }
    if let Some(n) = options["min_frequency"].as_u64() {
        builder = builder.min_frequency(n);
    }
    if let Some(n) = options["limit_alphabet"].as_u64() {
        builder = builder.limit_alphabet(n as usize);
    }
    if let Some(prefix) = options["continuing_subword_prefix"].as_str().or(wordpiece_prefix) {
        builder = builder.continuing_subword_prefix(prefix.to_string());
    }
    if let Some(suffix) = options["end_of_word_suffix"].as_str() {
        builder = builder.end_of_word_suffix(suffix.to_string());
    }
    if let Some(n) = options["max_token_length"].as_u64() {
        builder = builder.max_token_length(Some(n as usize));
    }
    let trainer = builder.build();
    let mut map: HashMap<CompactString, u64, RandomState> =
        HashMap::with_hasher(if shuffled { RandomState::new() } else { RandomState::with_seeds(1, 2, 3, 4) });
    for (word, count) in words(case) {
        *map.entry(CompactString::from(word)).or_default() += count;
    }
    let map: AHashMap<CompactString, u64> = map.into();
    let order: Vec<&str> = map.keys().map(|k| k.as_str()).collect();
    let (vocab, merges, _) = trainer.do_train(&map).unwrap();
    let mut vocab: Vec<(String, u32)> = vocab.into_iter().collect();
    vocab.sort_by_key(|(_, id)| *id);
    json!({ "order": order, "vocab": vocab, "merges": merges })
}

fn wordlevel(case: &Value, options: &Value) -> Value {
    let mut builder = WordLevelTrainer::builder();
    builder.show_progress(false).special_tokens(special_tokens(options));
    if let Some(n) = options["vocab_size"].as_u64() {
        builder.vocab_size(n as usize);
    }
    if let Some(n) = options["min_frequency"].as_u64() {
        builder.min_frequency(n);
    }
    let mut trainer = builder.build().unwrap();
    let words = words(case);
    let counts: HashMap<String, u64> = words.iter().cloned().collect();
    trainer
        .feed(words.iter().map(|(w, _)| w.clone()), |w| Ok(vec![w.to_string(); counts[w] as usize]))
        .unwrap();
    let mut model = WordLevel::default();
    trainer.train(&mut model).unwrap();
    let mut vocab: Vec<(String, u32)> = model.vocab().map(|(k, v)| (k.to_string(), v)).collect();
    vocab.sort_by_key(|(_, id)| *id);
    json!({ "vocab": vocab })
}

fn unigram(case: &Value, options: &Value) -> Value {
    let mut builder = UnigramTrainer::builder();
    builder
        .show_progress(false)
        .special_tokens(special_tokens(options))
        .initial_alphabet(alphabet(options).into_iter().collect::<AHashSet<char>>());
    if let Some(n) = options["vocab_size"].as_u64() {
        builder.vocab_size(n as u32);
    }
    if let Some(n) = options["n_sub_iterations"].as_u64() {
        builder.n_sub_iterations(n as u32);
    }
    if let Some(f) = options["shrinking_factor"].as_f64() {
        builder.shrinking_factor(f);
    }
    if let Some(unk) = options["unk_token"].as_str() {
        builder.unk_token(Some(unk.to_string()));
    }
    if let Some(n) = options["max_piece_length"].as_u64() {
        builder.max_piece_length(n as usize);
    }
    if let Some(n) = options["seed_size"].as_u64() {
        builder.seed_size(n as usize);
    }
    let trainer = builder.build().unwrap();
    let sentences: Vec<(String, u32)> = words(case).into_iter().map(|(w, c)| (w, c as u32)).collect();
    let mut model = Unigram::default();
    match trainer.do_train(sentences, &mut model) {
        Ok(_) => json!({ "pieces": model.vocab(), "unk_id": model.unk_id() }),
        Err(error) => json!({ "error": error.to_string() }),
    }
}
