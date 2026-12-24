"
I am the model of a .tiktoken file. The file has no list of merges: the number of a token is also its rank, and two neighbours can be joined when their bytes together are a token. A piece that is a token of the vocabulary is that token.
"
Class {
	#name : 'TokTiktokenModel',
	#superclass : 'TokBPE',
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokTiktokenModel class >> vocabulary: aVocabulary [
	"The tokens of the vocabulary are bytes."

	^ self new setVocabulary: aVocabulary
]

{ #category : 'private' }
TokTiktokenModel >> mergeOf: left with: right [

	^ (vocabulary idOfPair: left with: right) ifNil: [ SmallInteger maxVal ] ifNotNil: [ :id | (id bitShift: 30) + id ]
]

{ #category : 'private' }
TokTiktokenModel >> setVocabulary: aVocabulary [

	vocabulary := aVocabulary.
	size := vocabulary size.
	isByteLevel := true.
	ignoresMerges := true.
	byteIds := (0 to: 255) collect: [ :byte |
			           (vocabulary idOfBytes: (ByteArray with: byte)) ifNil: [
				           TokFileError signal:
					           ('The vocabulary has no token for the byte {1}, so some texts have no tokens.' format: { byte }) ] ]
]
