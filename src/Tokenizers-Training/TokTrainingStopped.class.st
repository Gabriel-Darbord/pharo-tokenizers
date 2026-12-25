"
I am a request to stop a training, which a TokTrainingProgress signals where the work can stop cleanly. The tokenizer that was being trained does not change.

	[ TokTrainingStopped signal ] on: TokTrainingStopped do: [ :stop | stop return: #stopped ]
"
Class {
	#name : 'TokTrainingStopped',
	#superclass : 'TokError',
	#category : 'Tokenizers-Training-Core',
	#package : 'Tokenizers-Training',
	#tag : 'Core'
}
