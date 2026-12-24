"
I test the pane that the inspector shows for an encoding.
"
Class {
	#name : 'TokTextPainterTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Inspector',
	#package : 'Tokenizers-Tests',
	#tag : 'Inspector'
}

{ #category : 'tests' }
TokTextPainterTest >> testPaintedText [

	| text |
	text := (TokTextPainter on: (TokTokenizer example encode: 'low lower')) paintedText: 1.
	self assert: text asString equals: 'low lower'.
	self assert: text runs runs asArray equals: #( 3 4 2 )
]

{ #category : 'tests' }
TokTextPainterTest >> testPresenter [

	| presenter |
	presenter := TokEncodingPresenter on: (TokTokenizer example encode: 'low lower' with: 'low').
	presenter build.
	self assert: (presenter placeStringAt: 1) equals: '1 to: 3'
]
