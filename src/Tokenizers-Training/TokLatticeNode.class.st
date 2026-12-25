"
I am a node of a TokLattice: a token of the vocabulary at a place of the text, with its score, and the best way to reach me.

	(TokLatticeNode id: 3 nodeId: 2 place: 0 length: 1 score: -1.5) score ""-1.5""
"
Class {
	#name : 'TokLatticeNode',
	#superclass : 'Object',
	#instVars : [
		'id',
		'nodeId',
		'place',
		'length',
		'score',
		'previous',
		'backtraceScore'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'instance creation' }
TokLatticeNode class >> id: anId nodeId: aNodeId place: aPlace length: aLength score: aFloat [

	^ self new
		  setId: anId
		  nodeId: aNodeId
		  place: aPlace
		  length: aLength
		  score: aFloat
]

{ #category : 'accessing' }
TokLatticeNode >> backtraceScore [

	^ backtraceScore
]

{ #category : 'accessing' }
TokLatticeNode >> backtraceScore: aFloat [

	backtraceScore := aFloat
]

{ #category : 'accessing' }
TokLatticeNode >> id [
	"The number of the token in the vocabulary."

	^ id
]

{ #category : 'accessing' }
TokLatticeNode >> length [

	^ length
]

{ #category : 'accessing' }
TokLatticeNode >> nodeId [
	"The number of the node in its lattice, from 0."

	^ nodeId
]

{ #category : 'accessing' }
TokLatticeNode >> place [
	"Where the token starts, from 0."

	^ place
]

{ #category : 'accessing' }
TokLatticeNode >> previous [

	^ previous
]

{ #category : 'accessing' }
TokLatticeNode >> previous: aNode [

	previous := aNode
]

{ #category : 'accessing' }
TokLatticeNode >> score [

	^ score
]

{ #category : 'accessing' }
TokLatticeNode >> setId: anId nodeId: aNodeId place: aPlace length: aLength score: aFloat [

	id := anId.
	nodeId := aNodeId.
	place := aPlace.
	length := aLength.
	score := aFloat.
	backtraceScore := 0.0
]
