"
I train a TokWordPiece model, as the WordPieceTrainer of the Python library does: I train a BPE whose tokens inside a word start with ##, and keep only its vocabulary.

	| tokenizer |
	tokenizer := TokTokenizer new preTokenizer: TokPreTokenizer bert; yourself.
	(TokWordPieceTrainer new vocabularySize: 20; specialTokens: #( '[UNK]' ); yourself) train: tokenizer on: #( 'low lower lowest' ).
	(tokenizer encode: 'slow') tokens ""#('[UNK]')""

unknown names the token for a word that the vocabulary cannot write; it is [UNK] at first. longestWord is the most characters of a word that the model cuts: a longer word is unknown.

This follows tk-train/src/trainers/wordpiece.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokWordPieceTrainer',
	#superclass : 'TokBPETrainer',
	#instVars : [
		'unknown',
		'longestWord'
	],
	#category : 'Tokenizers-Training-BPE',
	#package : 'Tokenizers-Training',
	#tag : 'BPE'
}

{ #category : 'initialization' }
TokWordPieceTrainer >> initialize [

	super initialize.
	prefix := '##'.
	unknown := '[UNK]'.
	longestWord := 100
]

{ #category : 'accessing' }
TokWordPieceTrainer >> longestWord [

	^ longestWord
]

{ #category : 'initialization' }
TokWordPieceTrainer >> longestWord: anIntegerOrNil [

	longestWord := anIntegerOrNil
]

{ #category : 'training' }
TokWordPieceTrainer >> modelOf: tokens merges: merges [
	"The merges have no meaning for WordPiece."

	^ TokWordPiece
		  vocabulary: (TokVocabulary fromStrings: tokens)
		  unknown: unknown
		  prefix: (prefix ifNil: [ '##' ])
		  longestWord: longestWord
]

{ #category : 'accessing' }
TokWordPieceTrainer >> unknown [

	^ unknown
]

{ #category : 'initialization' }
TokWordPieceTrainer >> unknown: aString [

	unknown := aString
]
