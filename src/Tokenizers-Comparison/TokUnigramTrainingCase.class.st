"
I am a case of the training comparison for Unigram. Scores are floats: each must be within one part in a million of the reference. Where scores are that close, the order of their tokens is free. The characters that get a penalty in the end are compared as a set: the reference gives them their penalties in the order of a hash set, and its runs do not agree.

	(TokTrainingCase json: aDictionary runs: theRunsOfTheReference) runOn: theTextsOfTheCorpus
"
Class {
	#name : 'TokUnigramTrainingCase',
	#superclass : 'TokTrainingCase',
	#instVars : [
		'penalized'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'testing' }
TokUnigramTrainingCase class >> is: aFloat near: anotherFloat [
	"Whether the two scores are within one part in a million."

	^ (aFloat - anotherFloat) abs <= (1.0e-6 * (aFloat abs max: anotherFloat abs))
]

{ #category : 'testing' }
TokUnigramTrainingCase class >> isForTrainer: aString [

	^ aString = 'unigram'
]

{ #category : 'comparing' }
TokUnigramTrainingCase >> comparePieces: mine with: theirs [
	"The scores one by one, then the tokens. Where scores are near, the tokens are compared as a set. The characters with a penalty, and the tokens whose scores are near theirs, make one set."

	| groups penalties |
	mine size = theirs size ifFalse: [
			problems add: ('other number of pieces: {1} in Pharo and {2} in the reference' format: {
						 mine size.
						 theirs size }).
			^ self ].
	1 to: mine size do: [ :i |
			(self class is: (mine at: i) last near: (theirs at: i) last) ifFalse: [
					problems add: ('other score at {1}: {2} in Pharo and {3} in the reference' format: {
								 i.
								 (mine at: i) printString.
								 (theirs at: i) printString }).
					^ self ] ].
	groups := self groupsOfNearScoresIn: mine.
	penalties := groups select: [ :group | group anySatisfy: [ :i | penalized includes: (mine at: i) first ] ].
	groups := (groups reject: [ :group | penalties includes: group ]) copyWith:
		          (penalties inject: OrderedCollection new into: [ :all :each |
				           all
					           addAll: each;
					           yourself ]).
	groups do: [ :group |
			(group collect: [ :i | (mine at: i) first ] as: Bag) = (group collect: [ :i | (theirs at: i) first ] as: Bag) ifFalse: [
					problems add: ('other tokens among the {1} places from {2}, whose scores are near' format: {
								 group size.
								 (group ifEmpty: [ 0 ] ifNotEmpty: [ group first ]) }).
					^ self ] ]
]

{ #category : 'comparing' }
TokUnigramTrainingCase >> compareRefusal: aString [

	(runs first includesKey: 'error') ifFalse: [ problems add: 'the Pharo library refuses: ' , aString ]
]

{ #category : 'comparing' }
TokUnigramTrainingCase >> compareWith: words [

	| training reference |
	reference := runs first.
	training := TokUnigramTraining trainer: self trainer counts: words.
	result := [ training run ]
		          on: TokError
		          do: [ :error | ^ self compareRefusal: error messageText ].
	reference at: 'panic' ifPresent: [ :message |
			notes add: 'the reference stops with a panic: ' , message.
			^ self ].
	reference at: 'error' ifPresent: [ :message |
			problems add: ('the reference refuses: {1}; the Pharo library trains' format: { message }).
			^ self ].
	penalized := training penalized asSet.
	self comparePieces: result first with: (reference at: 'pieces').
	result last = (reference at: 'unk_id') ifFalse: [
			problems add: ('other number of the unknown token: {1} in Pharo and {2} in the reference' format: {
						 result last.
						 (reference at: 'unk_id') }) ].
	self isStable ifFalse: [ notes add: ('the {1} runs of the reference give the pieces in other orders' format: { runs size }) ]
]

{ #category : 'private' }
TokUnigramTrainingCase >> configure: aTrainer [

	super configure: aTrainer.
	self options at: 'initial_alphabet' ifPresent: [ :characters | aTrainer initialAlphabet: characters ].
	self options at: 'unk_token' ifPresent: [ :token | aTrainer unknown: token ].
	self options at: 'n_sub_iterations' ifPresent: [ :count | aTrainer subIterations: count ].
	self options at: 'shrinking_factor' ifPresent: [ :factor | aTrainer shrinkingFactor: factor ].
	self options at: 'max_piece_length' ifPresent: [ :length | aTrainer maxPieceLength: length ].
	self options at: 'seed_size' ifPresent: [ :size | aTrainer seedSize: size ]
]

{ #category : 'comparing' }
TokUnigramTrainingCase >> groupsOfNearScoresIn: pieces [
	"The places of the pieces, in runs whose scores are near the first one of the run."

	| groups start |
	groups := OrderedCollection new.
	start := 1.
	[ start <= pieces size ] whileTrue: [
			| stop |
			stop := start.
			[ stop < pieces size and: [ self class is: (pieces at: stop + 1) last near: (pieces at: start) last ] ] whileTrue: [
				stop := stop + 1 ].
			groups add: (start to: stop).
			start := stop + 1 ].
	^ groups
]

{ #category : 'private' }
TokUnigramTrainingCase >> model [

	^ result ifNotNil: [ self trainer modelOf: result first unknownId: result last ]
]

{ #category : 'private' }
TokUnigramTrainingCase >> newTrainer [

	^ TokUnigramTrainer new
]
