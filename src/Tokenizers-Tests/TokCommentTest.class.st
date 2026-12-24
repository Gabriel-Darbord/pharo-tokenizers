"
I run the examples in the comments of the classes. An example is a group of lines that begin with a tab. When a line ends with a comment, this comment is an expression for what the line answers:

	3 + 4 ""7""

What needs a file on disk is not run.
"
Class {
	#name : 'TokCommentTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'private' }
TokCommentTest >> evaluate: aString [

	^ self class compiler evaluate: aString
]

{ #category : 'private' }
TokCommentTest >> examplesOf: aClass [

	| examples lines |
	examples := OrderedCollection new.
	lines := OrderedCollection new.
	(aClass comment lines copyWith: 'the end') do: [ :line |
			(line beginsWith: String tab)
				ifTrue: [ lines add: line ]
				ifFalse: [
						lines ifNotEmpty: [ examples add: lines ].
						lines := OrderedCollection new ] ].
	^ examples reject: [ :each |
			  each anySatisfy: [ :line |
				  #( 'fromFile:' 'fromTiktokenFile:' 'aByteArray' ' open' ) anySatisfy: [ :word | line includesSubstring: word ] ] ]
]

{ #category : 'private' }
TokCommentTest >> expectationIn: aString [
	"What the comment at the end of a line says, or nil."

	| start |
	(aString endsWith: '"') ifFalse: [ ^ nil ].
	start := aString allButLast lastIndexOf: $".
	^ aString copyFrom: start + 1 to: aString size - 1
]

{ #category : 'private' }
TokCommentTest >> run: lines of: aClass [
	"Answer how many lines say what they answer. For each of them, run the example up to this line."

	| count |
	count := 0.
	lines doWithIndex: [ :line :i |
			(self expectationIn: line) ifNotNil: [ :expected |
					| source |
					count := count + 1.
					source := String cr join: (lines first: i).
					self assert: (self evaluate: source) equals: (self evaluate: expected) ] ].
	count = 0 ifTrue: [ self evaluate: (String cr join: lines) ].
	^ count
]

{ #category : 'tests' }
TokCommentTest >> testEveryClassHasAComment [

	#( 'Tokenizers' 'Tokenizers-Inspector' ) do: [ :name |
		self assertEmpty: ((self packageOrganizer packageNamed: name) definedClasses reject: [ :class | class hasComment ]) ]
]

{ #category : 'tests' }
TokCommentTest >> testExamples [

	| count |
	count := 0.
	#( 'Tokenizers' 'Tokenizers-Inspector' ) do: [ :name |
			(self packageOrganizer packageNamed: name) definedClasses do: [ :class |
				(self examplesOf: class) do: [ :lines | count := count + (self run: lines of: class) ] ] ].
	self assert: count > 40
]
