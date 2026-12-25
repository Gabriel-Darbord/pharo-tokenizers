"
I am a token that is found in the text before anything else is done with it, such as [CLS] or <|endoftext|>. My text never goes to the model.

- isSpecial: I control a model and am no text. Decoding leaves me out, unless it is asked not to.
- isNormalized: I am looked for in the text after the normalizers, and in the form that they give me.
- isSingleWord: I am not found inside a word.
- takesLeft and takesRight: the white space on this side of me is a part of me. The file says lstrip and rstrip.

	(TokAddedToken content: '<pad>') beSpecial
"
Class {
	#name : 'TokAddedToken',
	#superclass : 'Object',
	#instVars : [
		'content',
		'id',
		'isSpecial',
		'isNormalized',
		'isSingleWord',
		'takesLeft',
		'takesRight',
		'isControl'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokAddedToken class >> content: aString [

	^ self new setContent: aString
]

{ #category : 'options' }
TokAddedToken >> beSpecial [

	isSpecial := true
]

{ #category : 'accessing' }
TokAddedToken >> content [

	^ content
]

{ #category : 'writing' }
TokAddedToken >> fileNode [
	"My entry in the list added_tokens of a tokenizer.json."

	^ OrderedDictionary newFrom: {
			  ('id' -> id).
			  ('content' -> content).
			  ('single_word' -> isSingleWord).
			  ('lstrip' -> takesLeft).
			  ('rstrip' -> takesRight).
			  ('normalized' -> isNormalized).
			  ('special' -> isSpecial).
			  ('control' -> isControl) }
]

{ #category : 'comparing' }
TokAddedToken >> hasOptionsOf: aToken [

	^ isSpecial = aToken isSpecial and: [
			  isNormalized = aToken isNormalized and: [
					  isSingleWord = aToken isSingleWord and: [
						  takesLeft = aToken takesLeft and: [ takesRight = aToken takesRight and: [ isControl = aToken isControl ] ] ] ] ]
]

{ #category : 'accessing' }
TokAddedToken >> id [
	"My number, once a TokAddedVocabulary has me."

	^ id
]

{ #category : 'accessing' }
TokAddedToken >> id: anInteger [

	id := anInteger
]

{ #category : 'initialization' }
TokAddedToken >> initialize [

	super initialize.
	isSpecial := false.
	isNormalized := false.
	isSingleWord := false.
	takesLeft := false.
	takesRight := false.
	isControl := false
]

{ #category : 'accessing' }
TokAddedToken >> isControl [
	"A mark of version 2.0 of the file, which I keep to write it again. It does not change the tokens."

	^ isControl
]

{ #category : 'accessing' }
TokAddedToken >> isControl: aBoolean [

	isControl := aBoolean
]

{ #category : 'testing' }
TokAddedToken >> isNormalized [

	^ isNormalized
]

{ #category : 'options' }
TokAddedToken >> isNormalized: aBoolean [

	isNormalized := aBoolean
]

{ #category : 'testing' }
TokAddedToken >> isSingleWord [

	^ isSingleWord
]

{ #category : 'options' }
TokAddedToken >> isSingleWord: aBoolean [

	isSingleWord := aBoolean
]

{ #category : 'testing' }
TokAddedToken >> isSpecial [

	^ isSpecial
]

{ #category : 'options' }
TokAddedToken >> isSpecial: aBoolean [

	isSpecial := aBoolean
]

{ #category : 'printing' }
TokAddedToken >> printOn: aStream [

	super printOn: aStream.
	aStream << '('.
	content printOn: aStream.
	aStream << ')'
]

{ #category : 'private' }
TokAddedToken >> setContent: aString [

	content := aString
]

{ #category : 'testing' }
TokAddedToken >> takesLeft [

	^ takesLeft
]

{ #category : 'options' }
TokAddedToken >> takesLeft: aBoolean [

	takesLeft := aBoolean
]

{ #category : 'testing' }
TokAddedToken >> takesRight [

	^ takesRight
]

{ #category : 'options' }
TokAddedToken >> takesRight: aBoolean [

	takesRight := aBoolean
]

{ #category : 'testing' }
TokAddedToken >> takesSpace [

	^ takesLeft or: [ takesRight ]
]
