"
I show an encoding: its text with the tokens in colours (TokTextPainter), and a list of the tokens. A click on a token selects its characters in the text.

	(TokEncodingPresenter on: (TokTokenizer example encode: 'low lower')) open

The inspector shows me for each TokEncoding.
"
Class {
	#name : 'TokEncodingPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'encoding',
		'texts',
		'tokens'
	],
	#category : 'Tokenizers-Inspector',
	#package : 'Tokenizers-Inspector'
}

{ #category : 'layout' }
TokEncodingPresenter >> defaultLayout [

	| all |
	all := SpBoxLayout newTopToBottom
		       spacing: 5;
		       yourself.
	texts do: [ :each | all add: each ].
	^ SpPanedLayout newTopToBottom
		  add: all;
		  add: tokens;
		  yourself
]

{ #category : 'initialization' }
TokEncodingPresenter >> initializePresenters [

	| painter |
	painter := TokTextPainter on: encoding.
	texts := (1 to: encoding texts size) collect: [ :i |
			         self newText
				         text: (painter paintedText: i);
				         beNotEditable;
				         yourself ].
	tokens := self newTable.
	tokens
		addColumn: ((SpIndexTableColumn title: '#')
				 width: 50;
				 yourself);
		addColumn: ((SpStringTableColumn title: 'Number' evaluated: [ :i | (encoding ids at: i) printString ])
				 width: 80;
				 yourself);
		addColumn: (SpStringTableColumn title: 'Token' evaluated: [ :i | (encoding tokenAt: i) ifNil: [ '' ] ]);
		addColumn: (SpStringTableColumn title: 'Text' evaluated: [ :i | (encoding textAt: i) printString ]);
		addColumn: (SpStringTableColumn title: 'Place' evaluated: [ :i | self placeStringAt: i ]);
		addColumn: ((SpStringTableColumn title: 'Word' evaluated: [ :i | ((encoding wordIds at: i) ifNil: [ '' ]) asString ])
				 width: 60;
				 yourself);
		items: (1 to: encoding size) asArray;
		whenSelectionChangedDo: [ :selection | selection selectedItem ifNotNil: [ :i | self selectTextOf: i ] ]
]

{ #category : 'initialization' }
TokEncodingPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Tokens';
		initialExtent: 700 @ 500
]

{ #category : 'private' }
TokEncodingPresenter >> placeStringAt: anIndex [

	| place |
	place := encoding placeAt: anIndex.
	^ place isEmpty
		  ifTrue: [ '' ]
		  ifFalse: [ place first printString , ' to: ' , place last printString ]
]

{ #category : 'private' }
TokEncodingPresenter >> selectTextOf: anIndex [

	(encoding sequenceIds at: anIndex) ifNotNil: [ :sequence |
		(texts at: sequence + 1) selectionInterval: (encoding placeAt: anIndex) ]
]

{ #category : 'initialization' }
TokEncodingPresenter >> setModelBeforeInitialization: anEncoding [

	encoding := anEncoding
]
