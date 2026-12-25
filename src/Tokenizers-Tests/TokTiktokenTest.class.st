"
I test the vocabularies of tiktoken, on a small one: each byte, and a few words.
"
Class {
	#name : 'TokTiktokenTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'private' }
TokTiktokenTest >> bytes [

	| tokens |
	tokens := (0 to: 255) collect: [ :byte | ByteArray with: byte ] as: OrderedCollection.
	#( 'he' 'll' 'hell' 'hello' ' w' 'or' ' wor' 'ld' ' world' ) do: [ :each | tokens add: each asByteArray ].
	^ (String streamContents: [ :out |
			   tokens withIndexDo: [ :each :i |
					   out << each base64Encoded << ' ' << (i - 1) printString.
					   out lf ] ]) asByteArray
]

{ #category : 'tests' }
TokTiktokenTest >> testDecode [

	self assert: (self tokenizer decode: #( 259 264 16rC3 16rA9 )) equals: 'hello worldé'.
	self assert: (self tokenizer countTokensIn: 'hello world') equals: 2
]

{ #category : 'tests' }
TokTiktokenTest >> testEncode [

	| encoding |
	encoding := self tokenizer encode: 'hello world<|endoftext|>é'.
	self assert: encoding ids asArray equals: #( 259 264 300 16rC3 16rA9 ).
	self assert: (encoding textAt: 2) equals: ' world'.
	self assert: (encoding textAt: 5) equals: 'é'
]

{ #category : 'tests' }
TokTiktokenTest >> testErrors [

	self
		should: [ TokTokenizer fromTiktokenBytes: 'no numbers' asByteArray pattern: #cl100k specialTokens: #(  ) ]
		raise: TokFileError.
	self should: [ TokTokenizer fromTiktokenBytes: 'aGU= 0' asByteArray pattern: #cl100k specialTokens: #(  ) ] raise: TokFileError.
	self should: [ TokTokenizer fromTiktokenBytes: self bytes pattern: #surprise specialTokens: #(  ) ] raise: TokError
]

{ #category : 'tests' }
TokTiktokenTest >> testFromFile [

	| file |
	file := FileSystem memory / 'small.tiktoken'.
	file binaryWriteStreamDo: [ :out | out nextPutAll: self bytes ].
	self
		assert: ((TokTokenizer fromTiktokenFile: file pattern: #gpt2 specialTokens: #(  )) encode: 'hello') ids asArray
		equals: #( 259 )
]

{ #category : 'tests' }
TokTiktokenTest >> testPatternAsAString [

	| tokenizer |
	tokenizer := TokTokenizer fromTiktokenBytes: self bytes pattern: '\p{L}+|[^\p{L}]' specialTokens: #(  ).
	self assert: (tokenizer encode: 'hello world') ids asArray equals: {
			259.
			32.
			$w asInteger.
			261.
			263 }
]

{ #category : 'tests' }
TokTiktokenTest >> testWrittenFile [
	"The special token keeps its number after the hole. Version 1.0 has a form of the expression of tiktoken that Oniguruma reads in the same way."

	| tokenizer text |
	tokenizer := self tokenizer.
	text := 'hello world<|endoftext|> 1234567'.
	#( '2.0' '1.0' ) do: [ :version |
			| again |
			again := TokTokenizer fromString: (tokenizer fileStringOfVersion: version).
			self assert: (again encode: text) ids asArray equals: (tokenizer encode: text) ids asArray.
			self assert: (again idOf: '<|endoftext|>') equals: 300 ].
	self assert: ((tokenizer fileStringOfVersion: '1.0') includesSubstring: '\\p{N}{1,3}|')
]

{ #category : 'private' }
TokTiktokenTest >> tokenizer [

	^ TokTokenizer fromTiktokenBytes: self bytes pattern: #cl100k specialTokens: { ('<|endoftext|>' -> 300) }
]
