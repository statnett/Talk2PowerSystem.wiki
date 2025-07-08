
Task: https://github.com/statnett/Talk2PowerSystem_PM/issues/56
- Statnett to describe queries that can be answered only by Telemark-120
- Graphwise to analyse and describe (variety of data and volumetrics)
- Post issues that might need to be fixed, and give some estimates.
- Statnett/Graphwise to look if there's correlation of resources between Nordic44 and Telemark-120, 
  because cross-dataset questions maybe most interesting

# Intro

[Telemark-120](https://github.com/3lbits/CIM4NoUtility/tree/develop/Telemark-120) (formerly CIM4NoUtility and DIGIN10 Grunnprofil) is another dataset of the NO grid 
It includes extra kinds of data:
- Aviation obstacles
- Geospatial data
- Timeseries data ("schedules")

**TODO: the main problem is where to obtain ontologies for all the novel data in this dataset**

## Scope
"Map of the territory" from [FileNameStandard.adoc](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/docs/FileNameStandard.adoc), and complemented with actual files found (see [RDF Files to Load](#rdf-files-to-load))

"Roles"
- `HV1`: High Voltage
- `MV1`: Medium Voltage
- `LV1`: Low Voltage 
- `M1`: Manufacture 

Usual profiles (also found in ENTSO-E Conformance and Nordic44):
- `DL`: Diagram Layout
- `EQ`: Equipment Core
- `GL`: Geographical Location: but includes GeoJSON
- `OP`: Equipment Operation
- `SSH`: Steady State Hypothesis
- `SV`: State Variables
- `TP`: Topology

Assets (added recently to Nordi44)
- `AC`: Asset Catalog (as per manufacturer)
- `AS`: Asset information (as per owner)

Less usual profiles
- `CU`: Customer
- `SC`: Equipment Short Circuit
- `OR`: Object Registry
- `AO`: Aviation Obstacle
- Boundary Models:
  - `HV1-MV1_BM`: High Voltage - Medium Voltage
  - `MV1-LV1_BM`: Medium Voltage - Low Voltage 

Reference Data
- `BaseVoltage_RD`: Base Voltage
- `GeographicalRegion_RD`: Geographical Region 
- `MeasurementValueSource_RD`: Measurement Value Source
- `ReadingQualityType_RD`: Reading Quality Type
- `ReadingType_RD`: Reading Type

## Folders and Files
Clone the repo 
```
git clone git@github.com:3lbits/CIM4NoUtility.git
cd CIM4NoUtility
```
Show all folders and files (without `.git` folders)
```
ls -1RF .
```
Count files
```
ls -1RF .|grep -c '\*$'
263
```
Count folders
```
ls -1RF .|grep -c '/$'
33
```
List folders
```
find . -type d
./Code Scripts/Neo4J
./Code Scripts/Python
./Code Scripts/Python/cim-convert-tool
./Code Scripts/Python/cim-convert-tool/archive
./Code Scripts/Python/cim-convert-tool/archive/20230413
./Code Scripts/Python/cim-convert-tool/_config
./Code Scripts/Python/cim-convert-tool/_config/Archive
./Code Scripts/Python/cim-convert-tool/_config/Archive/Previous
./Code Scripts/Python/cim-convert-tool/_data
./Code Scripts/Python/cim-convert-tool/_data/CIMXML
./Code Scripts/Python/cim-convert-tool/_data/CIMXML_Output
./Code Scripts/Python/cim-convert-tool/_data/JSON-LD
./Telemark-120
./Telemark-120/Asset
./Telemark-120/Asset/CIMJSON-LD
./Telemark-120/Asset/CIMJSON-LD/AviationObstacle
./Telemark-120/Asset/CIMJSON-LD/AviationObstacle/jsonSchemas
./Telemark-120/Asset/CIMJSON-LD/AviationObstacle/jsonSchemas/SubSchemas
./Telemark-120/Asset/CIMXML
./Telemark-120/diagrams
./Telemark-120/diagrams/images
./Telemark-120/diagrams/png
./Telemark-120/diagrams/svg
./Telemark-120/docs
./Telemark-120/Grid
./Telemark-120/Grid/CIMJSON-LD
./Telemark-120/Grid/CIMXML
./Telemark-120/Schedule
./Telemark-120/Schedule/2022
./Telemark-120/Schedule/2022/03
./Telemark-120/Schedule/2022/03/30
./Telemark-120/Validation
```

## Docs
Important [docs](https://github.com/3lbits/CIM4NoUtility/tree/develop/Telemark-120/docs) that I list in subjective order of importance.

Modeling
- `Telemark-120ModelingNamingStandard.adoc`: 
- `Telemark-120ModelOverview.adoc`: 
- `AviationObstacleReporting.adoc`: lists all classes related to this model, 
  uses diagrams [ExtStructure_251024.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/ExtStructure_251024.png) and [ExtAviationObstacle_050924.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/ExtAviationObstacle_050924.png)

File manipulation
- [CIMJSON-LD.adoc](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/docs/CIMJSON-LD.adoc): describes conversion of primitives and CIM datatypes.
  - "Header and dataset" conversion rules seem the same as per [Sveino/Inst4CIM-KG/rdf-improved#fix-model-representation](https://github.com/Sveino/Inst4CIM-KG/tree/develop/rdf-improved#fix-model-representation)
  and as implemented in [fix-model.ru](https://github.com/Sveino/Inst4CIM-KG/blob/develop/rdf-improved/fix-model.ru)
- [ChangeManagement.adoc](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/docs/ChangeManagement.adoc): minor
- [ConvertingToCGMES30.adoc](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/docs/ConvertingToCGMES30.adoc): minor and maybe obsolete

- `KnownIssues.adoc`: 
- `mainReleaseNote.adoc`: 
- `MeasurementAndMeterReadingSpecification.adoc`: 
- `MeasurementType.adoc`: 
- `ModelingGuide.adoc`: 
- `StandardReferences.adoc`: 


## Diagrams
- [images](https://github.com/3lbits/CIM4NoUtility/tree/develop/Telemark-120/diagrams/images)
  - UML diagrams
    - [ExtStructure_251024.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/ExtStructure_251024.png): structures such as overhead (tower, pole, guy), underground, maritime.
      all are `nc-no:LocationResource` that is `geo:SpatialObject`.
    - [ExtAviationObstacle_050924.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/ExtAviationObstacle_050924.png): `nc-no:ACLineSegmentSpan` that extends `ACLineSegment`
      with physical characteristics (`maxHeight, maxWidth`)
      and `aviationObstackeLightingKind, aviationObstackeMarkingKind` enums
  - Examples
    - [Measurement-modeling-example-AssetInfo.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/Measurement-modeling-example-AssetInfo.png): 
      temperature monitoring of underground cable by using external sensor directly connected to the outside of the cable.
      Uses classes `MeasurementValueSource, Analog, AnalogValue, ACLineSegment, CableInfo`
      and `TemperatureSensor, RemoteSource, RemoteUnit, CommunicationLink`
    - [Measurement-modeling-example.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/Measurement-modeling-example.png): RDF diagram of the same, shows ConnectivityNodes and Terminals
    - [MeterReading-modeling-example.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/MeterReading-modeling-example.png): not sure
  - Whole network electrical diagrams
    - [Telemark-120-LV1_EQ.drawio.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/Telemark-120-LV1_EQ.drawio.png): Low-Voltage Equipment 
    - [Telemark-120-MV1_EQ.drawio.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/Telemark-120-MV1_EQ.drawio.png): Medium-Voltage Equipment 
    - [Telemark-120-Network-Model-Overview.drawio](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/images/Telemark-120-Network-Model-Overview.drawio): I imported it to [Lucid Chart](https://lucid.app/lucidchart/112e96f6-10dd-4f98-b590-dfd2f26e8289/edit?viewport_loc=-758%2C225%2C4396%2C1984%2CC1n5o7tXGtGxl&invitationId=inv_297ed124-00a0-485c-a70f-7b281059b38c)
      and saved it as [Telemark-120-Network-Model-Overview.png](img/Telemark-120-Network-Model-Overview.png)
      and [Telemark-120-Network-Model-Overview.svg](img/Telemark-120-Network-Model-Overview.svg)
- [png](https://github.com/3lbits/CIM4NoUtility/tree/develop/Telemark-120/diagrams/png) and [svg](https://github.com/3lbits/CIM4NoUtility/tree/develop/Telemark-120/diagrams/svg) electrical diagrams
 - [NeighborhoodDiagram.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/png/NeighborhoodDiagram.png): 
   shows the overall topological layout of `T_ENGENE, ENGENE, NEDENES` 
   and then `TELEMA2 04 CB1..7` (`cim:Substation` "Telemarkstien2 400 Volt Cable Box 1..7")
 - [Maps.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/png/Maps.png): same, but geospatial layout on a map
 - [ARENDAL.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/png/ARENDAL.png), `ENGENE, FROLAND, NEDENES`: electrical diagrams of these substations
 - [T_ENGENE.png](https://github.com/3lbits/CIM4NoUtility/blob/develop/Telemark-120/diagrams/png/T_ENGENE.png): diagram of Engene T-junction (simpler diagram)

# JSON-LD Representation
In addition to CIMXML this dataset includes JSON-LD
- [cim-convert-tool](https://github.com/3lbits/CIM4NoUtility/tree/develop/Code%20Scripts/Python/cim-convert-tool): CIMXML to CIMJsonLD and CIMJsonLD to CIMXML

```
cd CIM4NoUtility/Telemark-120/Asset/CIMJSON-LD
riot.bat --formatted trig Telemark-120-LV1_AS.jsonld > Telemark-120-LV1_AS.trig
```

## JSON-LD Pros
- Uses latest CIM namespaces (TODO check `no-nc` extensons)
```ttl
PREFIX cim:     <https://cim.ucaiug.io/ns#>
PREFIX eu:      <https://cim.ucaiug.io/ns/eu#>
```
- Uses `urn:uuid:` for resources, so there is no trouble with under-defined or divergent URLs
- Uses named graphs for models
- Uses the latest `dcat` representation of model metadata.
  - (Doesn't use differential models and the `dcat-cim` extensions)
- Uses strict naming conventions for `name` and `descripition`, and has `mRID`:
```ttl
<urn:uuid:fc57ebb1-8059-4dd7-9811-2129b912dd45>
  rdf:type                         cim:Terminal;
  cim:IdentifiedObject.name        "TELEMA2 04 T15";
  cim:IdentifiedObject.description "Telemarkstien2 400 Volt Terminal 15";
  cim:IdentifiedObject.mRID        "fc57ebb1-8059-4dd7-9811-2129b912dd45";
```

## JSON-LD Cons
- There are still a number of [open json issues](https://github.com/3lbits/CIM4NoUtility/issues?q=is%3Aissue%20json%20state%3Aopen) 
  (see all [json issues](https://github.com/3lbits/CIM4NoUtility/issues?q=is%3Aissue%20json))
- `Lexical form '2022-10-28T13:37:00Z' not valid for datatype XSD date`:
  Reported as [JSON-LD dct:issued: wrong datatype #361](https://github.com/3lbits/CIM4NoUtility/issues/361)
- Dataset metadata (model header) is in the default graph.
  This differs from the decision in Inst4CIM-KG and Nordic44
- Uses plain strings for some numeric values, eg
```json
    "cim:Asset.purchasePrice": "500.00",
```
- Uses JSON numbers for other numeric values
```json
  "cim:EndDevice.timeZoneOffset": 1.0,

  "cim:Conductor.length":        50.0,
  "cim:ACLineSegment.bch":        0.0,
  "cim:ACLineSegment.gch":        0.0,
  "cim:ACLineSegment.r":          0.015999999945951,
  "cim:ACLineSegment.x":          0.003769911221053,
```
Because JSON numbers don't have strict separation into integer, float and double, this results in some surprises.
```ttl
 cim:EndDevice.timeZoneOffset 1; # integer

 cim:Conductor.length        50; # integer
 cim:ACLineSegment.bch        0; # integer
 cim:ACLineSegment.gch        0; # integer
 cim:ACLineSegment.r          1.5999999945951E-2; # double, scientific notation
 cim:ACLineSegment.x          3.769911221053E-3;  # double, scientific notation
```
But these numbers are comparable and orderable, so that is fine.

## Round-tripping
[_data](_https://github.com/3lbits/CIM4NoUtility/tree/develop/Code%20Scripts/Python/cim-convert-tool/_data) is testing data to check
whether the round-tripping `CIMXML -> JSON-LD -> CIMXML_Output` provides correct results.
I diffed a few files and here are some problems:
- [JSONLD to XML swaps fields scenarioTime and description #358](https://github.com/3lbits/CIM4NoUtility/issues/358)
- Omitted metadata fields `dcat:keyword, dct:conformsTo, md:Model.profile`
- Omitted data fields: `eu:IdentifiedObject.shortName, eu:BoundaryPoint.isDirectCurrent, eu:BoundaryPoint.isExcludedFromAreaInterchange`
  - And probably other `eu, nc` properties since [_config](https://github.com/3lbits/CIM4NoUtility/tree/develop/Code%20Scripts/Python/cim-convert-tool/_config) is hard-coded for CIM17
- Numbers like `50` are converted to `50.0` (but that's very minor)

## XML vs JSON-LD Files
I want to make sure that 
- All XML files are also available as JSON-LD
- All round-trip test files (DIGIN10-30) are also available in the official distribution (Telemark-120)

```
find . -iname Telemark-120-*.jsonld -printf "%f\n" | perl -pe 's{Telemark-120-(.*).jsonld}{$1}' |sort> files-Telemark-jsonld.txt
find . -iname Telemark-120-*.xml    -printf "%f\n" | perl -pe 's{Telemark-120-(.*).xml}{$1}'    |sort> files-Telemark-xml.txt
find . -iname DIGIN10-30-*.jsonld   -printf "%f\n" | perl -pe 's{DIGIN10-30-(.*).jsonld}{$1}'        > files-DIGIN-jsonld.txt
find . -iname DIGIN10-30-*.xml      -printf "%f\n" | perl -pe 's{DIGIN10-30-(.*).xml}{$1}'           > files-DIGIN-xml.txt
```

A comparison of the file lists shows that is indeed the case.
The only differences are:
- `files-DIGIN-xml.txt` has the files twice (in folders `CIMXML` vs `CIMXML_Output`)
- `Telemark-120_AO.jsonld` is not included in the test files
- The test files are older

# RDF Files to Load
Given the checking we did in the previous section, the files to load are:
```
find . -iname Telemark-120*.jsonld
./Telemark-120/Asset/CIMJSON-LD/AviationObstacle/Telemark-120_AO.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-LV1_AS.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-LV1_CU.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-M1_AC.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-MV1_AS.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-MV1_CU.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-ReadingQualityType_RD.jsonld
./Telemark-120/Asset/CIMJSON-LD/Telemark-120-ReadingType_RD.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-BaseVoltage_RD.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-GeographicalRegion_RD.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-HV1-MV1_BM.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_DL.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_EQ.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_GL.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_OP.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_OR.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_SC.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-LV1_SSH.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MeasurementValueSource_RD.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1-LV1_BM.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1-LV1_SV.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1-LV1_TP.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1_DL.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1_EQ.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1_GL.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1_OP.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1_SC.jsonld
./Telemark-120/Grid/CIMJSON-LD/Telemark-120-MV1_SSH.jsonld
```

We zip them up to `Telemark-120-jsonld.zip` as follows:
```
find . -iname Telemark-120*.jsonld -exec zip -j Telemark-120-jsonld.zip {} \;
```
We use the `-j` option to junk (don't record) directory names.
This flattens the archive and makes it easier to peruse.
Of course, this is a matter of preference.

One more file needs to be loaded after converting from GeoJson to GeoSPARQL (see next):
```
Telemark-120-WattApp-GL.ttl
```

## Geospatial Data
Telemark-120 includes 3 kinds of Geospatial data:

CIM PositionPoint:
```
grep -c PositionPoint.xPosition */*/*.jsonld */*/*/*.jsonld | grep -v :0
Grid/CIMJSON-LD/Telemark-120-LV1_GL.jsonld:7
Grid/CIMJSON-LD/Telemark-120-MV1_GL.jsonld:13
```
- Convert to GeoSPARQL WKT using the same model as in [Nordic44#41 Convert Geographical Location to GeoSPAQL](https://github.com/statnett/Nordic44/issues/41#issuecomment-2783008522):

GeoJSON:
```
grep -c '"geometry": {' */*/*.geojson | grep -v :0
Grid/CIMJSON-LD/Telemark-120-LV1_GL.geojson:7
Grid/CIMJSON-LD/Telemark-120-MV1_GL.geojson:13
Grid/CIMJSON-LD/Telemark-120-WattApp-GL.geojson:1
```
- Ignore the first two files because they are present as CIM PositionPoint, see above
- Convert `Telemark-120-WattApp-GL.geojson` to GeoSPARQL WKT as per next section

GeoSPARQL:
```
grep -c asWKT */*/*.jsonld */*/*/*.jsonld | grep -v :0
Asset/CIMJSON-LD/AviationObstacle/Telemark-120_AO.jsonld:3
```
- Use the values from `asGeoJSON` to overwrite `asWKT`, 
  adding altitude and using types `POINT Z, LINESTRING Z, POLYGON Z`
  (see comment in [CIM4NoUtility#337](https://github.com/3lbits/CIM4NoUtility/issues/337#issuecomment-3044664907))
  - It's best to do this by hand
  - For example:
```
geo:asWKT "LINESTRING Z (8.7007293714585 58.41467201058505 20, 8.7007293 58.414672 20)^^geo:wktLiteral
```
- Drop `asGML, asGeoJSON` since GraphDB doesn't support them
- Load this file to a named graph (same URN as the `dcat:Dataset`)
 

## GeoJson Data

Telemark-120 includes some Geospatial data in GeoJSON:
- We don't need these 2 files because they are also present in 
- `Telemark-120-MV1_GL.geojson`: point coordinates of 13 medium-voltage Substations (eg L ARENDAL, L ENGENE-NEDENES, L T_ENGENE-ENGENE)
- `Telemark-120-LV1_GL.geojson`: point coordinates of 7 low-voltage Substations (eg "TELEMA2 04 CB4")
- `Telemark-120-WattApp-GL.geojson`: 1 Geospatial GridCapacity MAS1: 
  geometry and CapacitySchedule of the "Sandefjord business and industry area", 
  which is described as a [cim:Feeder](https://zepben.github.io/evolve/docs/cim/cim100/TC57CIM/IEC61970/Base/Core/Feeder/) 
  "A collection of equipment for organizational purposes, used for grouping distribution resources. The organization a feeder does not necessarily reflect connectivity or current operation state"

In addition to GeoJSON, this is also valid JSON-LD, but it has a variety of problems:
- [CIM4NoUtility#364 problems in geojson files and CapacitySchedule](https://github.com/3lbits/CIM4NoUtility/issues/364) shows how to convert, and describes the problems we found
- [PR CIM4NoUtility#368](https://github.com/3lbits/CIM4NoUtility/pull/368/) converts all files to trig/ttl.
  You can see the [3 ttl files in question in this commit](https://github.com/3lbits/CIM4NoUtility/pull/368/commits/163e9b216ac7447c0eb939da3cfba3603ba3b78e?file-filters%5B%5D=.ttl&show-viewed-files=true).

`Telemark-120-WattApp-GL.ttl` has this:
```ttl
<urn:uuid:971c4254-5365-4aaf-8fa6-02658b3f8e05> a dcat:Dataset, geojson:FeatureCollection ;
  dcterms:description "Geospartial GridCapacity MAS1"@en ;
  geojson:features <urn:uuid:58aee5a8-0cd9-467e-b5e7-180ac161d9b8> ;

<urn:uuid:58aee5a8-0cd9-467e-b5e7-180ac161d9b8> a geojson:Feature ;
  geojson:geometry [
    a geojson:Polygon ;
    geojson:coordinates ( ( ( 1.0229E1 5.9247E1 ) ( 1.0184E1 5.92E1 ) ( 1.0143E1 5.9139E1 )
      ( 1.0202E1 5.9138E1 ) ( 1.0276E1 5.9161E1 ) ( 1.0311E1 5.9229E1 ) ( 1.0229E1 5.9247E1 ) ) ) ;
  ] ;
  geojson:properties <urn:uuid:4e51e598-8948-4c85-b151-f44ffddc5545> .

<urn:uuid:4e51e598-8948-4c85-b151-f44ffddc5545> a cim:Feeder ;
  cim:IdentifiedObject.description "Sandefjord business and industry area"@en .
```

It's not our job to fix all problems, but we need to fix 2 things:
- Load the file to a named graph (same URN as the `dcat:Dataset`)
- Convert to GeoSPARQL WKT the same model as in [Nordic44#41 Convert Geographical Location to GeoSPAQL](https://github.com/statnett/Nordic44/issues/41#issuecomment-2783008522).
  It may be easier to do this by hand, given that the GeoJson coordinates have been rounded off and mangled to scientific notation:
```ttl
<urn:uuid:971c4254-5365-4aaf-8fa6-02658b3f8e05> {
  <urn:uuid:971c4254-5365-4aaf-8fa6-02658b3f8e05> a dcat:Dataset;
    dcterms:description "Geospartial GridCapacity MAS1"@en.

  <urn:uuid:4e51e598-8948-4c85-b151-f44ffddc5545> a cim:Feeder, geo:Feature ;
    cim:IdentifiedObject.description "Sandefjord business and industry area"@en;
    geo:hasGeometry <urn:uuid:58aee5a8-0cd9-467e-b5e7-180ac161d9b8> .

  <urn:uuid:58aee5a8-0cd9-467e-b5e7-180ac161d9b8> a geo:Geometry ;
    geo:asWKT "POLYGON (10.229020984659712 59.24698254345179, 10.18420614097019 59.19982925336586, 10.142883363023742 59.13888033657065, 10.202442484289662 59.13758660552921, 10.276357875828012 59.16126409167293, 10.310502518638259 59.22922084872761, 10.229020984659712 59.24698254345179)"^^geo:wktLiteral.
}
```

## Time-series Data

Telemark-120 includes some useful data that unfortunately is not in RDF.
[Schedule/2022/03/30](https://github.com/3lbits/CIM4NoUtility/tree/develop/Telemark-120/Schedule/2022/03/30) are mere JSON, not JSONLD.

# Data Statistics
- https://cim.ontotext.com/graphdb/sparql
- Created repo `telemark-120` with OWL-RL-optimized reasoning
- Loaded `Telemark-120-jsonld.zip`: Imported successfully in 2s. Added 12064 statements.

## Prefixes
The following prefixes are used in JSON-LD (except `nc-no`), but we put them in a separate file `prefixes.ttl` so they are also ingested as repository namespaces.
```ttl
PREFIX cim:     <https://cim.ucaiug.io/ns#>
PREFIX eu:      <https://cim.ucaiug.io/ns/eu#>
PREFIX nc-no:   <https://cim4.eu/ns/nc-no#>
PREFIX dcat:    <http://www.w3.org/ns/dcat#>
PREFIX dcterms: <http://purl.org/dc/terms/>
PREFIX geo:     <http://www.opengis.net/ont/geosparql#>
PREFIX prov:    <http://www.w3.org/ns/prov#>
```

Note: posted enhancement request [GDB-12329](https://graphwise.atlassian.net/browse/GDB-12329) ingest JSON-LD prefixes as repo namespaces.

## Classes
```sparql
PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX owl: <http://www.w3.org/2002/07/owl#>
select ?x (count(*) as ?c) {
    [] a ?x
    filter(!strstarts(str(?x),str(rdf:)))
    filter(!strstarts(str(?x),str(rdfs:)))
    filter(!strstarts(str(?x),str(owl:)))
} group by ?x order by ?x
```
87 classes:
- Models: 26 `dcat:Dataset` with 21 `dcterms:PeriodOfTime` (temporal coverage)
- GeoSPARQL: 4 `geo:Feature` with 3 `geo:Geometry` about AviationObstacles.
  - Please note this doesn't include [GeoJson Data](#geojson-data) that is not yet converted to RDF/GeoSPARQL.
  - Eg `urn:uuid:7d8a6fba-409a-4dc0-9b1b-f1d46668366e` has `geo:asWKT, geo:asGeoJSON, geo:asGML` geometry representations
  - Raised issue https://github.com/3lbits/CIM4NoUtility/issues/362 Problems in GeoSPARQL geometry examples

# Correlation to Nordic44

Svein: Yes, there is correlation between mRIDs in Nordic44 and Telemark-120. I already put out a model that integrates Nordic44 and Telemark-120
