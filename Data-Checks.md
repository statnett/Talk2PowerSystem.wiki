 This page lists checks for data quality and consistancy

## URIs without object

```sparql
PREFIX quantitykind: <http://qudt.org/vocab/quantitykind/>
PREFIX unit: <http://qudt.org/vocab/unit/>
select distinct ?s where {
   [] ?p ?s .
   filter(isURI(?s)) 
   filter not exists {
        ?s ?p1 []
	}
    filter(!contains(str(?s),str(unit:)))
    filter(!contains(str(?s),str(quantitykind:)))
} 
```

58 results!


## MRID presence and correctness
see [#52](https://github.com/statnett/Talk2PowerSystem_PM/issues/52)

Check that mRID exists for all objects and conforms to the URIs (id is suffix of URI)

All with a mRID match the URI

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select * { 
  ?x a cim:IdentifiedObject ; cim:IdentifiedObject.mRID ?id .
    filter(!strafter(str(?x),"http://www.Statnett.no/IGM/Nordic44_CGM#_")=?id)
} 
```

241 objects have no mRID 

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select * { 
  ?x a cim:IdentifiedObject 
  filter not exists {
        ?x cim:IdentifiedObject.mRID []
  }
}
```
Discrepancy source:

```sparql
PREFIX dct: <http://purl.org/dc/terms/>
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select * {
	?x a cim:IdentifiedObject 
        filter not exists {
            ?x cim:IdentifiedObject.mRID []
        }
    filter not exists {
        graph ?g {
            ?x a ?type .
            ?g dct:conformsTo ?c. 
        }
    }
}
```

![image](https://github.com/user-attachments/assets/e8b468c1-ba97-40de-9e9c-10a87786c263)

## check that names are normalized/canonical strings 
see [#53](https://github.com/statnett/Talk2PowerSystem_PM/issues/53)

Names should be canonical strings, i.e. no leading, trailing or consecutive spaces.
Otherwise when you print them, you can't tell apart two names that differ only in spacing.

450 have non canonical strings

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select * {
    {
        ?x cim:IdentifiedObject.name ?name .
        filter(regex(?name,"  "))
    } union {
        ?x cim:IdentifiedObject.name ?name .
        filter(regex(?name," $"))
    }
    union {
        ?x cim:IdentifiedObject.name ?name .
        filter(regex(?name,"^ "))
    }
}
```
40 differ only by spaces

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select ?nospace (count(distinct ?name) as ?c) {
    ?x cim:IdentifiedObject.name ?name .
    bind(replace(?name," ","") as ?nospace)
} group by ?nospace having(?c > 1)
```

Example

```sparql
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
select *  {
    ?x cim:IdentifiedObject.name ?name ; sesame:directType ?type
    filter(replace(?name," ","")="OSKARSHAMN")
} 
```

![Image](https://github.com/user-attachments/assets/4916e2ac-ccc4-436a-b5f1-6cd202ee17f6)


## check uniqueness of names
see [#14](https://github.com/statnett/Talk2PowerSystem/issues/14) 
```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
select ?name (count(*) as ?c)  
{     ?x cim:IdentifiedObject.name ?name.
} group by ?name order by desc(?c)
```

![Image](https://github.com/user-attachments/assets/c144bf0a-78e4-4ef8-b751-d3c36f56d10c)


