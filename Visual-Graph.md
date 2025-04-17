# Visual Graphs in GraphDB

Visual Graph are a straightforward way to explore and inspect particular sub-graphs of a given Knowledge Graph.
They are constructed via a dedicated page in the GraphDB workbench by expressing a series of SPARQL queries, declaring
- **Starting point**: the initial state of the graph
- **Graph expansion**: `CONSTRUCT` query expressing how the graph is to be expanded
- **Node and edge basics and extras**: what labels to show in the nodes and relations

Refer to [the documentation](https://graphdb.ontotext.com/documentation/10.8/visualize-and-explore.html#create-your-own-visual-graph) for a full walkthrough

The CONSTRUCT query in the **graph expansion** can contain arbitraty logic
and express triples, that are not present in the data. 
This leads to visual graphs which may differ from the original data. 

This is very useful for the purpose of illustration and simplification and is used here. 
In  Both examples below, the `^cim:Terminal.ConnectivityNode/cim:Terminal.ConnectivityNode` property path
between various equipment nodes and `cim:ConnectivityNode`,
is shortened as `cimex:connectedTo`, effectively omitting `cim:Terminal` nodes from the visual graph.

For CIM RDF this is the **node basics** query

```sparql
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
PREFIX owl: <http://www.w3.org/2002/07/owl#>
select * {
    ?node sesame:directType ?type . ?type rdfs:label ?type_label
    optional {?node cim:IdentifiedObject.name ?name. 
        bind(concat(?type_label,"\n",?name) as ?label)
    }
    optional {?node cim:IdentifiedObject.description ?comment}
    filter(!sameterm(?type,owl:Thing))
}
```

Note the difference between **advanced graph configurations** and **saved graphs**:
- *advanced graph configurations* are sets of queries determining how a graph is constructed
  They are dependent on a fixed or user provided input and
  are laid out automatically by a layout algorithm.
- *saved graphs* are visualizations which once generated are graphically laid out by hand.    

# Nordic44 visual graphs

Currently several configurations and associated saved graphs, 
based on Nordic44, are visible on [cim.ontotext.com](https://cim.ontotext.com/graphdb/graphs-visualizations).

## Voltage Level Diagram

The `Voltage Level Diagram` [visual graph configuration](https://cim.ontotext.com/graphdb/graphs-visualizations?config=99638482586148159e97fb379901dc54) 
displays the equipment and connections within a particular voltage level. 

The expansion is based on the following CONSTRUCT query, 
where `?node` is bound to a node of type `cim:VoltageLevel`


```sparql
PREFIX no44: <http://www.Statnett.no/IGM/Nordic44_CGM#>
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX cimex: <https://rawgit2.com/statnett/Talk2PowerSystem/main/demo1/cimex/>
construct {
        ?cn cimex:connectedTo ?eq .
}
where { 
	?node a cim:VoltageLevel .
    ?cn cim:ConnectivityNode.ConnectivityNodeContainer ?node .
    ?t cim:Terminal.ConnectivityNode ?cn ;
       cim:Terminal.ConductingEquipment ?eq .
}
```
Most intersting are those voltage levels which have two `cim:BusbarSection` elements, such as 
[KRISTIAN 300](https://cim.ontotext.com/graphdb/graphs-visualizations?config=99638482586148159e97fb379901dc54&uri=http:%2F%2Fwww.Statnett.no%2FIGM%2FNordic44_CGM%23_f1769660-9aeb-11e5-91da-b8763fd99c5f) and
[ARENDAL 300](https://cim.ontotext.com/graphdb/graphs-visualizations?config=99638482586148159e97fb379901dc54&uri=http:%2F%2Fwww.Statnett.no%2FIGM%2FNordic44_CGM%23_f1769672-9aeb-11e5-91da-b8763fd99c5f)

The [KRISTIAN 300 saved graph](https://cim.ontotext.com/graphdb/graphs-visualizations?saved=7866f294896245d39a931533e9610628&embedded) shows the equipment 
in the [KRISTIAN 300](https://cim.ontotext.com/graphdb/resource?uri=http:%2F%2Fwww.Statnett.no%2FIGM%2FNordic44_CGM%23_f1769660-9aeb-11e5-91da-b8763fd99c5f&role=subject) voltage level
and corresponds to the following connectivity diagram:

![Kristian-300-VoltageLevel-vizgraph.png](img/Kristian-300-VoltageLevel-vizgraph.png)

[click to see full graph](https://cim.ontotext.com/graphdb/graphs-visualizations?saved=7866f294896245d39a931533e9610628&embedded)

![Krisitan300-connectivity-diagram.png](img/Krisitan300-connectivity-diagram.png)

## Lines and Voltage Levels

The Lines and Voltage Level saved graph shows connectivity on the macro level. 
It represents how different voltage levels are connected through AC lines.
The graph is constructed using the following `CONSTRUCT` query:

```sparql
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX cimex: <https://rawgit2.com/statnett/Talk2PowerSystem/main/demo1/cimex/>
construct {
    ?line cimex:connectedTo ?vl.     
} where { 
	?line a cim:ACLineSegment ; 
       cim:IdentifiedObject.name ?name ;
       ^cim:Terminal.ConductingEquipment/cim:Terminal.ConnectivityNode ?cn     .
    ?cn cim:ConnectivityNode.ConnectivityNodeContainer ?vl
}
```
Note how the diagram has two unconnected components, 
corresponding to the 300kV and 420kV voltage levels.

![Kristian300-ACLine-vizgraph.png](img/Kristian300-ACLine-vizgraph.png)

[click to see full graph](https://cim.ontotext.com/graphdb/graphs-visualizations?saved=c4603ded05584c05b5e1d3ec9b3ca643)