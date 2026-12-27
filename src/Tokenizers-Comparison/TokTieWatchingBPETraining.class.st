"
I am a BPE training that finds its first tie: the first merge whose pair has the same count as another pair. Before it, each merge is the only pair of the largest count, which the order of the words does not change: every order of the words gives these merges, in the reference as here.

	| training |
	training := TokTieWatchingBPETraining trainer: aTrainer counts: someCounts.
	training run.
	training untied
"
Class {
	#name : 'TokTieWatchingBPETraining',
	#superclass : 'TokBPETraining',
	#instVars : [
		'untied'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'private' }
TokTieWatchingBPETraining >> merge: aMerge [
	"Before the first tie, look for another pair of the same count."

	untied ifNil: [
			pairCounts keysAndValuesDo: [ :pair :count |
					(count = aMerge count and: [ pair ~= aMerge pair ]) ifTrue: [
							untied := merges size.
							^ super merge: aMerge ] ] ].
	super merge: aMerge
]

{ #category : 'accessing' }
TokTieWatchingBPETraining >> untied [
	"The number of merges before the first tie, after a run."

	^ untied ifNil: [ merges size ]
]
