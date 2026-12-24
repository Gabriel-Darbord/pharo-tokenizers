"
I hold the characters of a text while TokNormalizationForm puts it in another form: for each one its code point, its combining class, and how it relates to the source, as TokTextBuilder counts it.
"
Class {
	#name : 'TokNormalizationWork',
	#superclass : 'Object',
	#instVars : [
		'codes',
		'classes',
		'changes'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'writing' }
TokNormalizationWork >> add: aCodePoint class: aCombiningClass change: anInteger [

	codes addLast: aCodePoint.
	classes addLast: aCombiningClass.
	changes addLast: anInteger
]

{ #category : 'writing' }
TokNormalizationWork >> compose [
	"Put each character together with the last one of class 0 before it, when nothing between them blocks it."

	| size starter lastClass |
	size := 0.
	starter := nil.
	lastClass := 0.
	1 to: codes size do: [ :i |
			| code class composite |
			code := codes at: i.
			class := classes at: i.
			composite := (starter isNotNil and: [ lastClass = 0 or: [ lastClass < class ] ]) ifTrue: [
				             self compose: (codes at: starter) with: code ].
			composite
				ifNotNil: [
						codes at: starter put: composite.
						changes at: starter put: (changes at: starter) + (changes at: i) - 1 ]
				ifNil: [
						size := size + 1.
						codes at: size put: code.
						classes at: size put: class.
						changes at: size put: (changes at: i).
						class = 0 ifTrue: [ starter := size ].
						lastClass := class ] ].
	codes removeLast: codes size - size
]

{ #category : 'private' }
TokNormalizationWork >> compose: first with: second [
	"Answer nil when the two characters do not compose."

	second < 16r300 ifTrue: [ ^ nil ].
	((first between: 16r1100 and: 16r1112) and: [ second between: 16r1161 and: 16r1175 ]) ifTrue: [
		^ 16rAC00 + (first - 16r1100 * 588) + (second - 16r1161 * 28) ].
	((first between: 16rAC00 and: 16rD7A3) and: [ (second between: 16r11A8 and: 16r11C2) and: [ first - 16rAC00 \\ 28 = 0 ] ])
		ifTrue: [ ^ first + second - 16r11A7 ].
	^ TokUnicode compositions at: (first bitShift: 21) + second ifAbsent: [ nil ]
]

{ #category : 'initialization' }
TokNormalizationWork >> initialize [

	super initialize.
	codes := OrderedCollection new.
	classes := OrderedCollection new.
	changes := OrderedCollection new
]

{ #category : 'writing' }
TokNormalizationWork >> sortMarks [
	"Put each run of marks in the order of their classes. Marks of the same class stay in their order."

	2 to: codes size do: [ :i |
			| class code change place |
			class := classes at: i.
			(class ~= 0 and: [ (classes at: i - 1) > class ]) ifTrue: [
					code := codes at: i.
					change := changes at: i.
					place := i.
					[ place > 1 and: [ (classes at: place - 1) > class ] ] whileTrue: [
							codes at: place put: (codes at: place - 1).
							classes at: place put: (classes at: place - 1).
							changes at: place put: (changes at: place - 1).
							place := place - 1 ].
					codes at: place put: code.
					classes at: place put: class.
					changes at: place put: change ] ]
]

{ #category : 'writing' }
TokNormalizationWork >> writeOn: aTextBuilder [

	codes doWithIndex: [ :code :index | aTextBuilder add: code change: (changes at: index) ]
]
