"
I am a part of a regular expression.

matchAt:in:then: is all I do. I look at the text from an index on, and give the block the index where I can end. The block matches the rest of the expression, and answers the index where all of it ends, or nil. When it answers nil I try another end, and answer nil when I have no more.
"
Class {
	#name : 'TokRegexNode',
	#superclass : 'Object',
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'testing' }
TokRegexNode class >> isAbstract [

	^ self == TokRegexNode
]

{ #category : 'testing' }
TokRegexNode >> endsWithLookAhead [
	"Whether the last thing I do is to see that something comes next."

	^ false
]

{ #category : 'testing' }
TokRegexNode >> isEmpty [
	"Whether I stand for no part of the expression at all, as (?:) does."

	^ false
]

{ #category : 'testing' }
TokRegexNode >> isLook [

	^ false
]

{ #category : 'testing' }
TokRegexNode >> isPlace [
	"Whether I only look at a place and take no character. A repetition of a place is an error in a regular expression."

	^ false
]

{ #category : 'testing' }
TokRegexNode >> isSet [

	^ false
]

{ #category : 'matching' }
TokRegexNode >> matchAt: anIndex in: aSubject then: aBlock [

	self subclassResponsibility
]
