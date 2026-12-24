Extension { #name : 'TokUnicodeData' }

{ #category : '*Tokenizers-Comparison' }
TokUnicodeData class >> installFrom: aFileReference [
	"Write the tables that unicode/generate.py of the repository has made as my methods. See docs/development.md."

	| tables |
	tables := aFileReference readStreamDo: [ :in | STONJSON fromStream: in ].
	tables keysAndValuesDo: [ :title :data |
			self class
				compile: ('{1}

	^ {2}' format: {
							 title.
							 data printString })
				classified: 'data' ].
	TokUnicode reset
]
