"
I am the other design of a BPE training that docs/speed.md measures. TokBPETraining gives each entry of its queue the list of its places; I keep one list of places for each pair, which only grows, and an entry knows a part of it. A word where the pair is gone stays in the list, and the merge finds nothing there.

I give the same tokens and merges as TokBPETraining. On 100 MB of text I am slower and need more memory, because a pair that is new needs its list as well, and the lists are never freed.

	| training |
	training := TokBPELoggedTraining trainer: (TokBPETrainer new vocabularySize: 5; yourself) counts: (OrderedDictionary newFrom: { 'ab' -> 2 }).
	training run last ""an OrderedCollection(#('a' 'b'))""
"
Class {
	#name : 'TokBPELoggedTraining',
	#superclass : 'TokBPETraining',
	#instVars : [
		'logs',
		'changed'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'private' }
TokBPELoggedTraining >> add: anInteger to: aPair in: aWordIndex [

	| log start |
	pairCounts at: aPair put: (pairCounts at: aPair ifAbsent: [ 0 ]) + anInteger.
	anInteger > 0 ifFalse: [ ^ self ].
	log := logs at: aPair ifAbsentPut: [ OrderedCollection new ].
	start := changed at: aPair ifAbsentPut: [ log size + 1 ].
	(log size >= start and: [ log last = aWordIndex ]) ifFalse: [ log addLast: aWordIndex ]
]

{ #category : 'private' }
TokBPELoggedTraining >> queueChangedPairs [

	changed keysAndValuesDo: [ :pair :start |
			| count log |
			count := pairCounts at: pair.
			log := logs at: pair.
			count > 0
				ifTrue: [
						queue add: (TokBPELoggedMerge
								 pair: pair
								 count: count
								 log: log
								 from: start
								 to: log size) ]
				ifFalse: [ log removeLast: log size - start + 1 ] ].
	changed := TokPairDictionary new
]

{ #category : 'initialization' }
TokBPELoggedTraining >> setTrainer: aBPETrainer counts: aDictionary [

	super setTrainer: aBPETrainer counts: aDictionary.
	logs := TokPairDictionary new.
	changed := TokPairDictionary new
]
