"""Ask the model all-MiniLM-L6-v2, in Python, which sentences are close.

    python3 comparison/sentences.py FOLDER

Run it with sentence-transformers 6.3.0. Fetches the model, at the revision of
models.json, into FOLDER/minilm/model.onnx for Pharo, and writes
FOLDER/minilm/closest.json: each sentence below, with the closest other one and
how close it is. docs/embeddings.md has the same work in Pharo.
"""
import json
import pathlib
import sys
import urllib.request

import sentence_transformers

HERE = pathlib.Path(__file__).resolve().parent
SENTENCES = """
The cat sleeps on the sofa.|A kitten is napping on the couch.|My dog barks at every stranger.|The puppy makes noise when somebody comes.
It will rain tomorrow morning.|The forecast says showers for the next day.|The sun shines and the sky is blue.|What beautiful weather we have today!
She bakes bread every Sunday.|He makes a loaf once a week.|The soup needs more salt.|This dish has no taste, add some spices.
The train to Lille leaves at nine.|When does the bus depart?|Our flight was delayed by two hours.|The plane took off much too late.
Stock prices fell sharply on Monday.|The market lost a lot of value this week.|The central bank raised interest rates.|Borrowing money has become more expensive.
A method answers a value to its sender.|Functions return their result to the caller.|The program crashed because of a null pointer.|An exception stopped the application.
How do I install Pharo on Linux?|Steps to set up the Pharo environment on Ubuntu.|Smalltalk is an object-oriented language.|Everything is an object, even a class.
The team won the final by two goals.|Our players scored twice and took the cup.|She ran a marathon in three hours.|He finished the long race despite the heat.
The doctor prescribed an antibiotic.|Take this medicine twice a day.|My back hurts when I sit too long.|A long day at the desk gives me pain in the spine.
The painting hangs in the museum.|An old portrait is shown in the gallery.|I love listening to jazz at night.|The band played music until midnight.
The river flooded the village.|Heavy water destroyed several houses.|A strong earthquake shook the coast.|The ground trembled near the sea.
Children learn to read at school.|The teacher helps pupils with their letters.|The exam was harder than expected.|Many students failed the test.
The company hired fifty engineers.|New developers joined the firm this year.|He lost his job last month.|The factory dismissed half of its workers.
Bees make honey from flowers.|Insects carry pollen between plants.|The oak in the garden is a century old.|This tree was planted a hundred years ago.
The rocket reached orbit safely.|The satellite is now circling the Earth.|Astronomers found a new planet.|Scientists discovered a world around a distant star.
Turn left after the bridge.|The hotel is on the right side of the street.|I lost my keys in the park.|Somebody found a wallet under the bench.
The court found him guilty.|The judge sentenced the thief to prison.|The new law protects tenants.|Parliament voted a text about rents.
Le chat dort sur le canapé.|Il pleut depuis ce matin.|Der Zug fährt um neun Uhr ab.|Das Wetter ist heute schön.
What is the capital of France?|Paris is the largest city of the country.|Who wrote this book?|The author of the novel is unknown.
The battery lasts ten hours.|My phone needs to be charged every evening.|The screen of the laptop is broken.|The keyboard no longer works after the coffee.
Can you help me, please?|I need some assistance.|Thank you very much for your support.|We are grateful for all you did.
The recipe asks for 250 g of flour & 3 eggs.|Mix the eggs with the sugar.|The price is $19.99, shipping included.|It costs about twenty dollars.
A tokenizer cuts a text into pieces.|Models read numbers, not words.|The neural network was trained on images.|Deep learning needs a lot of data.
The old man told a story about the war.|My grandfather was a soldier.|They got married in a small church.|The wedding took place last summer.
Don't forget to water the plants!|The flowers are dry, give them something to drink.|He sold his car and bought a bike.|I ride my bicycle to work now.
"""


def main():
    folder = pathlib.Path(sys.argv[1]) / "minilm"
    folder.mkdir(parents=True, exist_ok=True)
    pinned = next(each for each in json.loads((HERE / "models.json").read_text())["models"] if each["name"] == "all-minilm-l6-v2")
    model = folder / "model.onnx"
    if not model.exists():
        url = "https://huggingface.co/%(repository)s/resolve/%(revision)s/onnx/model.onnx" % pinned
        urllib.request.urlretrieve(url, model)
    sentences = SENTENCES.strip().replace("\n", "|").split("|")
    library = sentence_transformers.SentenceTransformer(pinned["repository"], revision=pinned["revision"], device="cpu")
    vectors = library.encode(sentences, normalize_embeddings=True)
    closeness = vectors @ vectors.T
    answers = []
    for index, sentence in enumerate(sentences):
        closeness[index, index] = -1
        closest = int(closeness[index].argmax())
        answers.append({"sentence": sentence, "closest": sentences[closest], "closeness": float(closeness[index, closest])})
    (folder / "closest.json").write_text(json.dumps(answers, ensure_ascii=False, indent=1))
    print(len(answers), "sentences")


if __name__ == "__main__":
    main()
