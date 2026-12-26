"
I write each byte of the UTF-8 form of a text as one visible character, with the alphabet of GPT-2. A space becomes Ġ.
"
Class {
	#name : 'TokByteLevelNormalizer',
	#superclass : 'TokNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'writing' }
TokByteLevelNormalizer >> fileNode [

	^ self nodeOfType: 'ByteLevel'
]

{ #category : 'normalizing' }
TokByteLevelNormalizer >> normalize: aText [

	| builder alphabet |
	builder := TokTextBuilder on: aText.
	alphabet := TokByteAlphabet codes.
	1 to: aText size do: [ :i |
			| change |
			change := 0.
			TokUTF8 bytesOf: (aText at: i) do: [ :byte |
					builder add: (alphabet at: byte + 1) change: change.
					change := 1 ] ].
	^ builder text
]
