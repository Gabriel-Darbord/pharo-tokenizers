"
I am a BPE training with a planted fault: I count the first pair of the first word once too many. The comparison must find me.

	(TokPlantedCountBPETraining trainer: TokBPETrainer new counts: someCounts) run
"
Class {
	#name : 'TokPlantedCountBPETraining',
	#superclass : 'TokBPETraining',
	#instVars : [
		'isPlanted'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'private' }
TokPlantedCountBPETraining >> add: anInteger to: aPair in: aWordIndex [

	isPlanted ifTrue: [ ^ super add: anInteger to: aPair in: aWordIndex ].
	isPlanted := true.
	super add: anInteger + 1 to: aPair in: aWordIndex
]

{ #category : 'initialization' }
TokPlantedCountBPETraining >> initialize [

	super initialize.
	isPlanted := false
]
