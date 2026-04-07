<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [Intro](#intro)
    - [Example](#example)
- [Visual Graphs](#visual-graphs)
    - [Voltage Level Diagram](#voltage-level-diagram)
    - [Lines and Voltage Levels](#lines-and-voltage-levels)
    - [Network Area Diagram (all)](#network-area-diagram-all)

<!-- markdown-toc end -->

# Intro

Visual Graphs are a straightforward way to explore and inspect particular sub-graphs of a given Knowledge Graph.
They are constructed via a dedicated page in the GraphDB workbench by expressing a series of SPARQL queries, declaring
- **Starting Point**: the initial state of the graph
- **Graph Expansion**: `CONSTRUCT` query expressing how the graph is to be expanded
- **Node Basics**: what labels, color, size to show for nodes
- **Edge Basics**: what labels to show for edges
- **Node extras**: key-value pairs of extra information to display in nodes

Note the difference between **advanced graph configurations** and **saved graphs**:
- *advanced graph configurations* are sets of queries determining how a graph is constructed
  They are dependent on a fixed or user provided input and
  are laid out automatically by a layout algorithm.
- *saved graphs* are visualizations which once generated are graphically laid out by hand.

Refer to [the documentation](https://graphdb.ontotext.com/documentation/10.8/visualize-and-explore.html#create-your-own-visual-graph) for a full walkthrough.

This page covers GraphDB Visual Graphs. For other visualization approaches see:
- [Electrical Diagrams](Electrical-Diagrams) -- PowSyBl Single-Line and Network-Area Diagrams
- [Blog: Mapping Electrical Resources with GeoSPARQL](Blog-Mapping-Electrical-Resources-with-GeoSPARQL) -- Geospatial map visualizations
- [Diagrams](Diagrams) -- Overview of all visualization options

## Example
The CONSTRUCT query in the **graph expansion** can contain arbitraty logic
and express triples that are not present in the data.
This can lead to visual graphs which may differ from the original data.

This is very useful for the purpose of illustration and simplification and is used here.
In  Both examples below, the `^cim:Terminal.ConnectivityNode/cim:Terminal.ConnectivityNode` property path
between various equipment nodes and `cim:ConnectivityNode`,
is shortened as `cimr:connectedTo`, effectively omitting `cim:Terminal` nodes from the visual graph.

For CIM RDF this is the **node basics** query

```sparql
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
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

# Visual Graphs

Currently several configurations and associated saved graphs,
based on Nordic44 and Telemark-120, are visible on [cim.ontotext.com](https://cim.ontotext.com/graphdb/graphs-visualizations).

## Voltage Level Diagram

The `Voltage Level Diagram` [visual graph configuration](https://cim.ontotext.com/graphdb/graphs-visualizations?config=99638482586148159e97fb379901dc54)
displays the equipment and connections within a particular voltage level.

The expansion is based on the following CONSTRUCT query,
where `?node` is bound to a node of type `cim:VoltageLevel`


```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX cimr: <https://cim.ucaiug.io/rules#>
construct {
        ?cn cimr:connectedTo ?eq .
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
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX cimr: <https://cim.ucaiug.io/rules#>
construct {
    ?line cimr:connectedTo ?vl.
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

## Network Area Diagram (all)

The combined PowSyBl Network Area Diagram shows all voltage levels and their interconnections
across both Nordic44 and Telemark-120.
It is generated as described in [Electrical Diagrams](Electrical-Diagrams).

![PowSyBl-NAD-all.png](img/PowSyBl-NAD-all.png)
