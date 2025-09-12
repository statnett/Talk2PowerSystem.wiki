# Overview

This page lists requirements for the first phase of BIM-CIM integration in order of immediate to lower priority. It also contains information about technical design by Graphwise to fulfil the requirements.

The list of requirements corresponds to some of the gaps in [BIM-CIM Semantic Interoperability](https://github.com/statnett/Talk2PowerSystem/wiki/BIM%E2%80%90CIM-Semantic-Interoperability). Closing those gaps is required as the components' data for power systems is partly provided in [BIM models](https://github.com/statnett/Talk2PowerSystem/wiki/BIM-data-for-CIM-components).

## Requirements in order of priority

### Immediate Priorities

1. Move the switch model to the IfcElectricalDomain schema - Mock up the switch example
2. Convert all class and attributes in AssetCatalogue to bSDD
3. Convert all relevant class and attributes in Asset to bSDD
4. Align all datatypes and units in CIM to bSDD
5. Use CIM17 for version 0.1 next version will use CIM18
6. CIM4Enterprise Asset.ttl: SPARQL to transform to the format BSDD expects then to JSON
7. Use one Identifier MRID/GUID

### Lower Priorities

8. GeoSPARQL alignment
9. Other ISO/IEC standard alignments with regard to Digital Twins for electrical energy system.
10. Use AAS (concerned with measurement). CIM used for system perspective (what is the capability of the switch to break). AAS used for individual perspective
11. Map IFC to CIM and back
12. This is individual product data - the expectation is that this is shared, but in our case CIM would be the master.

<img width="1335" height="747" alt="bim_cim_bsdd" src="https://github.com/user-attachments/assets/5d9ec016-af20-45ff-a52f-081e1f3d0a8f" />

## Technical Design

## References

[Semantic bSDD: Improving the GraphQL, JSON and RDF Representations of buildingSmart Data Dictionary.](https://linkedbuildingdata.net/ldac2023/files/papers/papers/LDAC2023_paper_1547.pdf)  Alexiev, V.; Radkov, M.; and Keberle, N. In Linked Data in Architecture and Construction (LDAC 2023), Matera, Italy, June 2023. 

https://bsdd.ontotext.com/

https://bsdd.ontotext.com/README.html

https://github.com/Accord-Project/bsdd

https://bsdd.ontotext.com/paper/paper.pdf

https://bsdd.ontotext.com/presentation/presentation.html