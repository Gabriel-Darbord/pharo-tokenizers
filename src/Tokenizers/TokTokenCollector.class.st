"
I collect the tokens of one text: the number of each, its place in the original text, and the word that it is a part of. A word is what a pre-tokenizer cuts out, or an added token. Words count from 0, as in the Python library.
"
Class {
	#name : 'TokTokenCollector',
	#superclass : 'Object',
	#instVars : [
		'ids',
		'starts',
		'stops',
		'words',
		'size',
		'word'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'adding' }
TokTokenCollector >> addToken: anId of: aText from: start to: stop [

	size = ids size ifTrue: [ self grow ].
	size := size + 1.
	ids at: size put: anId.
	starts at: size put: (aText startAt: start).
	stops at: size put: (aText stopAt: stop).
	words at: size put: word
]

{ #category : 'adding' }
TokTokenCollector >> addTokens: aTokenList of: aText from: anIndex [

	| count listIds firsts lasts |
	count := aTokenList size.
	[ size + count > ids size ] whileTrue: [ self grow ].
	listIds := aTokenList ids.
	firsts := aTokenList firsts.
	lasts := aTokenList lasts.
	1 to: count do: [ :i |
			ids at: size + i put: (listIds at: i).
			starts at: size + i put: (aText startAt: anIndex + (firsts at: i) - 1).
			stops at: size + i put: (aText stopAt: anIndex + (lasts at: i) - 1).
			words at: size + i put: word ].
	size := size + count
]

{ #category : 'private' }
TokTokenCollector >> grow [

	| more |
	more := WordArray new: ids size.
	ids := ids , more.
	starts := starts , more.
	stops := stops , more.
	words := words , more
]

{ #category : 'accessing' }
TokTokenCollector >> idAt: anIndex [

	^ ids at: anIndex
]

{ #category : 'initialization' }
TokTokenCollector >> initialize [

	super initialize.
	size := 0.
	word := -1.
	ids := WordArray new: 32.
	starts := WordArray new: 32.
	stops := WordArray new: 32.
	words := WordArray new: 32
]

{ #category : 'testing' }
TokTokenCollector >> needsPlaces [

	^ true
]

{ #category : 'accessing' }
TokTokenCollector >> size [

	^ size
]

{ #category : 'accessing' }
TokTokenCollector >> startAt: anIndex [
	"How many characters of the text come before the token."

	^ starts at: anIndex
]

{ #category : 'adding' }
TokTokenCollector >> startWord [

	word := word + 1
]

{ #category : 'accessing' }
TokTokenCollector >> stopAt: anIndex [

	^ stops at: anIndex
]

{ #category : 'accessing' }
TokTokenCollector >> wordAt: anIndex [

	^ words at: anIndex
]
