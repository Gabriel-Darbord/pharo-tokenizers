"
I test TokPairDictionary, which holds the counts of pairs in a BPE training.
"
Class {
	#name : 'TokPairDictionaryTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'tests' }
TokPairDictionaryTest >> testPairsOfOneToken [
	"Many pairs of one first token, and of one second token: each keeps its value."

	| pairs dictionary |
	pairs := OrderedCollection new.
	1 to: 300 do: [ :first | 1 to: 300 do: [ :second | pairs add: (TokBPEWord pairOf: first and: second) ] ].
	dictionary := TokPairDictionary new.
	pairs doWithIndex: [ :each :i | dictionary at: each put: i ].
	self assert: dictionary size equals: pairs size.
	pairs doWithIndex: [ :each :i | self assert: (dictionary at: each) equals: i ].
	self deny: (dictionary includesKey: (TokBPEWord pairOf: 301 and: 1)).
	dictionary removeKey: pairs first.
	self assert: dictionary size equals: pairs size - 1.
	self assert: (dictionary at: pairs last) equals: pairs size
]
