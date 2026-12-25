# Licences of translated code

Some classes of the package `Tokenizers-Training` are translations of code from
other projects. Each class comment names its source, at a fixed version.

| Source | Version | Licence | Classes |
| --- | --- | --- | --- |
| [`tokenizers`](https://github.com/huggingface/tokenizers), Copyright 2018-2026 Hugging Face | 1.0.1, commit 45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a | [Apache License 2.0](tokenizers/LICENSE) | the trainers, `TokBPETraining`, `TokBPEWord`, `TokBPEMerge`, `TokUnigramTraining`, `TokUnigramPieces`, `TokLattice`, and the ported tests |
| [`esaxx-rs`](https://github.com/Narsil/esaxx-rs), Copyright 2020 Hugging Face, from [`esaxx`](https://github.com/hillbig/esaxx), Copyright 2010 Daisuke Okanohara | 0.1.10 | Apache License 2.0, and the [MIT licence of esaxx](esaxx/LICENSE) | `TokSuffixArray` |
| [`dary_heap`](https://github.com/hanmertens/dary_heap), Copyright 2016-2024 Mikail Bagishov and the Rust Project Developers | 0.3.9 | MIT or Apache License 2.0, used here under the [Apache License 2.0](tokenizers/LICENSE) | `TokHypothesisHeap` |

The translations change the code: it is written in Pharo, with its own names, and
without the parts that Pharo does not need.
