"
I write a text with a colour behind each of its tokens, so that a reader sees where a tokenizer cuts.

	(TokTextPainter on: (TokTokenizer example encode: 'low lower')) paintedText: 1

The colours follow each other and have no meaning. A character that has several tokens, as many emoji do, gets the colour of the first of them. What has no colour is no part of a token: a tokenizer dropped it, or cut it off.
"
Class {
	#name : 'TokTextPainter',
	#superclass : 'Object',
	#instVars : [
		'encoding'
	],
	#category : 'Tokenizers-Inspector',
	#package : 'Tokenizers-Inspector'
}

{ #category : 'accessing' }
TokTextPainter class >> colors [
	"Light colours, for black letters."

	^ #( 'BFDBFE' 'BBF7D0' 'FDE68A' 'FBCFE8' 'DDD6FE' ) collect: [ :each | Color fromHexString: each ]
]

{ #category : 'instance creation' }
TokTextPainter class >> on: anEncoding [

	^ self new setEncoding: anEncoding
]

{ #category : 'private' }
TokTextPainter >> paint: aText from: start to: stop color: aColor [

	aText
		addAttribute: (TextBackgroundColor color: aColor) from: start to: stop;
		addAttribute: (TextColor color: Color black) from: start to: stop
]

{ #category : 'painting' }
TokTextPainter >> paintedText: anIndex [
	"The first or the second text that was encoded."

	| text colors count end |
	text := (encoding texts at: anIndex) asText.
	colors := self class colors.
	count := 0.
	end := 0.
	1 to: encoding size do: [ :i |
			| place |
			place := encoding placeAt: i.
			((encoding sequenceIds at: i) = (anIndex - 1) and: [ place last > end ]) ifTrue: [
					count := count + 1.
					self
						paint: text
						from: (place first max: end + 1)
						to: place last
						color: (colors atWrap: count).
					end := place last ] ].
	^ text
]

{ #category : 'private' }
TokTextPainter >> setEncoding: anEncoding [

	encoding := anEncoding
]
