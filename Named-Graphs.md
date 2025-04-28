WORK IN PROGRESS

This page explores the usage of named graphs in Nordic44 and 
its implications w.r.t data duplication and reasoning

Counts per named graph

```sparql
PREFIX dct: <http://purl.org/dc/terms/>
select ?g ?name (count(*) as ?c) where {
    graph ?g {
        ?s ?p ?o .
    }
    optional {?g dct:conformsTo ?name .}
} group by ?g ?name order by desc(?c)
```

![image](https://github.com/user-attachments/assets/75a24f1e-f1f7-4724-97ab-d98e60b88175)

Duplication across graphs

```sparql
PREFIX dct: <http://purl.org/dc/terms/>
select  ?s ?p ?o (count(*) as ?c) where {
    graph ?g {
        ?s ?p ?o .
    }
} group by ?s ?p ?o having (?c>1) order by desc(?c)
```

Triples exist in up to 3 named graphs, all of them are `?x rdf:type ?o`

```sparql
PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
select  ?s ?p ?o (count(*) as ?c) where {
    graph ?g {
        ?s ?p ?o .
    	filter(!sameterm(?p,rdf:type)) 
    }
} group by ?s ?p ?o having (?c>1) order by desc(?c)
```


## `nordic44_mono` repo

Created repo with single graph for flattening duplicates from nordic44
size flattened: 145260
size original w/ inference: 102326 explicit 145260 inferred =  247586

query for copyying uisng internal federation

 
```sparql
insert {
    ?s ?p ?o .
}
where {
    service <repository:nordic44> {
    ?s ?p ?o .
    }
}
```




