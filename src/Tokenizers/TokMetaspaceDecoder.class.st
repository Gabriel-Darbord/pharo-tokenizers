"
I make spaces of the visible character that TokMetaspace writes for them. The ones in the first token are left out, because the tokenizer put them there, unless its scheme is never to do so.
"
Class {
	#name : 'TokMetaspaceDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'replacement',
		'keepsFirst',
		'scheme'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'instance creation' }
TokMetaspaceDecoder class >> replacement: aCharacter scheme: aString [

	^ self new setReplacement: aCharacter scheme: aString
]

{ #category : 'decoding' }
TokMetaspaceDecoder >> decodeTokens: anArray [

	^ anArray withIndexCollect: [ :each :index |
			  (index = 1 and: [ keepsFirst not ])
				  ifTrue: [ each copyWithout: replacement ]
				  ifFalse: [ each copyReplaceAll: replacement asString with: ' ' ] ]
]

{ #category : 'writing' }
TokMetaspaceDecoder >> fileNode [

	^ self nodeOfType: 'Metaspace' with: { 'replacement' -> replacement asString. 'prepend_scheme' -> scheme }
]

{ #category : 'private' }
TokMetaspaceDecoder >> setReplacement: aCharacter scheme: aString [

	replacement := aCharacter.
	scheme := aString.
	keepsFirst := aString = 'never'
]
