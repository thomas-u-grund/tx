*@ book
type tone.txt
*@ dry
import delimited using reviews.csv, clear varnames(1) encoding(utf-8)
tx set review, id(id)
tx llm code, provider(ollama) model(llama3.1:8b-instruct-q4_0) codebook(tone.txt) categories(positive negative neutral) dryrun
*@ code
tx llm code, provider(ollama) model(llama3.1:8b-instruct-q4_0) codebook(tone.txt) categories(positive negative neutral) ///
    generate(tone) cache(tone_cache.jsonl)
list stars tone review, noobs string(55)
*@ again
tx llm code, provider(ollama) model(llama3.1:8b-instruct-q4_0) codebook(tone.txt) categories(positive negative neutral) ///
    generate(tone2) cache(tone_cache.jsonl)
*@ check
* our own reading: 4-5 stars positive, 3 neutral, 1-2 negative, numbered like the categories
generate byte hand = cond(stars >= 4, 1, cond(stars <= 2, 2, 3))
label values hand tone
tx validate tone hand
