"
I am the model of GPT-2 and of most language models since: byte pair encoding. I start with the characters of a piece, and join two neighbours again and again. A list of merges says which pairs can be joined; the pair that is first in the list goes first, and of equal pairs the one on the left.

	| vocabulary merges model |
	vocabulary := TokVocabulary fromStrings: #( 'l' 'o' 'w' 'lo' 'low' ).
	merges := TokStringTable new.
	#( 'l' 'o' 'lo' 'w' ) do: [ :each | merges addString: each ].
	model := (TokBPE vocabulary: vocabulary merges: merges) prepare.
	model tokensOf: 'lowlo' ""#('low' 'lo')""

I have the options of the file:
- isByteLevel: I start with the bytes of the text, not with its characters. My vocabulary then holds bytes, and I write them with TokByteAlphabet.
- unknown and fusesUnknown: the token for a character that the vocabulary does not have, and whether several of them in a row are one token. Without such a token, the character is left out.
- byteFallback: an unknown character becomes the tokens of its bytes, <0x00> to <0xFF>.
- ignoresMerges: a piece that is a token of the vocabulary is that token, even when the merges do not lead to it.
- prefix: what each character after the first one of a piece has in front of it in the vocabulary.
- suffix: what the last character has after it.

A short piece is joined in an array. A long one uses a heap, so that a text of a million characters without a space takes time in proportion to its length.
"
Class {
	#name : 'TokBPE',
	#superclass : 'TokModel',
	#instVars : [
		'merges',
		'singles',
		'isByteLevel',
		'byteIds',
		'unknownId',
		'fusesUnknown',
		'ignoresMerges',
		'prefix',
		'suffix',
		'cutsAtMark',
		'idsOutsideAlphabet',
		'size',
		'hasByteFallback'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'accessing' }
TokBPE class >> longestInArray [
	"The number of symbols from which on the heap is faster than the walk through an array."

	^ 40
]

