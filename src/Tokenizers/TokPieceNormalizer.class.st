"
I change the text between two added tokens, after the normalizers and before the pre-tokenizers. I am where a tokenizer marks the start of a word.

In a file of version 1.0 my work is a part of the pre-tokenizers Metaspace and ByteLevel. The reader takes it out of them.
"
Class {
	#name : 'TokPieceNormalizer',
	#superclass : 'TokStep',
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'testing' }
TokPieceNormalizer class >> isAbstract [

	^ self == TokPieceNormalizer
]

{ #category : 'normalizing' }
TokPieceNormalizer >> normalize: aText opening: aBoolean [
	"aBoolean says whether aText is the start of what is encoded."

	self subclassResponsibility
]
