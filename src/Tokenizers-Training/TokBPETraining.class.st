"
I am one training of a TokBPETrainer, with what it needs while it runs: the tokens, the words as lists of tokens, the count of each pair of neighbours, and a queue of the pairs with the words where each one is.

The places of an entry are a list, not a set: the changes of one word come together, so the list only has to skip a word that it has just added. The counts and places of pairs are in TokPairDictionary, whose search stays fast with these keys. docs/speed.md compares this design with another one, TokBPELoggedTraining.

	| training |
	training := TokBPETraining trainer: (TokBPETrainer new vocabularySize: 5; yourself) counts: (OrderedDictionary newFrom: { 'ab' -> 2 }).
	training run ""an Array(an OrderedCollection('a' 'b' 'ab') an OrderedCollection(#('a' 'b')))""

This is a translation of tk-train/src/trainers/bpe/mod.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokBPETraining',
	#superclass : 'Object',
	#instVars : [
		'trainer',
		'progress',
		'counts',
		'wordToId',
		'idToWord',
		'words',
		'wordCounts',
		'pairCounts',
		'whereToUpdate',
		'queue',
		'merges',
		'maxLength'
	],
	#category : 'Tokenizers-Training-BPE',
	#package : 'Tokenizers-Training',
	#tag : 'BPE'
}

