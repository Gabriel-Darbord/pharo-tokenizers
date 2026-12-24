Extension { #name : 'TokEncoding' }

{ #category : '*Tokenizers-Inspector' }
TokEncoding >> inspectionTokens [

	<inspectorPresentationOrder: 1 title: 'Tokens'>
	^ TokEncodingPresenter on: self
]
