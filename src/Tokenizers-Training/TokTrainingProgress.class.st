"
I show how far a training is, and stop it when somebody asks. Each stage of the work, such as counting the words or computing the merges, is a Job, which the Pharo window shows as a bar. A block can also get each step: its stage, how far it is, and the end, or nil when the end is not known.

	| progress |
	progress := TokTrainingProgress new.
	progress whenStepDo: [ :stage :current :total | Transcript show: stage; show: current printString; cr ].
	progress stage: 'Count' total: 3 do: [ 1 to: 3 do: [ :i | progress step: i ] ]

stop, sent from any process, makes the next step signal TokTrainingStopped.
"
Class {
	#name : 'TokTrainingProgress',
	#superclass : 'Object',
	#instVars : [
		'job',
		'stage',
		'total',
		'isStopped',
		'stepBlock',
		'lastShown'
	],
	#category : 'Tokenizers-Training-Core',
	#package : 'Tokenizers-Training',
	#tag : 'Core'
}

{ #category : 'running' }
TokTrainingProgress >> check [
	"Signal TokTrainingStopped when somebody asked to stop."

	isStopped ifTrue: [ TokTrainingStopped signal: 'The training was stopped.' ]
]

{ #category : 'initialization' }
TokTrainingProgress >> initialize [

	super initialize.
	isStopped := false.
	lastShown := 0
]

{ #category : 'running' }
TokTrainingProgress >> isStopped [

	^ isStopped
]

{ #category : 'private' }
TokTrainingProgress >> show: anInteger [

	job ifNotNil: [
			total
				ifNil: [
						job title: ('{1}: {2}' format: {
									 stage.
									 anInteger }) ]
				ifNotNil: [ job currentValue: (anInteger min: total) ] ].
	stepBlock ifNotNil: [ stepBlock value: stage value: anInteger value: total ]
]

{ #category : 'running' }
TokTrainingProgress >> stage: aString total: anIntegerOrNil do: aBlock [
	"Run aBlock as one stage of the work, and answer what it answers. anIntegerOrNil is the end of the stage, when it is known."

	self check.
	stage := aString.
	total := anIntegerOrNil.
	^ [
		  [ :aJob |
			  job := aJob.
			  aJob title: aString.
			  anIntegerOrNil ifNotNil: [ aJob max: (anIntegerOrNil max: 1) ].
			  self show: 0.
			  aBlock value ] asJob run ] ensure: [ job := nil ]
]

{ #category : 'running' }
TokTrainingProgress >> start [
	"A new training starts: an older request to stop is forgotten."

	isStopped := false
]

{ #category : 'running' }
TokTrainingProgress >> step: anInteger [
	"Say how far the stage is. Signal TokTrainingStopped when somebody asked to stop."

	| now |
	self check.
	now := Time millisecondClockValue.
	now - lastShown < 100 ifTrue: [ ^ self ].
	lastShown := now.
	self show: anInteger
]

{ #category : 'running' }
TokTrainingProgress >> stop [
	"Ask the work to stop at its next step. Any process can send this."

	isStopped := true
]

{ #category : 'running' }
TokTrainingProgress >> whenStepDo: aBlock [
	"aBlock gets the stage, how far it is, and the end of the stage or nil, at most ten times a second."

	stepBlock := aBlock
]
