"
I am signalled when a tokenizer cannot do what it is asked: a file it cannot read, a text its model has no token for, a cut to a length that is too short.

My message says what is wrong and names the step or the value.
"
Class {
	#name : 'TokError',
	#superclass : 'Error',
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}
