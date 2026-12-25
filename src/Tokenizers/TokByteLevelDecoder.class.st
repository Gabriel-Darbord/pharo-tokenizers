"
I read each character of the tokens as a byte, with the TokByteAlphabet, and all the bytes as UTF-8. A token with a character that is not in the alphabet stands for itself.
"
Class {
	#name : 'TokByteLevelDecoder',
	#superclass : 'TokDecoder',
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'decoding' }
TokByteLevelDecoder >> decodeTokens: anArray [

	^ { (TokUTF8 stringFrom: (ByteArray streamContents: [ :out |
			    anArray do: [ :each | out nextPutAll: ((TokByteAlphabet bytesOf: each) ifNil: [ TokUTF8 bytesOfString: each ]) ] ])) }
]

{ #category : 'writing' }
TokByteLevelDecoder >> fileNode [

	^ self nodeOfType: 'ByteLevel'
]
