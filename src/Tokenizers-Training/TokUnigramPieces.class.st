"
I am the vocabulary of a Unigram model while it trains: pieces with their scores. I put the pieces of a text in a TokLattice, and the unknown token where no piece of one character fits.

	| pieces lattice |
	pieces := TokUnigramPieces pieces: { { '<UNK>'. Float nan }. { 'a'. -1.0 }. { 'ab'. -1.5 } } unknownId: 0.
	lattice := pieces latticeOf: 'abc'.
	(lattice viterbi collect: [ :each | each id ]) asArray ""#(2 0)""

This follows tk-encode/src/models/unigram/model.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokUnigramPieces',
	#superclass : 'Object',
	#instVars : [
		'pieces',
		'trie',
		'minScore',
		'unknownId'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'instance creation' }
TokUnigramPieces class >> pieces: anArray unknownId: anIntegerOrNil [
	"Each piece is an array of its text and its score."

	^ self new setPieces: anArray unknownId: anIntegerOrNil
]

{ #category : 'accessing' }
TokUnigramPieces >> latticeOf: aString [

	^ self latticeOfCodes: (TokText on: aString) codes
]

{ #category : 'accessing' }
TokUnigramPieces >> latticeOfCodes: codes [
	"Each piece at each place where the text has it, shortest first."

	| lattice unknownScore |
	lattice := TokLattice codes: codes bosId: pieces size + 1 eosId: pieces size + 2.
	unknownScore := minScore - 10.0.
	0 to: codes size - 1 do: [ :start |
			| node stop hasSingle |
			hasSingle := false.
			node := 0.
			stop := start.
			[ stop < codes size and: [ (node := trie childOf: node with: (codes at: stop + 1)) isNotNil ] ] whileTrue: [
					stop := stop + 1.
					(trie valueOf: node) ifNotNil: [ :id |
							lattice
								insert: start
								length: stop - start
								score: (pieces at: id + 1) last
								id: id.
							stop - start = 1 ifTrue: [ hasSingle := true ] ] ].
			(hasSingle not and: [ unknownId isNotNil ]) ifTrue: [
					lattice
						insert: start
						length: 1
						score: unknownScore
						id: unknownId ] ].
	^ lattice
]

{ #category : 'accessing' }
TokUnigramPieces >> minScore [
	"The lowest score that is a number."

	^ minScore
]

{ #category : 'accessing' }
TokUnigramPieces >> pieces [

	^ pieces
]

{ #category : 'initialization' }
TokUnigramPieces >> setPieces: anArray unknownId: anIntegerOrNil [

	pieces := anArray.
	unknownId := anIntegerOrNil.
	trie := TokTrie new.
	minScore := Float infinity.
	pieces withIndexDo: [ :each :i |
			trie at: (TokText on: each first) codes put: i - 1.
			each last < minScore ifTrue: [ minScore := each last ] ]
]

{ #category : 'accessing' }
TokUnigramPieces >> size [

	^ pieces size
]
