"
I am a BPE training that keeps the alphabet it is given, and not the one it would choose. When the reference must leave out some characters of equal counts, its runs keep different ones: I train on the alphabet of one run, so that the rest of the training can be compared exactly.

	(TokReplayedBPETraining trainer: aTrainer counts: someCounts) alphabet: theCharactersOfTheRun; run
"
Class {
	#name : 'TokReplayedBPETraining',
	#superclass : 'TokBPETraining',
	#instVars : [
		'replayedAlphabet'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'accessing' }
TokReplayedBPETraining >> alphabet [

	^ replayedAlphabet
]

{ #category : 'accessing' }
TokReplayedBPETraining >> alphabet: aCollection [
	"Characters, in the order of their code points."

	replayedAlphabet := aCollection
]
