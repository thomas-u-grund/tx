# txdata

Example datasets of `tx`, the text analysis commands for Stata (this folder of the `tx` repository, a package of its own). Load one with `tx webuse name, clear`.

| File | Contents | Source |
|---|---|---|
| tx_inaugural.txdta | US presidents' inaugural addresses | public domain texts, as collected in the R package quanteda (GPL-3) |
| tx_reviews.txdta | product reviews with star ratings | invented |
| tx_comments.txdta | comments to a council, some copied from a form letter | invented |
| tx_messages.txdta | customer messages marked as complaint or not | simulated |
| tx_residents.txdta | residents' comments on four subjects | invented |
| tx_statements.txdta | actors' claims in an energy debate | invented |
| tx_housing.zip | contributions in the UK Parliament that mention "housing", 2019-2026 (31,166 rows) | UK Parliament, Hansard; see below |
| tx_housing_sample.txdta | a fixed random 3,000 of them (seed 20261228) | as above |

Contains Parliamentary information licensed under the
[Open Parliament Licence v3.0](https://www.parliament.uk/site-information/copyright-parliament/open-parliament-licence/).
housing is zipped because GitHub takes no file over 100 MB; `tx webuse` unpacks it. The licence does not cover personal data, the Royal Arms or Portcullis, or third-party rights, and using the data must not
suggest official status or endorsement. Rebuilt with `tools/make_housing.do`.

The other files are rebuilt with `tools/make_examples.do`. Install from a copy of the repository: `net install txdata, from("path/to/tx/txdata") replace`.
