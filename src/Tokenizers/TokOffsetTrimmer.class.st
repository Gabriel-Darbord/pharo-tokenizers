"
I take the space in front of a word out of the place of its token. The tokens of GPT-2 have this space in them; with me, the place of the token is the one of the word alone.

A file asks for me with trim_offsets, in the post-processors ByteLevel and RobertaProcessing.
"
Class {
	#name : 'TokOffsetTrimmer',
	#superclass : 'TokStep',
	#instVars : [
		'addsPrefixSpace'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokOffsetTrimmer class >> addsPrefixSpace: aBoolean [
	"With true, the tokenizer puts a space in front of the text. This one is not in the original text, and I leave the place of its token as it is."

	^ self new setAddsPrefixSpace: aBoolean
]

{ #category : 'writing' }
TokOffsetTrimmer >> fileNode [
	"Version 2.0 has no place for me. TokFileDowngrade makes of this node the option trim_offsets of a file of version 1.0."

	^ self nodeOfType: 'Trimmer' with: { ('add_prefix_space' -> addsPrefixSpace) }
]

{ #category : 'private' }
TokOffsetTrimmer >> isSpace: aCharacter [

	^ aCharacter asInteger = 16r120 or: [ TokUnicode isWhitespace: aCharacter asInteger ]
]

{ #category : 'private' }
TokOffsetTrimmer >> setAddsPrefixSpace: aBoolean [

	addsPrefixSpace := aBoolean
]

{ #category : 'trimming' }
TokOffsetTrimmer >> start: start stop: stop token: aString isFirst: aBoolean do: aBlock [
	"Give the new start and stop."

	| leading trailing newStart newStop |
	leading := 0.
	[ leading < aString size and: [ self isSpace: (aString at: leading + 1) ] ] whileTrue: [ leading := leading + 1 ].
	trailing := 0.
	[ trailing < aString size and: [ self isSpace: (aString at: aString size - trailing) ] ] whileTrue: [ trailing := trailing + 1 ].
	(leading = 1 and: [ addsPrefixSpace and: [ aBoolean or: [ start = 0 ] ] ]) ifTrue: [ leading := 0 ].
	newStart := start + leading min: stop.
	newStop := (trailing > 0 and: [ stop >= trailing ])
		           ifTrue: [ stop - trailing max: newStart ]
		           ifFalse: [ stop ].
	aBlock value: newStart value: newStop
]
