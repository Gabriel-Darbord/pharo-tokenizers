"
I read a .tiktoken file, the vocabulary of a model of OpenAI. Each line has a token, its bytes written in base 64, and its rank, which is also its number.

The file does not say how to cut a text, nor which special tokens there are. OpenAI has both in the code of its library tiktoken, so the user gives them:

	TokTokenizer
		fromTiktokenFile: 'o200k_base.tiktoken'
		pattern: #o200k
		specialTokens: { '<|endoftext|>' -> 199999. '<|endofprompt|>' -> 200018 }

Any regular expression can take the place of the name of a pattern. The names are the keys of: TokTiktokenReader patterns.
"
Class {
	#name : 'TokTiktokenReader',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position',
		'table',
		'ids'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokTiktokenReader class >> on: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'accessing' }
TokTiktokenReader class >> patternFor: aSymbolOrString [
	"The pattern with a name, or of a regular expression."

	| expression |
	expression := aSymbolOrString isSymbol
		              ifTrue: [
				              self patterns at: aSymbolOrString ifAbsent: [
						              TokError signal: ('No pattern has the name {1}. The names are {2}.' format: {
									               aSymbolOrString printString.
									               (', ' join: (self patterns keys sorted collect: [ :each | each printString ])) }) ] ]
		              ifFalse: [ aSymbolOrString ].
	^ TokPattern regex: expression
]

{ #category : 'accessing' }
TokTiktokenReader class >> patterns [
	"The expressions of OpenAI, with the names of their files."

	| gpt2 |
	gpt2 := '''s|''t|''re|''ve|''m|''ll|''d| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)|\s+'.
	^ Dictionary new
		  at: #gpt2 put: gpt2;
		  at: #r50k put: gpt2;
		  at: #p50k put: gpt2;
		  at: #cl100k put: TokCl100kPattern expression;
		  at: #o200k put: TokO200kPattern expression;
		  yourself
]

{ #category : 'accessing' }
TokTiktokenReader class >> sextets [
	"What each byte means in base 64, or 255."

	| result |
	result := ByteArray new: 256 withAll: 255.
	'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' doWithIndex: [ :each :index |
		result at: each asInteger + 1 put: index - 1 ].
	^ result
]

{ #category : 'private' }
TokTiktokenReader >> checkIds [

	ids ifEmpty: [ TokFileError signal: 'Not a .tiktoken file: it is empty.' ].
	ids asSet size = ids size ifFalse: [ TokFileError signal: 'Two tokens of the .tiktoken file have the same number.' ]
]

{ #category : 'private' }
TokTiktokenReader >> isEndOfLine: anIndex [
	"A carriage return before the line feed makes an empty line, which is no error."

	^ anIndex > bytes size or: [ (bytes at: anIndex) = 10 or: [ (bytes at: anIndex) = 13 ] ]
]

{ #category : 'reading' }
TokTiktokenReader >> model [
	"Answer the TokTiktokenModel of the file."

	| line sextets |
	table := TokStringTable new.
	ids := OrderedCollection new.
	sextets := self class sextets.
	position := 1.
	line := 0.
	[ position <= bytes size ] whileTrue: [
			line := line + 1.
			(self readLineWith: sextets) ifFalse: [
				TokFileError signal: ('Not a .tiktoken file: line {1} is not a token in base 64, a space and a number.' format: { line }) ] ].
	self checkIds.
	^ TokTiktokenModel vocabulary: (TokVocabulary table: table ids: (ids as: WordArray))
]

{ #category : 'private' }
TokTiktokenReader >> readLineWith: sextets [
	"Read the line at position, and go to the next one. Answer false when it has another form. An empty line is no error."

	| size buffer bits held digits number byte |
	(self isEndOfLine: position) ifTrue: [
			position := position + 1.
			^ true ].
	buffer := ByteArray new: 16.
	size := bits := held := 0.
	[ position <= bytes size and: [ (byte := sextets at: (bytes at: position) + 1) < 255 ] ] whileTrue: [
			held := (held bitShift: 6) + byte.
			bits := bits + 6.
			bits >= 8 ifTrue: [
					bits := bits - 8.
					size = buffer size ifTrue: [ buffer := buffer , (ByteArray new: size) ].
					buffer at: (size := size + 1) put: (held bitShift: bits negated).
					held := held bitAnd: (1 bitShift: bits) - 1 ].
			position := position + 1 ].
	[ position <= bytes size and: [ (bytes at: position) = $= asInteger ] ] whileTrue: [ position := position + 1 ].
	(size > 0 and: [ position <= bytes size and: [ (bytes at: position) = 32 ] ]) ifFalse: [ ^ false ].
	position := position + 1.
	digits := number := 0.
	[ position <= bytes size and: [ (bytes at: position) between: 48 and: 57 ] ] whileTrue: [
			number := number * 10 + (bytes at: position) - 48.
			digits := digits + 1.
			position := position + 1 ].
	((digits between: 1 and: 9) and: [ self isEndOfLine: position ]) ifFalse: [ ^ false ].
	table addBytes: buffer from: 1 to: size.
	ids add: number.
	position := position + 1.
	^ true
]

{ #category : 'private' }
TokTiktokenReader >> setBytes: aByteArray [

	bytes := aByteArray
]
