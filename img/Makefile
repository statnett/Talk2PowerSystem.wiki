all: inference-rels.png inf-query-complex.png inf-query-simple.png areas-equipment.png

%.png: %.puml
	plantuml $^

%.puml: %.ttl
	perl -S rdfpuml.pl $^
