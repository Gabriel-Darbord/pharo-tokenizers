"
I am a BPE training with a planted fault: of two pairs with the same count, I merge the larger one first. The comparison must find me.

	(TokPlantedTieBPETraining trainer: TokBPETrainer new counts: someCounts) run
"
Class {
	#name : 'TokPlantedTieBPETraining',
	#superclass : 'TokBPETraining',
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'private' }
TokPlantedTieBPETraining >> is: aMerge before: anotherMerge [

	^ aMerge count > anotherMerge count or: [ aMerge count = anotherMerge count and: [ aMerge pair >= anotherMerge pair ] ]
]