{ #category : 'instance creation' }
TokBPETraining class >> trainer: aBPETrainer counts: aDictionary [

	^ self new setTrainer: aBPETrainer counts: aDictionary
]

{ #category : 'private' }
TokBPETraining >> add: anInteger to: aPair in: aWordIndex [
	"Change the count of aPair. When it grows, aWordIndex is a place for the next entry of aPair in the queue. The changes of one word come together, so a list that does not repeat its last place has each word once."

	| places |
	pairCounts at: aPair put: (pairCounts at: aPair ifAbsent: [ 0 ]) + anInteger.
	anInteger > 0 ifFalse: [ ^ self ].
	places := whereToUpdate at: aPair ifAbsentPut: [ OrderedCollection new ].
	(places isNotEmpty and: [ places last = aWordIndex ]) ifFalse: [ places addLast: aWordIndex ]
]

{ #category : 'private' }
TokBPETraining >> addAlphabet [

	self alphabet do: [ :each | self idOf: each asString ]
]

{ #category : 'accessing' }
TokBPETraining >> alphabet [
	"The characters of the words, and the initial alphabet, in the order of their code points. When there are too many, the least frequent ones are left out; among equal counts, those of the lowest code points. The Python library leaves out any of the equal ones, in the order of a hash map."

	| characters kept extra |
	characters := self alphabetCounts.
	kept := characters associations.
	extra := trainer limitAlphabet ifNil: [ 0 ] ifNotNil: [ :limit | characters size - limit max: 0 ].
	extra > 0 ifTrue: [
			kept sort: [ :a :b | a value < b value or: [ a value = b value and: [ a key asInteger <= b key asInteger ] ] ].
			kept := kept allButFirst: extra ].
	^ (kept collect: [ :each | each key ]) sort: [ :a :b | a asInteger <= b asInteger ]
]

{ #category : 'accessing' }
TokBPETraining >> alphabetCounts [
	"How many times the words have each character. The initial alphabet counts more than all."

	| alphabet |
	alphabet := Dictionary new.
	counts keysAndValuesDo: [ :word :count | word do: [ :each | alphabet at: each put: (alphabet at: each ifAbsent: [ 0 ]) + count ] ].
	trainer initialAlphabet do: [ :each | alphabet at: each put: SmallInteger maxVal ].
	^ alphabet
]

{ #category : 'private' }
TokBPETraining >> computeMerges [

	[ wordToId size >= trainer vocabularySize or: [ queue isEmpty ] ] whileFalse: [
			| top count |
			top := queue removeFirst.
			count := pairCounts at: top pair.
			top count = count
				ifTrue: [
						(count < 1 or: [ trainer minimumFrequency > count ]) ifTrue: [ ^ self ].
						self merge: top ]
				ifFalse: [
						top count: count.
						queue add: top ] ]
]

{ #category : 'private' }
TokBPETraining >> countPairs [

	words withIndexDo: [ :word :i |
			word pairsDo: [ :pair | self add: (wordCounts at: i) to: pair in: i ].
			progress step: i ].
	self queueChangedPairs
]

{ #category : 'private' }
TokBPETraining >> idOf: aString [
	"The number of a token, which becomes the next one when the token is new."

	^ wordToId at: aString ifAbsentPut: [
			  idToWord add: aString.
			  idToWord size - 1 ]
]

{ #category : 'private' }
TokBPETraining >> is: aMerge before: anotherMerge [
	"The order of the queue: the larger count first, then the smaller pair, as the Python library does."

	^ aMerge isBefore: anotherMerge
]

{ #category : 'private' }
TokBPETraining >> merge: aMerge [
	"Join the pair in the words of aMerge. The count of the pair itself does not change: the Python library leaves it so."

	| first second right replacement |
	first := TokBPEWord firstOf: aMerge pair.
	second := TokBPEWord secondOf: aMerge pair.
	right := self tokenOf: second.
	(trainer prefix isNotNil and: [ right beginsWith: trainer prefix ]) ifTrue: [ right := right allButFirst: trainer prefix size ].
	replacement := self idOf: (self tokenOf: first) , right.
	merges add: aMerge pair.
	aMerge placesDo: [ :i |
			(words at: i)
				merge: first
				with: second
				into: replacement
				maxLength: maxLength
				do: [ :pair :change | self add: change * (wordCounts at: i) to: pair in: i ] ].
	self queueChangedPairs.
	progress step: wordToId size
]

{ #category : 'private' }
TokBPETraining >> queueChangedPairs [
	"Each pair whose count grew goes into the queue, with the words where it grew."

	whereToUpdate keysAndValuesDo: [ :pair :places |
			| count |
			count := pairCounts at: pair.
			count > 0 ifTrue: [ queue add: (TokBPEMerge pair: pair count: count places: places) ] ].
	whereToUpdate := TokPairDictionary new
]

{ #category : 'running' }
TokBPETraining >> run [
	"Answer the tokens in the order of their numbers, and the merges as pairs of tokens."

	trainer specialTokens do: [ :each | self idOf: each content ].
	self addAlphabet.
	progress stage: 'Tokenize words' total: counts size do: [ self tokenizeWords ].
	progress stage: 'Count pairs' total: words size do: [ self countPairs ].
	progress stage: 'Compute merges' total: trainer vocabularySize do: [ self computeMerges ].
	^ {
		  idToWord.
		  (merges collect: [ :pair |
				   {
					   (self tokenOf: (TokBPEWord firstOf: pair)).
					   (self tokenOf: (TokBPEWord secondOf: pair)) } ]) }
]

{ #category : 'initialization' }
TokBPETraining >> setTrainer: aBPETrainer counts: aDictionary [

	trainer := aBPETrainer.
	progress := aBPETrainer progress.
	counts := aDictionary.
	wordToId := Dictionary new.
	idToWord := OrderedCollection new.
	words := OrderedCollection new: aDictionary size.
	wordCounts := OrderedCollection new: aDictionary size.
	pairCounts := TokPairDictionary new.
	whereToUpdate := TokPairDictionary new.
	queue := Heap sortBlock: [ :a :b | self is: a before: b ].
	merges := OrderedCollection new.
	maxLength := aBPETrainer maxTokenLength ifNil: [ SmallInteger maxVal ]
]

{ #category : 'private' }
TokBPETraining >> tokenOf: anId [

	^ idToWord at: anId + 1
]

{ #category : 'private' }
TokBPETraining >> tokenizeWords [
	"Each word becomes the list of its characters that the alphabet has, with the prefix and the suffix."

	| prefix suffix |
	prefix := trainer prefix.
	suffix := trainer suffix.
	counts keysAndValuesDo: [ :word :count |
			| ids |
			ids := OrderedCollection new: word size.
			word withIndexDo: [ :character :i |
					| token |
					token := character asString.
					(wordToId includesKey: token) ifTrue: [
							(i > 1 and: [ prefix isNotNil ]) ifTrue: [ token := prefix , token ].
							(i = word size and: [ suffix isNotNil ]) ifTrue: [ token := token , suffix ].
							ids add: (self idOf: token) ] ].
			words add: (TokBPEWord ids: ids).
			wordCounts add: count.
			progress step: words size ]
]
