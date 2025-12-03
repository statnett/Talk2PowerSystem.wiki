<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [Intro](#intro)
    - [Diagrammable PSRs](#diagrammable-psrs)
- [Generate Diagram Metadata](#generate-diagram-metadata)
- [Generate Diagrams](#generate-diagrams)
    - [Running Python](#running-python)
- [Example Diagrams](#example-diagrams)
    - [Substation](#substation)
    - [Two Substations](#two-substations)
    - [Network Area Diagram ](#network-area-diagram)
    - [Network Area Diagram of SubGeographicalArea](#network-area-diagram-of-subgeographicalarea)

<!-- markdown-toc end -->

# Intro

We use [PowSyBl Diagram](https://github.com/powsybl/powsybl-diagram) ([docs](https://powsybl.readthedocs.io/projects/powsybl-diagram/latest/)) to generate two kinds of electrical diagrams:
- Network-area diagrams (NAD). 
  - These show voltage levels as nodes, and the lines and transformers between voltage levels as edges
  - Can display the whole grid, one or several voltage levels, and the neighborhood of one or several voltage levels up to a given depth
- Single-line diagrams (SLD). 
  - These show equipment (switches, disconnectors, busbars, voltage levels, power transformers, loads, generators), 
    adjacent Lines, voltages and input/output flows
  - Can display one or several substations, voltage levels or areas
  - If several substations are requested, the user needs to provide a 2D array of their MRIDs and they are laid out in a matrix exactly like the 2D array

![img/PowSyBl-nad-sld-diagrams.png](img/PowSyBl-nad-sld-diagrams.png)

Other kinds of electrical diagrams can be found in:
- [Dataset Telemark 120#diagrams](Dataset-Telemark-120#diagrams) in this wiki, and [CIM4NoUtility/Telemark-120/diagrams/svg](https://github.com/3lbits/CIM4NoUtility/tree/main/Telemark-120/diagrams/svg) in the respective github repo:
  at least 5 kinds of diagrams, some of them instantiated for about 10 substations
- [Nordic44/Grid/svg](https://github.com/statnett/Nordic44/tree/main/instances/Grid/svg): 3 kinds of CimDesk substation diagrams, 

## Diagrammable PSRs
Let's count Nordic44+Telemark120 Power System Resources (PSR) that can be diagrammed by PowSyBl.
TODO: amend the page [Areas and Zones](Areas-and-Zones)

```sparql
PREFIX nc: <https://cim4.eu/ns/nc#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
select ?type (count(*) as ?c) {
    values ?type {cim:Substation cim:VoltageLevel cim:GeographicalRegion cim:SubGeographicalRegion cim:ControlArea nc:SchedulingArea nc:BiddingZone cim:LoadArea cim:SubLoadArea}
    ?x a ?type
} group by ?type order by ?type
```
| ?type                     | ?c |
|---------------------------|----|
| cim:ControlArea           |  5 |
| cim:GeographicalRegion    |  1 |
| cim:LoadArea              |  5 |
| cim:SubGeographicalRegion | 11 |
| cim:SubLoadArea           | 12 |
| cim:Substation            | 55 |
| cim:VoltageLevel          | 60 |
| nc:BiddingZone            | 45 |
| nc:SchedulingArea         | 11 |

Note: PowSyBl can diagram directly substations and voltage levels.
But we can diagram all voltage levels within an area, so we also count different kinds of areas present in our data.

Let's count relations between all these PSRs:
```sparql
PREFIX onto: <http://www.ontotext.com/>
PREFIX nc: <https://cim4.eu/ns/nc#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
select ?type1 ?p ?type2 (count(*) as ?c) 
from onto:explicit {
  values ?type1 {cim:Substation cim:VoltageLevel cim:GeographicalRegion cim:SubGeographicalRegion cim:ControlArea nc:SchedulingArea nc:BiddingZone cim:LoadArea cim:SubLoadArea}
  values ?type2 {cim:Substation cim:VoltageLevel cim:GeographicalRegion cim:SubGeographicalRegion cim:ControlArea nc:SchedulingArea nc:BiddingZone cim:LoadArea cim:SubLoadArea}
  ?x a ?type1.
  ?x ?p ?y.
  ?y a ?type2.
} group by ?type1 ?p ?type2 order by ?type1 ?p ?type2
```
| ?type1                    | ?p                               | ?type2                    | ?c |
|---------------------------|----------------------------------|---------------------------|----|
| cim:ControlArea           | cim:ControlArea.EnergyArea       | cim:LoadArea              |  4 |
| cim:SubGeographicalRegion | cim:SubGeographicalRegion.Region | cim:GeographicalRegion    | 11 |
| cim:SubLoadArea           | cim:SubLoadArea.LoadArea         | cim:LoadArea              | 12 |
| cim:Substation            | cim:Substation.Region            | cim:SubGeographicalRegion | 55 |
| cim:VoltageLevel          | cim:VoltageLevel.Substation      | cim:Substation            | 60 |
| nc:SchedulingArea         | nc:SchedulingArea.BiddingZone    | nc:BiddingZone            | 11 |
| nc:SchedulingArea         | nc:SchedulingArea.ControlArea    | cim:ControlArea           | 11 |

Let's show this as a diagram:
```mermaid
graph TD
  V(cim:VoltageLevel)
  F(cim:Substation)
  C(cim:SubGeographicalRegion)
  G(cim:GeographicalRegion)
  SL(cim:SubLoadArea)
  L(cim:LoadArea)
  CA(cim:ControlArea)
  SA(nc:SchedulingArea)
  BZ(nc:BiddingZone)
  V  --> |60\n cim:VoltageLevel.Substation      | F
  F  --> |55\n cim:Substation.Region            | C
  C  --> |11\n cim:SubGeographicalRegion.Region | G
  SL --> |12\n cim:SubLoadArea.LoadArea         | L
  CA --> |4 \n cim:ControlArea.EnergyArea       | L
  SA --> |11\n nc:SchedulingArea.BiddingZone    | BZ
  SA --> |11\n nc:SchedulingArea.ControlArea    | CA
```
We see that only `cim:GeographicalRegion cim:SubGeographicalRegion` are related to `cim:Substation cim:VoltageLevel`, the other kinds of areas are not.

# Generate Diagram Metadata
We write a number of CONSTRUCT queries to make RDF that describes diagram instances.
[These queries](https://github.com/statnett/Talk2PowerSystem/tree/main/diagram/queries) select appropriate PSRs for PowSyBl diagramming:

| Query                                | cimr:DiagramKind.PowSyBl- | PSRs                                                                                        |
|--------------------------------------|---------------------------|---------------------------------------------------------------------------------------------|
| PowSyBl-SLD-substation.rq            | SingleLineDiagram         | Substation                                                                                  |
| PowSyBl-SLD-2substations.rq          | SingleLineDiagram-Multi   | Substation pairs connected through a Line or directly (that's a Nordic44 modeling shortcut) |
| PowSyBl-NAD-all.rq                   | NetworkAreaDiagram        | Full NAD of all voltage levels                                                              |
| PowSyBl-NAD-SubGeographicalRegion.rq | NetworkAreaDiagram        | NAD of voltage levels in a SubGeographicalRegion                                            |

The metadata uses `cimr:Diagram` terms as described at page [Diagrams](Diagrams),
and as defined in `cimr-diagrams.ttl`.

Eg the query for Substations looks like this:
```sparql
PREFIX afn: <http://jena.apache.org/ARQ/function#>
PREFIX cimr: <https://cim.ucaiug.io/rules#>
PREFIX nc: <https://cim4.eu/ns/nc#>
PREFIX cim: <https://cim.ucaiug.io/ns#>

construct {
  ?diag a cimr:Diagram; cimr:Diagram.kind cimr:DiagramKind.PowSyBl-SingleLineDiagram;
    cim:IdentifiedObject.name ?diagName; cim:IdentifiedObject.mRID ?diagMrid; cim:IdentifiedObject.description ?diagDescr;
    cimr:Diagram.PowerSystemResource ?psr; cimr:Diagram.mRIDs ?mrids; cimr:Diagram.link ?link
} 
where {
  {select * {?psr a cim:Substation; cim:IdentifiedObject.name ?psrName; cim:IdentifiedObject.mRID ?psrMrid}}
  bind(uuid() as ?diag)
  bind(afn:localname(?diag) as ?diagMrid)
  bind(replace(?psrName," ","-") as ?psrSlug)
  bind(concat("Diagram of substation ",?psrName) as ?diagName)
  bind(concat("PowSyBl Single-Line-Diagram of substation ",?psrName) as ?diagDescr)
  bind(concat('"',?psrMrid,'"') as ?mrids)
  bind(concat("PowSyBl-SLD-substation-",?psrSlug,".svg") as ?link)
}
```
Note: we need to select triple patterns in a subquery before `bind(uuid() as ?diag)` 
to work around the bug [uuid() sometimes yields same result over different query solutions](https://github.com/Ontotext-AD/graphdb-workbench/issues/242).

It produces metadata like this:
```ttl
<urn:uuid:09b2d4e9-eea2-4325-9716-b77b974efbbc> a cimr:Diagram;
  cimr:Diagram.kind cimr:DiagramKind.PowSyBl-SingleLineDiagram;
  cim:IdentifiedObject.name "Diagram of substation TELEMA2 04 CB6";
  cim:IdentifiedObject.mRID "09b2d4e9-eea2-4325-9716-b77b974efbbc";
  cim:IdentifiedObject.description "PowSyBl Single-Line-Diagram of substation TELEMA2 04 CB6";
  cimr:Diagram.PowerSystemResource <urn:uuid:811613d5-c44f-4daa-9dc1-03005740a4e5>;
  cimr:Diagram.mRIDs '"811613d5-c44f-4daa-9dc1-03005740a4e5"';
  cimr:Diagram.link "PowSyBl-SLD-substation-TELEMA2-04-CB6.svg" .
```

The metadata for all diagrams is concatenated as `diagrams.ttl`.

# Generate Diagrams
This query SELECTS a table of parameters to drive PowSyBl diagram generation:
```sparql
select ?kind ?mrids ?link {
  ?x a cimr:Diagram; 
    cimr:Diagram.kind ?kindUrl;
    cimr:Diagram.mRIDs ?mrids;
    cimr:Diagram.link ?link.
  bind(strafter(str(?kindUrl),"PowSyBl-") as ?kind)
}
```
It can be run in two ways:
- On `diagrams.ttl` using Jena ARQ (currently we use this way)
- Or the turtle file can be loaded in GraphDB first, then the query can be run using `curl`

The result is saved as `diagrams.tsv` and looks like this.
`mrids` is a string representation of the Python parameter that needs to be passed to PowSyBl

| ?kind                     | ?mrids                                             | ?link                                               | What is mrids                        |
|---------------------------|----------------------------------------------------|-----------------------------------------------------|--------------------------------------|
| "SingleLineDiagram"       | "\"f17696b8-9aeb-11e5-91da-b8763fd99c5f\""         | "PowSyBl-SLD-substation-VYBORG_HVDC.svg"            | single value                         |
| "SingleLineDiagram-Multi" | "[[\"f17695fe-9aeb-11e5-91da-b8763fd99c5f\",...]]" | "PowSyBl-SLD-2substations-AJAURE-and-GRUNDFORS.svg" | 2D vector consisting of a single row |
| "NetworkAreaDiagram"      |                                                    | "PowSyBl-NAD-all.svg"                               | none                                 |
| "NetworkAreaDiagram"      | "(\"d82114b7-09c0-4cb4-b9c8-19a5fdaf991a\",...)"   | "PowSyBl-NAD-SubGeographicalRegion-DSO-V.svg"       | array                                |

IMPORTANT: I hoped that TSV export will omit all the ugly quoting but unfortunately that's not the case.
So we need to use proper TSV parsing to ensure that `mrids` pases through ok.

## Running Python
We use the Python version of PowSyBl (which is on par with the Java version).

The Python script TODO:
- Loads a zip of Nordic44 and Telemark120 Grid data to PowSyBl
- Loads the above TSV and iterates over each row
- Saves each genrated diagram to folder `tsv` using the filename provided in `link`


# Example Diagrams
This section gives an example of each of the generated diagrams:

## Substation
Arendal:

![](img/PowSyBl-1-substation-Arendal.png)

## Two Substations
Kristiansand and Arendal:

![](img/PowSyBl-2-substations.png)

## Network Area Diagram 
All voltage levels in Nordic44 (Telemark120 is not shown, but is present in `PowSyBl-NAD-all.svg`).

![](img/PowSyBl-network-area-Nordic44.png)

## Network Area Diagram of SubGeographicalArea

TODO
