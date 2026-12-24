"
I find added tokens in a text: the first one from the left, and of those that start at the same place, the longest one.
"
Class {
	#name : 'TokTokenFinder',
	#superclass : 'Object',
	#instVars : [
		'trie',
		'starts',
		'tokens'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'adding' }
TokTokenFinder >> add: aToken as: codes [
	"Of two tokens with the same text, the last one is found."

	tokens add: aToken.
	trie at: codes put: tokens size.
	starts at: ((codes at: 1) bitAnd: 255) + 1 put: 1
]

{ #category : 'private' }
TokTokenFinder >> in: codes at: start do: aBlock [
	"Answer where to look on."

	| node index last found |
	node := 0.
	index := start.
	[ index <= codes size and: [ (node := trie childOf: node with: (codes at: index)) isNotNil ] ] whileTrue: [
			(trie valueOf: node) ifNotNil: [ :value |
					found := value.
					last := index ].
			index := index + 1 ].
	^ found ifNil: [ start + 1 ] ifNotNil: [ aBlock value: start value: last value: (tokens at: found) ]
]

{ #category : 'searching' }
TokTokenFinder >> in: codes do: aBlock [
	"Give each token: the index of its first and of its last character, and the token. The block answers where to look on."

	| start |
	tokens isEmpty ifTrue: [ ^ self ].
	start := 1.
	[ start <= codes size ] whileTrue: [
			start := (starts at: ((codes at: start) bitAnd: 255) + 1) = 1
				         ifTrue: [ self in: codes at: start do: aBlock ]
				         ifFalse: [ start + 1 ] ]
]

{ #category : 'initialization' }
TokTokenFinder >> initialize [

	super initialize.
	trie := TokTrie new.
	starts := ByteArray new: 256.
	tokens := OrderedCollection new
]

{ #category : 'testing' }
TokTokenFinder >> isEmpty [

	^ tokens isEmpty
]
