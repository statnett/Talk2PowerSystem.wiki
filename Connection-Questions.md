Task: https://github.com/statnett/Talk2PowerSystem_PM/issues/33

﻿[Demo1](Demo1) raises some questions about connectivity.
[Q1.3 Substation Connectivity](Demo1#q13-substation-connectivity) asked about "OSLO":
```sparql
PREFIX cimex: <https://rawgit2.com/statnett/Talk2PowerSystem/main/demo1/cimex/>
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
select ?sub1Name ?lineName ?sub2Name {
    values ?sub1Name {"OSLO"}
    ?sub1 a cim:Substation; cim:IdentifiedObject.name ?sub1Name;
      cimex:connectedThroughPart ?line.
    ?line a cim:Line; cim:IdentifiedObject.name ?lineName.
    ?sub2 a cim:Substation; cim:IdentifiedObject.name ?sub2Name;
      cimex:connectedThroughPart ?line.
    filter(?sub1 != ?sub2)
}
```
It returns 15 results.
In particular, the query claims that OSLO is connected through `Line` "LC 420SYLLING-HAGAFOSS"
to all these substations: SYLLING, STAVANGER, KVILLDAL, HAGAFOS.
But I thought the `Line` with such name connects only SYLLING to HAGAFOSS??

## Substations Connected Directly

This made me doubt whether [Inference](Inference) is correct, and maybe `cimex:connectedThroughPart` made too many connections.
After much digging, this query finds substation parts connected directly (not through a `Line`).
Please note that `cimex:hasPartTransitive, cimex:isPartTransitive` are used only to find such parts, 
but the connection is checked with explicit (non-inferred) props,
and the part names clearly indicate to which substation they belong
(saved query `part-conns`):

```sparql
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX cimex: <https://rawgit2.com/statnett/Talk2PowerSystem/main/demo1/cimex/>
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
select ?name1 ?type1 ?part1 ?part1type ?connNode ?part2 ?part2type ?name2 ?type2 {
 values (?name1 ?name2) {("OSLO" "SYLLING")}
 ?x1 cim:IdentifiedObject.name ?name1; sesame:directType ?type1.
 ?x2 cim:IdentifiedObject.name ?name2; sesame:directType ?type2.
 ?p1 cim:IdentifiedObject.name ?part1; sesame:directType ?part1type.
 ?p2 cim:IdentifiedObject.name ?part2; sesame:directType ?part2type.
 ?cn cim:IdentifiedObject.name ?connNode.
 ?x1 cimex:hasPartTransitive ?p1.
 ?p2 cimex:isPartTransitive ?x2.
 ?p1 cim:ConductingEquipment.Terminals/cim:Terminal.ConnectivityNode ?cn.
 ?cn cim:ConnectivityNode.Terminals/cim:Terminal.ConductingEquipment ?p2.
}
```

![](img/parts-OSLO-SYLLING.png)

A `BusbarSection` and a `LinearShuntCompensator` at SYLLING are connected directly to a `PowerTransformer` at OSLO.
Sylling to Oslo is at least 15km (46km by road), so shouldn't there be a `Line` connecting them?
I thought `ConnectivityPoint` is a point feature, can it be a long piece of Conductor?

Another problem is that `ConnectivityNode` [names are non-canonical strings](https://github.com/statnett/Talk2PowerSystem/issues/14#issuecomment-2668811764) (have trailing spaces).

## Lines Connected Directly

Similarly, I thought that `Lines` are connected through `Substations`.
This query finds 86 `Line-Line` connected pairs and 50 `Line-Substation` connected pairs that are in different regions (saved query `line-conns`);
(there are 201 `Line-Line` pairs and 564 `Line-Substation` pairs in total):

```sparql
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
PREFIX cimex: <https://rawgit2.com/statnett/Talk2PowerSystem/main/demo1/cimex/>
select ?lineName ?regName ?otherName ?type ?otherRegName where {
    ?line a cim:Line; cim:IdentifiedObject.name ?lineName; cimex:connectedThroughPart ?other.
    ?line (cim:Line.Region|cim:Substation.Region) ?reg.
    ?reg cim:IdentifiedObject.name ?regName.
    ?other sesame:directType ?type; cim:IdentifiedObject.name ?otherName
    filter(if(?type=cim:Line, ?lineName<?otherName, ?line != ?other))
    ?other (cim:Line.Region|cim:Substation.Region) ?otherReg.
    ?otherReg cim:IdentifiedObject.name ?otherRegName
    filter(?reg != ?otherReg)
}
```
For the first `Line-Line` pair ("LC 420HJALTA-RINGHALS 1" and "LC 420RINGHALS-HALDEN  1") 
we can use [the previous query](https://cim.ontotext.com/graphdb/sparql?name=part-conns&infer=true&sameAs=true&query=PREFIX%20cim%3A%20%3Chttp%3A%2F%2Fiec.ch%2FTC57%2F2013%2FCIM-schema-cim16%23%3E%0APREFIX%20cimex%3A%20%3Chttps%3A%2F%2Frawgit2.com%2Fstatnett%2FTalk2PowerSystem%2Fmain%2Fdemo1%2Fcimex%2F%3E%0APREFIX%20sesame%3A%20%3Chttp%3A%2F%2Fwww.openrdf.org%2Fschema%2Fsesame%23%3E%0Aselect%20%3Fname1%20%3Ftype1%20%3Fpart1%20%3Fpart1type%20%3FconnNode%20%3Fpart2%20%3Fpart2type%20%3Fname2%20%3Ftype2%20%7B%20%0A%20values%20(%3Fname1%20%3Fname2)%20%7B(%22LC%20420HJALTA-RINGHALS%201%22%20%22LC%20420RINGHALS-HALDEN%20%201%22)%7D%0A%20%3Fx1%20cim%3AIdentifiedObject.name%20%3Fname1%3B%20sesame%3AdirectType%20%3Ftype1.%0A%20%3Fx2%20cim%3AIdentifiedObject.name%20%3Fname2%3B%20sesame%3AdirectType%20%3Ftype2.%0A%20%3Fp1%20cim%3AIdentifiedObject.name%20%3Fpart1%3B%20sesame%3AdirectType%20%3Fpart1type.%0A%20%3Fp2%20cim%3AIdentifiedObject.name%20%3Fpart2%3B%20sesame%3AdirectType%20%3Fpart2type.%0A%20%3Fcn%20cim%3AIdentifiedObject.name%20%3FconnNode.%20%20%20%20%20%0A%20%3Fx1%20cimex%3AhasPartTransitive%20%3Fp1.%0A%20%3Fp2%20cimex%3AisPartTransitive%20%3Fx2.%0A%20%3Fp1%20cim%3AConductingEquipment.Terminals%2Fcim%3ATerminal.ConnectivityNode%20%3Fcn.%20%0A%20%3Fcn%20cim%3AConnectivityNode.Terminals%2Fcim%3ATerminal.ConductingEquipment%20%3Fp2.%0A%7D%0A) to find exactly which parts are connected:
it's the ACLineSegments "420HJALTA-RINGHALS 1" and "420RINGHALS-HALDEN 1",
at `ConnectivityNode` "RINGHALS    ".

I thought there needs to be some equipment between the lines?

# Correct Modeling
This diagram shows how things should be: an ACLineSegment of KRISTIAN-ARENDAL is connected to a disconnector at KRISTIAN.
Substations are connected only through Lines, and Lines are not connected directly to each other:

![image](https://github.com/user-attachments/assets/512fa1fa-82b5-463a-84d6-fb747f99c423)

# Resolution
Substations should in principle not be connected to each other without an AC or DC line bewtween. We don't expect this issue in a real model where the CIM-modelling team executes their modelling according to strict, common guidelines. In a real system the modelling error should not appear because the modelling team executes the modelling in line with strict guidelines. Even if it did appear, it should be detected by the automatic consistency tests that are run as part of the model merging process. The best solution is therefore to fix the model so that is does not contain the error, i.e. by adding AC-lines and any other lacking components.    