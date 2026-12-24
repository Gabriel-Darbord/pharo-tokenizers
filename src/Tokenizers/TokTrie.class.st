"
I hold strings as a tree of characters, so that all the ones that start at a place of a text are found in one walk.

A node is a number, and 0 is the root. My values are positive integers or 0.

	| trie node |
	trie := TokTrie new.
	trie at: (TokText on: 'low') codes put: 7.
	node := trie childOf: 0 with: $l asInteger.
	trie valueOf: node ""nil""
"
Class {
	#name : 'TokTrie',
	#superclass : 'Object',
	#instVars : [
		'children',
		'values',
		'nodes'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'accessing' }
TokTrie >> addChildOf: aNode with: aCodePoint [
	"Answer the node, made when it is not there."

	^ (children at: aNode with: aCodePoint) ifNil: [
			  | node |
			  node := nodes.
			  children at: aNode with: aCodePoint put: node.
			  nodes := nodes + 1.
			  nodes > values size ifTrue: [ values := values , (WordArray new: values size) ].
			  node ]
]

{ #category : 'adding' }
TokTrie >> addVocabulary: aVocabulary [
	"Each token with its number."

	aVocabulary bytesAndIdsDo: [ :bytes :start :stop :id |
			| node |
			node := 0.
			TokUTF8
				codesIn: bytes
				from: start
				to: stop
				do: [ :code | node := self addChildOf: node with: code ].
			self valueOf: node put: id ]
]

{ #category : 'accessing' }
TokTrie >> at: codes [
	"The value of a whole string, or nil."

	^ (self nodeOf: codes from: 1 to: codes size) ifNotNil: [ :node | self valueOf: node ]
]

{ #category : 'accessing' }
TokTrie >> at: codes put: anInteger [

	| node |
	node := 0.
	1 to: codes size do: [ :i | node := self addChildOf: node with: (codes at: i) ].
	self valueOf: node put: anInteger
]

{ #category : 'accessing' }
TokTrie >> childOf: aNode with: aCodePoint [
	"Answer nil when no string goes on this way."

	^ children at: aNode with: aCodePoint
]

{ #category : 'initialization' }
TokTrie >> initialize [

	super initialize.
	children := TokPairTable new: 64.
	values := WordArray new: 64.
	nodes := 1
]

{ #category : 'accessing' }
TokTrie >> nodeOf: codes from: start to: stop [

	| node |
	node := 0.
	start to: stop do: [ :i | node := (children at: node with: (codes at: i)) ifNil: [ ^ nil ] ].
	^ node
]

{ #category : 'accessing' }
TokTrie >> valueOf: aNode [
	"The value of the string that ends at a node, or nil."

	| value |
	value := values at: aNode + 1.
	^ value = 0 ifFalse: [ value - 1 ]
]

{ #category : 'accessing' }
TokTrie >> valueOf: aNode put: anInteger [

	values at: aNode + 1 put: anInteger + 1
]
