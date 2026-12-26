"
I am a case of the training comparison for WordLevel.

	(TokTrainingCase json: aDictionary runs: theRunsOfTheReference) runOn: theTextsOfTheCorpus
"
Class {
	#name : 'TokWordLevelTrainingCase',
	#superclass : 'TokTrainingCase',
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'testing' }
TokWordLevelTrainingCase class >> isForTrainer: aString [

	^ aString = 'wordlevel'
]

{ #category : 'comparing' }
TokWordLevelTrainingCase >> compareWith: words [

	result := self trainer tokensOf: words.
	self
		compare: (result asArray withIndexCollect: [ :each :i | Array with: each with: i - 1 ])
		with: (runs first at: 'vocab')
		named: 'tokens'.
	self isStable ifFalse: [ problems add: 'the runs of the reference do not agree' ]
]

{ #category : 'private' }
TokWordLevelTrainingCase >> model [

	^ result ifNotNil: [ self trainer modelOf: result ]
]

{ #category : 'private' }
TokWordLevelTrainingCase >> newTrainer [

	^ TokWordLevelTrainer new
]