{ #category : 'instance creation' }
TokBPE class >> tokens: aCollection merges: pairs [
	"The tokens have the numbers from 0, in order. Each merge is a pair of tokens, such as #('l' 'o'), and the first merge goes first. Set the options, then send prepare."

	| table |
	table := TokStringTable new.
	pairs do: [ :each |
			table
				addString: each first;
				addString: each last ].
	^ self vocabulary: (TokVocabulary fromStrings: aCollection) merges: table
]

{ #category : 'instance creation' }
TokBPE class >> vocabulary: aVocabulary merges: aStringTable [
	"The table holds the two sides of each merge one after the other. Set the options, then send prepare."

	^ self new setVocabulary: aVocabulary merges: aStringTable
]

{ #category : 'private' }
TokBPE >> addByte: aByte to: aTokenList at: anIndex after: lastUnknown [

	(byteIds at: aByte + 1) ifNotNil: [ :id |
			aTokenList add: id from: anIndex to: anIndex.
			^ lastUnknown ].
	^ self addUnknownTo: aTokenList at: anIndex after: lastUnknown
]

{ #category : 'private' }
TokBPE >> addUnknownTo: aTokenList at: anIndex after: lastUnknown [
	"Answer the place in the list of the last token that stands for unknown characters. Without an unknown token, the character is left out."

	unknownId ifNil: [ ^ lastUnknown ].
	(fusesUnknown and: [ lastUnknown > 0 and: [ lastUnknown = aTokenList size ] ])
		ifTrue: [ aTokenList extendTo: anIndex ]
		ifFalse: [ aTokenList add: unknownId from: anIndex to: anIndex ].
	^ aTokenList size
]

{ #category : 'options' }
TokBPE >> beByteLevel [
	"The vocabulary and the merges I got write bytes with TokByteAlphabet. Keep the bytes."

	isByteLevel := true
]

{ #category : 'options' }
TokBPE >> byteFallback: aBoolean [

	hasByteFallback := aBoolean.
	byteIds := aBoolean ifTrue: [ #(  ) ]
]

{ #category : 'private' }
TokBPE >> canCutAtMark [
	"SentencePiece marks the start of a word with U+2581. When no token of the vocabulary has this mark after another character, no merge can go over the start of a word. A text that no pre-tokenizer has cut can then be joined word by word, and the words found in the cache."

	(isByteLevel or: [ ignoresMerges or: [ self hasAffixes or: [ (singles at: 0 with: self mark) isNil ] ] ]) ifTrue: [ ^ false ].
	vocabulary bytesAndIdsDo: [ :bytes :start :stop :id |
			| before |
			before := self mark.
			TokUTF8
				codesIn: bytes
				from: start
				to: stop
				do: [ :code |
						(code = self mark and: [ before ~= self mark ]) ifTrue: [ ^ false ].
						before := code ] ].
	^ true
]

{ #category : 'private' }
TokBPE >> decoratedSymbolsOf: codes from: start to: stop [
	"The vocabulary writes the symbols with a prefix in front of all but the first one, and with a suffix after the last one."

	| list lastUnknown |
	list := TokTokenList new: stop - start + 1.
	lastUnknown := 0.
	start to: stop do: [ :i |
			| atoms |
			atoms := OrderedCollection new.
			isByteLevel
				ifTrue: [ TokUTF8 bytesOf: (codes at: i) do: [ :byte | atoms add: (ByteArray with: byte) ] ]
				ifFalse: [ atoms add: (TokUTF8 bytesOf: codes from: i to: i) ].
			atoms doWithIndex: [ :atom :index |
					| decorated |
					decorated := atom.
					(i = start and: [ index = 1 ]) ifFalse: [ decorated := prefix , decorated ].
					(i = stop and: [ index = atoms size ]) ifTrue: [ decorated := decorated , suffix ].
					(vocabulary idOfBytes: decorated) ifNotNil: [ :id | list add: id from: i - start + 1 to: i - start + 1 ] ifNil: [
							(byteIds isNil or: [ isByteLevel ])
								ifTrue: [ lastUnknown := self addUnknownTo: list at: i - start + 1 after: lastUnknown ]
								ifFalse: [
										decorated do: [ :byte |
												lastUnknown := self
													               addByte: byte
													               to: list
													               at: i - start + 1
													               after: lastUnknown ] ] ] ] ].
	^ list
]

{ #category : 'private' }
TokBPE >> fallbackIds [
	"The tokens of the 256 bytes, or nil when there are none. The token of an ASCII byte can be missing when the vocabulary has its character."

	| result missing |
	result := vocabulary byteTokenIds.
	(result allSatisfy: [ :each | each isNil ]) ifTrue: [ ^ nil ].
	missing := (0 to: 255) select: [ :byte |
			           (result at: byte + 1) isNil and: [
					           (byte < 128 and: [ self hasAffixes not ]) ifTrue: [ result at: byte + 1 put: (singles at: 0 with: byte) ].
					           (result at: byte + 1) isNil ] ].
	missing ifNotEmpty: [
		TokFileError signal:
			('BPE: byte_fallback is set, and the vocabulary has no token for the bytes {1}.' format: { missing asArray }) ].
	^ result
]

{ #category : 'writing' }
TokBPE >> fileMerges [
	"A TokStringTable of the two sides of each merge, in the order of their ranks."

	| sorted table |
	sorted := OrderedCollection new.
	merges keysAndValuesDo: [ :left :right :value |
			sorted add: {
					(value bitShift: -30).
					left.
					right } ].
	sorted sort: [ :a :b | a first <= b first ].
	table := TokStringTable new.
	sorted do: [ :each |
			table
				addString: (self tokenOf: each second);
				addString: (self tokenOf: each third) ].
	^ table
]

{ #category : 'writing' }
TokBPE >> fileNode [

	^ self nodeOfType: 'BPE' with: {
			  ('unk_token' -> (unknownId ifNotNil: [ :id | self tokenOf: id ])).
			  ('continuing_subword_prefix' -> (self spellingOfAffix: prefix)).
			  ('end_of_word_suffix' -> (self spellingOfAffix: suffix)).
			  ('fuse_unk' -> fusesUnknown).
			  ('byte_fallback' -> hasByteFallback).
			  ('ignore_merges' -> ignoresMerges).
			  ('byte_level' -> isByteLevel).
			  ('vocab' -> self fileVocabulary).
			  ('merges' -> (TokFileMerges strings: self fileMerges)) }
]

{ #category : 'writing' }
TokBPE >> fileVocabulary [
	"A model of bytes writes them with TokByteAlphabet, but for the tokens that the alphabet cannot write: those keep the spelling of the file."

	| outside entries |
	isByteLevel ifFalse: [ ^ super fileVocabulary ].
	outside := Dictionary new.
	idsOutsideAlphabet keysAndValuesDo: [ :string :id |
			outside
				at:
				(TokByteAlphabet bytesOfCharactersIn: (TokUTF8 bytesOfString: string) from: 1 to: (TokUTF8 bytesOfString: string) size) -> id
				put: string ].
	entries := OrderedCollection new.
	vocabulary bytesAndIdsDo: [ :bytes :start :stop :id |
			| own |
			own := bytes copyFrom: start to: stop.
			(outside includesKey: own -> id) ifFalse: [ entries add: (TokByteAlphabet stringOf: own) -> id ] ].
	idsOutsideAlphabet keysAndValuesDo: [ :string :id | entries add: string -> id ].
	^ self fileVocabularyOf: entries
]

{ #category : 'options' }
TokBPE >> fusesUnknown: aBoolean [

	fusesUnknown := aBoolean
]

{ #category : 'private' }
TokBPE >> hasAffixes [

	^ prefix isNotEmpty or: [ suffix isNotEmpty ]
]

{ #category : 'accessing' }
TokBPE >> idOf: aString [

	^ isByteLevel
		  ifTrue: [ (TokByteAlphabet bytesOf: aString) ifNotNil: [ :bytes | vocabulary idOfBytes: bytes ] ]
		  ifFalse: [ super idOf: aString ]
]

{ #category : 'private' }
TokBPE >> idOfEntry: anIndex in: aStringTable [

	^ (vocabulary idOfBytes: aStringTable bytes from: (aStringTable startAt: anIndex) to: (aStringTable stopAt: anIndex)) ifNil: [
		  self signalMissing: (aStringTable stringAt: anIndex) ]
]

{ #category : 'accessing' }
TokBPE >> idOfWritten: aString [

	^ idsOutsideAlphabet at: aString ifAbsent: [ self idOf: aString ]
]

{ #category : 'options' }
TokBPE >> ignoresMerges: aBoolean [

	ignoresMerges := aBoolean
]

{ #category : 'initialization' }
TokBPE >> initialize [

	super initialize.
	idsOutsideAlphabet := Dictionary new.
	isByteLevel := false.
	fusesUnknown := false.
	ignoresMerges := false.
	hasByteFallback := false.
	cutsAtMark := false.
	prefix := #[  ].
	suffix := #[  ]
]

{ #category : 'testing' }
TokBPE >> isByteLevel [

	^ isByteLevel
]

{ #category : 'private' }
TokBPE >> keep: next in: aTokenList [
	"Close the gaps that the joined symbols left."

	| count place ids firsts lasts |
	ids := aTokenList ids.
	firsts := aTokenList firsts.
	lasts := aTokenList lasts.
	count := 0.
	place := 1.
	[ place <= next size ] whileTrue: [
			count := count + 1.
			ids at: count put: (ids at: place).
			firsts at: count put: (firsts at: place).
			lasts at: count put: (lasts at: place).
			place := next at: place ].
	aTokenList size: count
]

{ #category : 'private' }
TokBPE >> mark [

	^ 16r2581
]

{ #category : 'private' }
TokBPE >> mergeLong: aTokenList [
	"The heap holds the rank of each pair that can be joined and its place, in one number. A pair that changed since is still in the heap: its rank is then not the one in the array."

	| ids lasts ranks count none next previous heap |
	count := aTokenList size.
	ids := aTokenList ids.
	lasts := aTokenList lasts.
	none := SmallInteger maxVal.
	ranks := Array new: count withAll: none.
	next := (2 to: count + 1) as: WordArray.
	previous := (0 to: count - 1) as: WordArray.
	heap := TokHeap new: count.
	1 to: count - 1 do: [ :i |
			self
				rank: i
				with: i + 1
				of: ids
				into: ranks
				heap: heap ].
	[ heap isEmpty ] whileFalse: [
			| entry place |
			entry := heap removeFirst.
			place := entry bitAnd: 16rFFFFFFFF.
			((ranks at: place) bitShift: -30) = (entry bitShift: -32) ifTrue: [
					| right after |
					right := next at: place.
					ids at: place put: ((ranks at: place) bitAnd: 16r3FFFFFFF).
					lasts at: place put: (lasts at: right).
					ranks at: right put: none.
					ranks at: place put: none.
					after := next at: right.
					next at: place put: after.
					after <= count ifTrue: [
							previous at: after put: place.
							self
								rank: place
								with: after
								of: ids
								into: ranks
								heap: heap ].
					(previous at: place) > 0 ifTrue: [
							self
								rank: (previous at: place)
								with: place
								of: ids
								into: ranks
								heap: heap ] ] ].
	self keep: next in: aTokenList
]

{ #category : 'private' }
TokBPE >> mergeOf: left with: right [
	"The rank of a merge and the token it gives, in one number: a merge that is first in the list has a smaller number. SmallInteger maxVal when the pair cannot be joined."

	^ (merges at: left with: right) ifNil: [ SmallInteger maxVal ]
]

{ #category : 'private' }
TokBPE >> mergeShort: aTokenList [

	| ids firsts lasts ranks count none best place |
	count := aTokenList size.
	count < 2 ifTrue: [ ^ self ].
	ids := aTokenList ids.
	firsts := aTokenList firsts.
	lasts := aTokenList lasts.
	none := SmallInteger maxVal.
	ranks := Array new: count withAll: none.
	1 to: count - 1 do: [ :i | ranks at: i put: (self mergeOf: (ids at: i) with: (ids at: i + 1)) ].
	[
		best := none.
		1 to: count - 1 do: [ :i |
				(ranks at: i) < best ifTrue: [
						best := ranks at: i.
						place := i ] ].
		best = none ] whileFalse: [
			ids at: place put: (best bitAnd: 16r3FFFFFFF).
			lasts at: place put: (lasts at: place + 1).
			place + 1 to: count - 1 do: [ :i |
					ids at: i put: (ids at: i + 1).
					firsts at: i put: (firsts at: i + 1).
					lasts at: i put: (lasts at: i + 1).
					ranks at: i put: (ranks at: i + 1) ].
			count := count - 1.
			ranks at: count put: none.
			place < count ifTrue: [ ranks at: place put: (self mergeOf: (ids at: place) with: (ids at: place + 1)) ].
			place > 1 ifTrue: [ ranks at: place - 1 put: (self mergeOf: (ids at: place - 1) with: (ids at: place)) ] ].
	aTokenList size: count
]

{ #category : 'private' }
TokBPE >> needsUnknown [
	"Files of models of bytes name an unknown token that they do not have. It does no harm when all bytes that can be in a text have a token."

	^ (isByteLevel and: [
			   self hasAffixes not and: [
				   (0 to: 255) allSatisfy: [ :byte |
					   (byteIds at: byte + 1) isNotNil or: [ byte = 16rC0 or: [ byte = 16rC1 or: [ byte > 16rF4 ] ] ] ] ] ]) not
]

{ #category : 'options' }
TokBPE >> prefix: aString [

	prefix := TokUTF8 bytesOfString: aString
]

{ #category : 'initialization' }
TokBPE >> prepare [
	"Look up everything that the vocabulary must have. Signal a TokFileError when it does not fit the merges or the options."

	| unknown |
	unknown := unknownId ifNotNil: [ :token | vocabulary idOf: token ].
	size := vocabulary size.
	isByteLevel
		ifTrue: [
				vocabulary stringsOutsideAlphabetDo: [ :string :id | idsOutsideAlphabet at: string put: id ].
				vocabulary := vocabulary withBytesOfAlphabet.
				merges := merges withBytesOfAlphabet.
				prefix := TokByteAlphabet bytesOfCharactersIn: prefix from: 1 to: prefix size.
				suffix := TokByteAlphabet bytesOfCharactersIn: suffix from: 1 to: suffix size.
				byteIds := (0 to: 255) collect: [ :byte | vocabulary idOfBytes: (ByteArray with: byte) ] ]
		ifFalse: [
				singles := vocabulary singleCharacters.
				byteIds ifNotNil: [ byteIds := self fallbackIds ] ].
	(unknownId isNotNil and: [ unknown isNil and: [ self needsUnknown ] ]) ifTrue: [
		TokFileError signal: ('BPE: the unknown token {1} is not in the vocabulary.' format: { unknownId printString }) ].
	unknownId := unknown.
	self prepareMerges.
	cutsAtMark := self canCutAtMark
]

{ #category : 'private' }
TokBPE >> prepareMerges [

	| table ranks |
	table := merges.
	ranks := TokPairTable new: table size // 2.
	1 to: table size by: 2 do: [ :entry |
			| left right product |
			left := self idOfEntry: entry in: table.
			right := self idOfEntry: entry + 1 in: table.
			product := prefix
				           ifEmpty: [ vocabulary idOfPair: left with: right ]
				           ifNotEmpty: [ self productOf: (table bytesAt: entry) with: (table bytesAt: entry + 1) ].
			product ifNil: [ self signalMissing: (TokUTF8 stringFrom: (table bytesAt: entry) , (table bytesAt: entry + 1)) ].
			ranks at: left with: right put: (entry // 2 bitShift: 30) + product ].
	merges := ranks
]

{ #category : 'private' }
TokBPE >> productOf: left with: right [
	"The right side of a merge has the prefix, and the product does not."

	(right size >= prefix size and: [ (right first: prefix size) = prefix ]) ifFalse: [
			TokFileError signal:
				('BPE: the right side of a merge, {1}, does not start with the prefix.' format: { (TokUTF8 stringFrom: right) printString }) ].
	^ vocabulary idOfBytes: left , (right allButFirst: prefix size)
]

{ #category : 'private' }
TokBPE >> rank: place with: right of: ids into: ranks heap: aHeap [

	| merge |
	merge := self mergeOf: (ids at: place) with: (ids at: right).
	ranks at: place put: merge.
	merge = SmallInteger maxVal ifFalse: [ aHeap add: ((merge bitShift: -30) bitShift: 32) + place ]
]

{ #category : 'private' }
TokBPE >> setVocabulary: aVocabulary merges: aStringTable [

	vocabulary := aVocabulary.
	merges := aStringTable
]

{ #category : 'private' }
TokBPE >> signalMissing: aString [

	^ TokFileError signal: ('BPE: the merges have the token {1}, which is not in the vocabulary.' format: { aString printString })
]

{ #category : 'accessing' }
TokBPE >> size [
	"The file can write one token of bytes in two ways. Both count."

	^ size
]

{ #category : 'writing' }
TokBPE >> spellingOfAffix: aByteArray [

	aByteArray ifEmpty: [ ^ nil ].
	^ isByteLevel
		  ifTrue: [ TokByteAlphabet stringOf: aByteArray ]
		  ifFalse: [ TokUTF8 stringFrom: aByteArray ]
]

{ #category : 'options' }
TokBPE >> suffix: aString [

	suffix := TokUTF8 bytesOfString: aString
]

{ #category : 'private' }
TokBPE >> symbolsOf: codes from: start to: stop [
	"The characters or the bytes of a piece, each as a token."

	| list lastUnknown |
	self hasAffixes ifTrue: [ ^ self decoratedSymbolsOf: codes from: start to: stop ].
	list := TokTokenList new: stop - start + 1.
	lastUnknown := 0.
	start to: stop do: [ :i |
			| code id |
			code := codes at: i.
			id := isByteLevel
				      ifTrue: [ code < 128 ifTrue: [ byteIds at: code + 1 ] ]
				      ifFalse: [ singles at: 0 with: code ].
			id ifNotNil: [ list add: id from: i - start + 1 to: i - start + 1 ] ifNil: [
					byteIds ifNil: [ lastUnknown := self addUnknownTo: list at: i - start + 1 after: lastUnknown ] ifNotNil: [
							TokUTF8 bytesOf: code do: [ :byte |
									lastUnknown := self
										               addByte: byte
										               to: list
										               at: i - start + 1
										               after: lastUnknown ] ] ] ].
	^ list
]

{ #category : 'accessing' }
TokBPE >> tokenOf: anId [

	^ isByteLevel
		  ifTrue: [ (vocabulary bytesOf: anId) ifNotNil: [ :bytes | TokByteAlphabet stringOf: bytes ] ]
		  ifFalse: [ super tokenOf: anId ]
]

{ #category : 'tokenizing' }
TokBPE >> tokenize: aText from: start to: stop into: aSink [

	| codes first |
	cutsAtMark ifFalse: [
			^ super
				  tokenize: aText
				  from: start
				  to: stop
				  into: aSink ].
	codes := aText codes.
	first := start.
	start + 1 to: stop do: [ :i |
			((codes at: i) = 16r2581 and: [ (codes at: i - 1) ~= 16r2581 ]) ifTrue: [
					super
						tokenize: aText
						from: first
						to: i - 1
						into: aSink.
					first := i ] ].
	super
		tokenize: aText
		from: first
		to: stop
		into: aSink
]

{ #category : 'tokenizing' }
TokBPE >> tokensOf: codes from: start to: stop [

	| list |
	ignoresMerges ifTrue: [
			(vocabulary idOfBytes: (TokUTF8 bytesOf: codes from: start to: stop)) ifNotNil: [ :id |
					^ (TokTokenList new: 1)
						  add: id from: 1 to: stop - start + 1;
						  yourself ] ].
	list := self symbolsOf: codes from: start to: stop.
	list size > self class longestInArray
		ifTrue: [ self mergeLong: list ]
		ifFalse: [ self mergeShort: list ].
	^ list
]

{ #category : 'options' }
TokBPE >> unknown: aString [

	unknownId := aString
]
