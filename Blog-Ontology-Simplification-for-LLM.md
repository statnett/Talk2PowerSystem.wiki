
LLM's short term memory (token space) is limited, so a problem that often needs to be tackled is how to simplify an ontology to present it to the LLM.

# GraphDB TTYG: ERAbot
For example, when setting up an `ERAbot` by using the GraphDB Talk to Your Graph (TTYG) at https://rail.sandbox.ontotext.com/sparql ,
I loaded the [ERA Vocabulary 3.0.1 (20240618)](https://data-interop.era.europa.eu/era-vocabulary/v3-20240618/) to a named graph `https://data-interop.era.europa.eu/era-vocabulary/v3-20240618/ontology.ttl`
and set up the bot as follows:

![](img/GDB-TTYG-ERAbot.png)

But I got this error:
> The size of all agent instructions must fit into 256,000 characters but was 256,597 characters.

# Shortening Descriptions
Let's cut ontology descriptions (`rdfs:comment`) at some fixed length, but after a space.

Let's first find the distribution of lengths (in buckets of N chars):
```sparql
prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select ?len (count(*) as ?c) where {
    bind(50 as ?bucket)
    ?s rdfs:comment ?def
    bind(floor(strlen(?def)/?bucket)*?bucket as ?len)
} group by ?len order by ?len
```
|    len |   c |
|--------|-----|
|    0.0 |  86 |
|   50.0 | 180 |
|  100.0 |  92 |
|  150.0 |  67 |
|  200.0 | 101 |
|  250.0 |  18 |
|  300.0 |  11 |
|  350.0 |  17 |
|  400.0 |  10 |
|  450.0 |   2 |
|  500.0 |   7 |
|  550.0 |   1 |
|  600.0 |   2 |
|  650.0 |   4 |
|  850.0 |   1 |
| 1500.0 |   1 |
| 3000.0 |   1 |

I think I'll cut at max 400 chars: this leaves most descriptions intact, yet shortens the excessively long ones.

We need to run an Update query. But before that, I always run a Select query to test that the results are as expected:
```sparql
# WRONG

prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select *
where {{graph ?g {?x rdfs:comment ?old
  filter(strlen(?old)>400)
  bind(replace(?old,"(.{400}.*?) .*","$1") as ?new)
}}}
```
This is a complex query that needs some explanation:
- I've loaded the ontology into a graph (that's the easiest way to feed it to TTYG), so I need to select from a graph, leading to all these brackets `{{ ... }}}`
- The `filter` considers only descriptions longer than 400 chars: else leave it alone
- The `replace` function takes a regex as first parameter.
  - Initially I used this one: `"(.{400}.*?) .*"`, which means:
    - Find 400 chars: `.{400}`
    - Followed by a small number of chars (but not a space): `.*?` is a non-greedy qualifier, so it will find as few as possible
    - Capture them in a group `(...)`
    - Followed by a space and then any number of chars: ` .*`. Don't capture them in a group, effectively discarding them
    - Replace with `$1`, which means with the first (and only) group
  - But running the above test query showed that the regex is wrong
    - The reason is that `.` in SPARQL regexes means "any char except newline"
    - So I had to replace each `.` with `(.|\\n)`
    - The double backslash is a SPARQL string escape: it results in `\n` which indicates newline in a regex
    - I cannot use a character class `[.\n]` because `.` is not a wildcard in `[...]` but a literal `.`

So the corrected test query is like this:
```sparql
# RIGHT

prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select *
where {{graph ?g {?x rdfs:comment ?old
  filter(strlen(?old)>400)
  bind(replace(?old,"((.|\\n){400}(.|\\n)*?) (.|\\n)*","$1") as ?new)
}}}
```
Examining the results shows they are correct.

For example, the description:
> The index of a vocabulary term in Appendix D2 Elements the infrastructure manager has to provide to the railway undertaking for the Route Book from the document Commission Implementing Regulation (EU) 2019/773 of 16 May 2019 on the technical specification for interoperability relating to the operation and traffic management subsystem of the rail system within the European Union and repealing Decision ~2012/757/EU.~

Is cut out at the indicated text `2012/757/EU.` That particular regulation number is of little use to the LLM to improve its understanding of the ontology.

However, some descriptions are left at longer than 400 chars. Eg this one:
> Indicates whether a RINF parameter is used in Route Compatibility Check calculations according to Commission Implementing Regulation (EU) 2019/773 of 16 May 2019 on the technical specification for interoperability relating to the operation and traffic management subsystem of the rail system within the European Union and repealing Decision.
https://eur-lex.europa.eu/eli/reg_impl/2019/773/oj#:~:text=Commission%20Implementing%20Regulation.

Is not shortened at all because the cutoff falls at `text=` and there's no space in the rest of the description.
This is just as well, since it leaves the link intact, so the LLM can give it back to the user if asked about it.

With all this said, we're now ready to shorten the descriptions with this SPARQL update:
```sparql
prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#>
delete {graph ?g {?x rdfs:comment ?old}}
insert {graph ?g {?x rdfs:comment ?new}}
where {{graph ?g {?x rdfs:comment ?old
  filter(strlen(?old)>400)
  bind(replace(?old,"((.|\\n){400}(.|\\n)*?) (.|\\n)*","$1") as ?new)
}}}
```

I like to always align the `delete, insert` and `where` (select) patterns, so it's immediately obvious what is being replaced.
And to call values being deleted `?old`, and values being inserted `?new`.

Such simple discipline makes Updates easier to understand for the reader.

# Ontology Subsetting

TODO

# Conversion to SOML-Simple

TODO
