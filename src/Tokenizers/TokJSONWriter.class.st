"
I write JSON as the Rust code of tokenizers does: dictionaries keep the order of their keys, nothing above U+007F is escaped, and a control character without a short escape is \u00XX.

	TokJSONWriter stringOf: #(1 2.5 nil true). ""'[1,2.5,null,true]'""
	(TokJSONWriter stringOf: (OrderedDictionary newFrom: { 'a' -> 1 })) size. ""7""

Without spaces by default, as tokenizers writes a file in to_str. Pretty, I indent with two spaces, as its save does.

A float is spelled in the shortest way that TokJSONReader reads back as the same float. That reader does as the reference, and can land one step away from the nearest float: then I write more digits, as tokenizers does. The style #rust writes no exponent, as version 2.0 of the file does; #ryu writes an exponent for very small and very large numbers, as serde_json does for version 1.0.

A value that is not a string, a number, a boolean, nil, a dictionary or a collection is asked to writeJSONOn: me.
"
Class {
	#name : 'TokJSONWriter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'isPretty',
		'indent',
		'hasValues',
		'afterKey',
		'floatStyle'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokJSONWriter class >> on: aWriteStream [

	^ self new setStream: aWriteStream
]

{ #category : 'writing' }
TokJSONWriter class >> stringOf: anObject [

	^ String streamContents: [ :out | (self on: out) write: anObject ]
]

{ #category : 'options' }
TokJSONWriter >> bePretty [
	"Each value on its own line, indented with two spaces."

	isPretty := true
]

{ #category : 'private' }
TokJSONWriter >> beforeValue [
	"The comma, and the new line when pretty, before a value of an array or a key of an object."

	afterKey ifTrue: [
			afterKey := false.
			^ self ].
	hasValues ifEmpty: [ ^ self ].
	hasValues last ifTrue: [ stream nextPut: $, ].
	hasValues at: hasValues size put: true.
	isPretty ifTrue: [ self newLine ]
]

{ #category : 'writing' }
TokJSONWriter >> beginArray [

	self open: $[
]

{ #category : 'writing' }
TokJSONWriter >> beginObject [

	self open: ${
]

{ #category : 'private' }
TokJSONWriter >> close: aCharacter [

	indent := indent - 1.
	(hasValues removeLast and: [ isPretty ]) ifTrue: [ self newLine ].
	stream nextPut: aCharacter
]

{ #category : 'private' }
TokJSONWriter >> digits: digits point: point evenFor: aFloat [
	"Pharo rounds up when aFloat is exactly between two shortest spellings. Rust and ryu take the one whose last digit is even."

	| exact unit upper lower lowerDigits |
	(digits last digitValue odd and: [ digits size > 1 or: [ digits last ~= $1 ] ]) ifFalse: [ ^ digits ].
	exact := aFloat asTrueFraction.
	unit := 10 raisedTo: point - digits size.
	upper := digits asInteger * unit.
	lower := digits asInteger - 1 * unit.
	lowerDigits := (digits asInteger - 1) printString.
	(upper - exact = (exact - lower) and: [ lower asFloat = aFloat and: [ lowerDigits size = digits size ] ]) ifFalse: [ ^ digits ].
	^ lowerDigits
]

{ #category : 'writing' }
TokJSONWriter >> endArray [

	self close: $]
]

{ #category : 'writing' }
TokJSONWriter >> endObject [

	self close: $}
]

{ #category : 'private' }
TokJSONWriter >> escape: aString [

	stream nextPut: $".
	aString do: [ :each |
			| code |
			code := each asInteger.
			code = 34
				ifTrue: [ stream nextPutAll: '\"' ]
				ifFalse: [
						code = 92
							ifTrue: [ stream nextPutAll: '\\' ]
							ifFalse: [
									code < 32
										ifTrue: [ self escapeControl: code ]
										ifFalse: [ stream nextPut: each ] ] ] ].
	stream nextPut: $"
]

{ #category : 'private' }
TokJSONWriter >> escapeControl: aCode [

	| short |
	short := #( 8 $b 9 $t 10 $n 12 $f 13 $r ) indexOf: aCode.
	short > 0 ifTrue: [
			stream
				nextPut: $\;
				nextPut: (#( 8 $b 9 $t 10 $n 12 $f 13 $r ) at: short + 1).
			^ self ].
	stream nextPutAll: '\u00'.
	stream nextPut: (Character digitValue: aCode // 16) asLowercase.
	stream nextPut: (Character digitValue: aCode \\ 16) asLowercase
]

{ #category : 'options' }
TokJSONWriter >> floatStyle: aSymbol [
	"#rust or #ryu: see my comment."

	floatStyle := aSymbol
]

{ #category : 'writing' }
TokJSONWriter >> key: aString [

	self beforeValue.
	self escape: aString.
	stream nextPut: $:.
	isPretty ifTrue: [ stream space ].
	afterKey := true
]

{ #category : 'writing' }
TokJSONWriter >> key: aString value: anObject [

	self key: aString.
	self write: anObject
]

{ #category : 'private' }
TokJSONWriter >> newLine [

	stream nextPut: Character lf.
	indent timesRepeat: [ stream nextPutAll: '  ' ]
]

{ #category : 'private' }
TokJSONWriter >> open: aCharacter [

	self beforeValue.
	stream nextPut: aCharacter.
	hasValues addLast: false.
	indent := indent + 1
]

{ #category : 'private' }
TokJSONWriter >> readableSpellingOf: aFloat [
	"The shortest spelling, when TokJSONReader reads it back as aFloat. That reader does as the reference, and can land one step away from the nearest float. Then, as tokenizers does, I try the spellings d.ddde-x with more and more digits. When none of these reads back, as with some scores of a training, tokenizers writes the shortest spelling, and the score changes when the file is read. I try spellings of 18 and 19 digits instead, which its reader reads back as the same number."

	| spelling |
	spelling := self spellingOf: aFloat.
	(self reads: spelling as: aFloat) ifTrue: [ ^ spelling ].
	0 to: 17 do: [ :precision |
			spelling := self spellingOf: aFloat precision: precision.
			(self reads: spelling as: aFloat) ifTrue: [ ^ spelling ] ].
	17 to: 18 do: [ :precision |
		(self spellingsOf: aFloat precision: precision) detect: [ :each | self reads: each as: aFloat ] ifFound: [ :each | ^ each ] ].
	^ TokFileError signal: ('No spelling of the number {1} reads back as the same number.' format: { aFloat printString })
]

{ #category : 'private' }
TokJSONWriter >> reads: aString as: aFloat [

	| value |
	value := (TokJSONReader on: aString asByteArray) read asFloat.
	^ value = aFloat and: [ value signBit = aFloat signBit ]
]

{ #category : 'initialization' }
TokJSONWriter >> setStream: aWriteStream [

	stream := aWriteStream.
	isPretty := false.
	indent := 0.
	hasValues := OrderedCollection new.
	afterKey := false.
	floatStyle := #rust
]

{ #category : 'private' }
TokJSONWriter >> spellingOf: aFloat [
	"The shortest digits that give aFloat back, in the style of Rust or of ryu."

	| printed mantissa exponent digits point |
	printed := aFloat abs printString.
	mantissa := printed copyUpTo: $e.
	exponent := (printed includes: $e)
		            ifTrue: [ (printed copyAfter: $e) asInteger ]
		            ifFalse: [ 0 ].
	point := (mantissa indexOf: $.) - 1 + exponent.
	digits := mantissa copyWithout: $..
	[ digits size > 1 and: [ digits first = $0 ] ] whileTrue: [
			digits := digits allButFirst.
			point := point - 1 ].
	digits := self digits: digits point: point evenFor: aFloat abs.
	[ digits size > 1 and: [ digits last = $0 ] ] whileTrue: [ digits := digits allButLast ].
	aFloat isZero ifTrue: [ point := 1 ].
	^ String streamContents: [ :out |
			  aFloat signBit = 1 ifTrue: [ out nextPut: $- ].
			  floatStyle = #ryu
				  ifTrue: [ self writeRyu: digits point: point on: out ]
				  ifFalse: [ self writeRust: digits point: point on: out ] ]
]

{ #category : 'private' }
TokJSONWriter >> spellingOf: aFloat precision: anInteger [
	"As Rust writes it with {:.Ne}: one digit, a point and anInteger digits when it is not 0, the letter e and the exponent."

	| fraction exponent digits |
	fraction := aFloat abs asTrueFraction.
	exponent := fraction = 0
		            ifTrue: [ 0 ]
		            ifFalse: [ (aFloat abs log: 10) floor ].
	[
		digits := (fraction * (10 raisedTo: anInteger - exponent) + (1 / 2)) floor.
		digits >= (10 raisedTo: anInteger + 1) ] whileTrue: [ exponent := exponent + 1 ].
	[ fraction ~= 0 and: [ digits < (10 raisedTo: anInteger) ] ] whileTrue: [
			exponent := exponent - 1.
			digits := (fraction * (10 raisedTo: anInteger - exponent) + (1 / 2)) floor ].
	digits := digits printString.
	digits size <= anInteger ifTrue: [ digits := (String new: anInteger + 1 - digits size withAll: $0) , digits ].
	^ String streamContents: [ :out |
			  aFloat signBit = 1 ifTrue: [ out nextPut: $- ].
			  out nextPut: digits first.
			  anInteger > 0 ifTrue: [
					  out
						  nextPut: $.;
						  nextPutAll: digits allButFirst ].
			  out
				  nextPut: $e;
				  print: exponent ]
]

{ #category : 'private' }
TokJSONWriter >> spellingsOf: aFloat precision: anInteger [
	"Spellings d.ddde-x with anInteger digits after the point, whose last digits are near those of aFloat, the nearest first."

	| fraction exponent digits |
	fraction := aFloat abs asTrueFraction.
	exponent := (aFloat abs log: 10) floor.
	digits := (fraction * (10 raisedTo: anInteger - exponent)) rounded.
	^ ((0 to: 64) inject: OrderedCollection new into: [ :spellings :offset |
			   spellings
				   add: digits + offset;
				   add: digits - offset;
				   yourself ]) collect: [ :each |
			  String streamContents: [ :out |
					  | printed |
					  printed := each printString.
					  aFloat signBit = 1 ifTrue: [ out nextPut: $- ].
					  out
						  nextPut: printed first;
						  nextPut: $.;
						  nextPutAll: printed allButFirst;
						  nextPut: $e;
						  print: exponent + printed size - 1 - anInteger ] ]
]

{ #category : 'writing' }
TokJSONWriter >> write: anObject [
	"The kinds of values of JSON. Others write themselves."

	anObject ifNil: [ ^ self writeRaw: 'null' ].
	anObject isString ifTrue: [ ^ self writeString: anObject ].
	anObject isNumber ifTrue: [ ^ self writeNumber: anObject ].
	(#( true false ) includes: anObject) ifTrue: [ ^ self writeRaw: anObject printString ].
	anObject isDictionary ifTrue: [ ^ self writeObject: anObject ].
	anObject isCollection ifTrue: [ ^ self writeArray: anObject ].
	anObject writeJSONOn: self
]

{ #category : 'private' }
TokJSONWriter >> write: digits point: point fractionOn: aStream [

	aStream
		nextPutAll: '0.';
		next: point negated put: $0;
		nextPutAll: digits
]

{ #category : 'private' }
TokJSONWriter >> write: digits point: point integerOn: aStream [

	aStream
		nextPutAll: digits;
		next: point - digits size put: $0;
		nextPutAll: '.0'
]

{ #category : 'writing' }
TokJSONWriter >> writeArray: aCollection [

	self beginArray.
	aCollection do: [ :each | self write: each ].
	self endArray
]

{ #category : 'writing' }
TokJSONWriter >> writeNumber: aNumber [

	aNumber isInteger ifTrue: [ ^ self writeRaw: aNumber printString ].
	(aNumber isFloat and: [ aNumber isFinite ]) ifFalse: [
		TokFileError signal: ('JSON has no number {1}.' format: { aNumber printString }) ].
	self writeRaw: (self readableSpellingOf: aNumber)
]

{ #category : 'writing' }
TokJSONWriter >> writeObject: aDictionary [

	self beginObject.
	aDictionary keysAndValuesDo: [ :key :value | self key: key value: value ].
	self endObject
]

{ #category : 'private' }
TokJSONWriter >> writeRaw: aString [

	self beforeValue.
	stream nextPutAll: aString
]

{ #category : 'private' }
TokJSONWriter >> writeRust: digits point: point on: aStream [
	"Rust writes no exponent. A number without a fraction gets .0, as tokenizers writes it."

	point <= 0 ifTrue: [ ^ self write: digits point: point fractionOn: aStream ].
	point >= digits size ifTrue: [ ^ self write: digits point: point integerOn: aStream ].
	aStream
		nextPutAll: (digits first: point);
		nextPut: $.;
		nextPutAll: (digits allButFirst: point)
]

{ #category : 'private' }
TokJSONWriter >> writeRyu: digits point: point on: aStream [
	"The rules of ryu, which serde_json uses."

	(point between: digits size and: 16) ifTrue: [ ^ self write: digits point: point integerOn: aStream ].
	(point between: 1 and: 16) ifTrue: [ ^ self writeRust: digits point: point on: aStream ].
	(point between: -4 and: 0) ifTrue: [ ^ self write: digits point: point fractionOn: aStream ].
	aStream nextPut: digits first.
	digits size > 1 ifTrue: [
			aStream
				nextPut: $.;
				nextPutAll: digits allButFirst ].
	aStream
		nextPut: $e;
		print: point - 1
]

{ #category : 'writing' }
TokJSONWriter >> writeString: aString [

	self beforeValue.
	self escape: aString
]
