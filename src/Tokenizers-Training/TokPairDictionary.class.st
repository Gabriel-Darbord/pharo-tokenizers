"
I am a dictionary whose keys are pairs of numbers, as TokBPEWord class >> #pairOf:and: makes them: the first number times 2 to the 32, plus the second one. Their own hash would put the pairs of one first number side by side, and my search would get slow; I mix the two numbers instead.

	| counts |
	counts := TokPairDictionary new.
	counts at: (TokBPEWord pairOf: 3 and: 4) put: 2.
	counts at: (TokBPEWord pairOf: 3 and: 4) ""2""
"
Class {
	#name : 'TokPairDictionary',
	#superclass : 'Dictionary',
	#category : 'Tokenizers-Training-BPE',
	#package : 'Tokenizers-Training',
	#tag : 'BPE'
}

{ #category : 'private' }
TokPairDictionary >> scanFor: aPair [
	"As Dictionary does, from a place that depends on both numbers of aPair."

	| element start finish |
	finish := array size.
	start := ((aPair bitShift: -32) hashMultiply bitXor: (aPair bitAnd: 16rFFFFFFF) hashMultiply) \\ finish + 1.
	start to: finish do: [ :index | ((element := array at: index) isNil or: [ element key = aPair ]) ifTrue: [ ^ index ] ].
	1 to: start - 1 do: [ :index | ((element := array at: index) isNil or: [ element key = aPair ]) ifTrue: [ ^ index ] ].
	^ 0
]
