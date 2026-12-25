"
I am the lattice of a text for a Unigram model: every token of the vocabulary at every place where the text has it. I find the best way through the text (viterbi), the two best ones (nbest:), and how likely each token is (populateMarginal:into:). A training needs them.

	| lattice |
	lattice := TokLattice codes: (TokText on: 'ab') codes bosId: 4 eosId: 5.
	lattice insert: 0 length: 1 score: -1.0 id: 0; insert: 1 length: 1 score: -1.0 id: 1; insert: 0 length: 2 score: -1.5 id: 2.
	(lattice viterbi collect: [ :each | each id ]) asArray ""#(2)""

When two ways are as good, I keep the first one, as the Python library does: the nodes that end at a place come in the order of their start.

This is a translation of tk-encode/src/models/unigram/lattice.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokLattice',
	#superclass : 'Object',
	#instVars : [
		'codes',
		'nodes',
		'beginNodes',
		'endNodes'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'instance creation' }
TokLattice class >> codes: aWordArray bosId: anId eosId: anotherId [

	^ self new setCodes: aWordArray bosId: anId eosId: anotherId
]

{ #category : 'instance creation' }
TokLattice class >> logSumExp: x and: y init: aBoolean [
	"log (exp x + exp y), or y at first."

	| low high |
	aBoolean ifTrue: [ ^ y ].
	x > y
		ifTrue: [
				low := y.
				high := x ]
		ifFalse: [
				low := x.
				high := y ].
	^ high > (low + 50.0)
		  ifTrue: [ high ]
		  ifFalse: [ high + ((low - high) exp + 1.0) ln ]
]

{ #category : 'accessing' }
TokLattice >> bos [

	^ endNodes first first
]

{ #category : 'accessing' }
TokLattice >> codes [

	^ codes
]

{ #category : 'accessing' }
TokLattice >> eos [

	^ (beginNodes at: codes size + 1) first
]

{ #category : 'accessing' }
TokLattice >> insert: aPlace length: aLength score: aFloat id: anId [

	| node |
	node := TokLatticeNode
		        id: anId
		        nodeId: nodes size
		        place: aPlace
		        length: aLength
		        score: aFloat.
	(beginNodes at: aPlace + 1) add: node.
	(endNodes at: aPlace + aLength + 1) add: node.
	nodes add: node
]

{ #category : 'accessing' }
TokLattice >> nbest: anInteger [
	"The anInteger best ways, best first. A search from the end, which viterbi guides, as the Python library does."

	| agenda hypotheses eos |
	anInteger = 0 ifTrue: [ ^ #(  ) ].
	anInteger = 1 ifTrue: [ ^ { self viterbi } ].
	agenda := TokHypothesisHeap new.
	hypotheses := OrderedCollection new.
	eos := self eos.
	agenda push: (TokHypothesis
			 node: eos
			 next: nil
			 fx: eos score
			 gx: eos score).
	self viterbi.
	[ agenda isEmpty ] whileFalse: [
			| top node |
			top := agenda pop.
			node := top node.
			node id = self bos id
				ifTrue: [
						| hypothesis next |
						hypothesis := OrderedCollection new.
						next := top next.
						[ next next isNotNil ] whileTrue: [
								hypothesis add: next node.
								next := next next ].
						hypotheses add: hypothesis.
						hypotheses size = anInteger ifTrue: [ ^ hypotheses ] ]
				ifFalse: [
						(endNodes at: node place + 1) do: [ :left |
								agenda push: (TokHypothesis
										 node: left
										 next: top
										 fx: left backtraceScore + top gx
										 gx: left score + top gx) ].
						agenda size > 100000 ifTrue: [ agenda := agenda keep: (512 min: anInteger * 10) ] ] ].
	^ hypotheses
]

{ #category : 'accessing' }
TokLattice >> populateMarginal: aFrequency into: expected [
	"Add to expected, at the place of each token, how often it is expected in the text, times aFrequency. Answer aFrequency times the log of the likelihood of the text."

	| alpha beta z |
	alpha := Array new: nodes size withAll: 0.0.
	beta := Array new: nodes size withAll: 0.0.
	0 to: codes size do: [ :place |
			| ends |
			ends := endNodes at: place + 1.
			(beginNodes at: place + 1) do: [ :right |
					ends do: [ :left |
							alpha
								at: right nodeId + 1
								put:
								(self class
									 logSumExp: (alpha at: right nodeId + 1)
									 and: left score + (alpha at: left nodeId + 1)
									 init: left id = ends first id) ] ] ].
	codes size to: 0 by: -1 do: [ :place |
			| begins |
			begins := beginNodes at: place + 1.
			(endNodes at: place + 1) do: [ :left |
					begins do: [ :right |
							beta
								at: left nodeId + 1
								put:
								(self class
									 logSumExp: (beta at: left nodeId + 1)
									 and: right score + (beta at: right nodeId + 1)
									 init: right id = begins first id) ] ] ].
	z := alpha at: self eos nodeId + 1.
	1 to: codes size do: [ :place |
			(beginNodes at: place) do: [ :node |
					| total |
					total := (alpha at: node nodeId + 1) + node score + (beta at: node nodeId + 1) - z.
					expected at: node id + 1 put: (expected at: node id + 1) + (aFrequency * total exp) ] ].
	^ aFrequency * z
]

{ #category : 'initialization' }
TokLattice >> setCodes: aWordArray bosId: anId eosId: anotherId [

	| size bos eos |
	codes := aWordArray.
	size := codes size.
	nodes := OrderedCollection new.
	beginNodes := (0 to: size) collect: [ :each | OrderedCollection new ].
	endNodes := (0 to: size) collect: [ :each | OrderedCollection new ].
	bos := TokLatticeNode
		       id: anId
		       nodeId: 0
		       place: 0
		       length: 0
		       score: 0.0.
	eos := TokLatticeNode
		       id: anotherId
		       nodeId: 1
		       place: size
		       length: 0
		       score: 0.0.
	(beginNodes at: size + 1) add: eos.
	endNodes first add: bos.
	nodes
		add: bos;
		add: eos
]

{ #category : 'accessing' }
TokLattice >> size [

	^ codes size
]

{ #category : 'accessing' }
TokLattice >> viterbi [
	"The nodes of the best way through the text, or an empty collection when there is none."

	| results node |
	0 to: codes size do: [ :place |
			(beginNodes at: place + 1) ifEmpty: [ ^ #(  ) ].
			(beginNodes at: place + 1) do: [ :right |
					| bestScore bestNode |
					right previous: nil.
					bestScore := 0.0.
					(endNodes at: place + 1) do: [ :left |
							| score |
							score := left backtraceScore + right score.
							(bestNode isNil or: [ score > bestScore ]) ifTrue: [
									bestNode := left.
									bestScore := score ] ].
					bestNode ifNil: [ ^ #(  ) ].
					right
						previous: bestNode;
						backtraceScore: bestScore ] ].
	results := OrderedCollection new.
	node := self eos previous ifNil: [ ^ #(  ) ].
	[ node previous isNotNil ] whileTrue: [
			results addFirst: node.
			node := node previous ].
	^ results
]
