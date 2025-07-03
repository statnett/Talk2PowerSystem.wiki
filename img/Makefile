all: inference-rels.png inf-query-complex.png inf-query-simple.png

%.png: %.puml
	plantuml $^

%.puml: %.ttl
	perl -S rdfpuml.pl $^
