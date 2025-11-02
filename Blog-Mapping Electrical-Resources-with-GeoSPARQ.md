Date: 2025-10-31.
Author: Nikola Tulechki

# Mapping Electrical Resources with GeoSPARQL

Objects in CIM often have a geospatial component. 
Power stations have specific locations, power lines follow defined routes across (such as finding all objects within a bounding box) can provide valuable insights into the power system infrastructure.

## Representing Geometries in RDF with GeoSPARQL

To manipulate geospatial objects in GraphDB, we must use the "GeoSPARQL Ontology" to represent them (see the GraphDB [documentation](https://graphdb.ontotext.com/documentation/11.0/geosparql-support.html) on GeoSPARQL support).
In working with CIM data, we strive to reuse existing RDF resources as much as possible, and they map nicely to the GeoSPARQL Ontology:
*  `cim:PowerSystemResource` nodes with geospatial information receive the type `geo:Feature`.
*  `cim:Location` objects receive the type `geo:Geometry` and hold the geospatial information in the form of a WKT literal. 
*  The `geo:hasGeometry` relation connects Features and Geometries, parallel to the `cim:PowerSystemResource.Location` relation from CIM.

Below is an example of the geometry of the 300OSLO-ASKER AC line segment [urn:uuid:f1769c68-9aeb-11e5-91da-b8763fd99c5f](https://cim.ontotext.com/graphdb/resource?uri=urn:uuid:f1769c68-9aeb-11e5-91da-b8763fd99c5f&role=subject):

```turtle
<urn:uuid:f1769c68-9aeb-11e5-91da-b8763fd99c5f> a cim:ACLineSegment, geo:Feature ;
cim:IdentifiedObject.name        "300OSLO-ASKER" ;
geo:hasGeometry                  urn:uuid:0ecda9c5-8ead-4a46-9c85-0ee083cff821 ;
cim:PowerSystemResource.Location urn:uuid:0ecda9c5-8ead-4a46-9c85-0ee083cff821 ;
.
<urn:uuid:0ecda9c5-8ead-4a46-9c85-0ee083cff821>
a cim:Location, geo:Geometry .
geo:asWKT "LINESTRING(10.5884369676798 59.9186412503614, 10.7850931467799 59.9405454311513)"^^geo:wktLiteral
```
Note the WKT (or [Well Known Text](https://en.wikipedia.org/wiki/Well-known_text_representation_of_geometry)) string defining the geospatial information. 
In this case, it's a simple line defined by two pairs of coordinates. 
Such geometries can become quite complex, and tools like the [WKT Playground](https://clydedacruz.github.io/openstreetmap-wkt-playground/) are useful for decoding and constructing them.

This [query](https://cim.ontotext.com/graphdb/sparql?name=Unnamed%2011&query=PREFIX%20sesame%3A%20%3Chttp%3A%2F%2Fwww.openrdf.org%2Fschema%2Fsesame%23%3E%0APREFIX%20geo%3A%20%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX%20cim%3A%20%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0Aselect%20%3Ft%20(count(*)%20as%20%3Fc)%20%7B%0A%20%20%20%20%3Fx%20sesame%3AdirectType%20%3Ft%20%3B%20%0A%20%20%20%20cim%3AIdentifiedObject.name%20%3Fname%20%3B%20%0A%20%20%20%20geo%3AhasGeometry%20%5B%5D%0A%20%20%20%20filter(!sameTerm(%3Ft%2Cgeo%3AFeature))%0A%7D%20group%20by%20%3Ft&infer=true&sameAs=true) counts all objects that currently have geometries on the public CIM endpoint.  

## Visualizing geospatial information 

One of the most useful features of geospatial information is the ability to visualize it on a map.
Unfortunately, GraphDB does not currently have built-in mapping support, but there exist a number of third-party tools which work out of the box with WKT RDF.
One such tool is YasGUI, which we use for the examples here, running on the public endpoint at cim.ontotext.com. 
This [query](https://api.triplydb.com/s/d1-VjjzzJ), for example, shows all the geometries present in the data on a map. 

![](img/geosparql-ac-lines.png)

## Geospatial queries and functions

Besides visualization, geospatial data can also be queried and reasoned upon directly in GraphDB.
The relationships between geospatial objects—such as intersection and overlap—and the distance between them,
as well as their geospatial characteristics (such as the area of a polygon), are accessible via a series of [SPARQL functions](https://graphdb.ontotext.com/documentation/11.0/geo-spatial-extensions.html#extension-query-functions).

Here are some example queries that fetch all geometries which intersect the Sandefjord business and industry area:

In this first example, we use the function `geof:sfIntersects` 
and fetch both geometries from the data:

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
SELECT * WHERE {
    bind(<urn:uuid:4e51e598-8948-4c85-b151-f44ffddc5545> as ?psr1) #Sandefjord_business_and_industry_area
    ?psr1 a geo:Feature ;
          geo:hasGeometry ?loc1 .
    ?loc1 a geo:Geometry;
    geo:asWKT ?wkt1 .
    
    ?psr2 a geo:Feature ; 
          geo:hasGeometry ?loc2 ;
    	  cim:IdentifiedObject.name ?name2 .
    ?loc2 a geo:Geometry;
    	  geo:asWKT ?wkt2 ;
    
    filter(geof:sfIntersects(?wkt1,?wkt2))
}
```
[see result](https://api.triplydb.com/s/L7BQHr9pI)

In this second example, we use the magic predicate `geo:sfIntersects`,
which relies on an underlying geospatial index, making querying large datasets efficient and possible.

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
SELECT * WHERE {
    bind(<urn:uuid:4e51e598-8948-4c85-b151-f44ffddc5545> as ?psr1) #Sandefjord_business_and_industry_area
    ?psr1 a geo:Feature ;
          geo:hasGeometry ?loc1 .
    ?loc1 a geo:Geometry;
    geo:asWKT ?wkt1 .
    
    ?psr2 a geo:Feature ; 
          geo:hasGeometry ?loc2 ;
    	  cim:IdentifiedObject.name ?name2 .
    ?loc2 a geo:Geometry;
    	  geo:asWKT ?wkt2 .
    
    ?loc1 geo:sfIntersects ?loc2 .
}
```
[see result](https://api.triplydb.com/s/Z8VjVNdK_)

In this third example, instead of fetching the geometry from the data, we construct a rectangle directly in the query. 
This query construction pattern is useful for workflows involving bounding boxes.

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
SELECT * WHERE {
  bind("POLYGON((9.781351089477539 60.718296868537124,9.816219806671143 59.94741379052206,12.15358257293701 59.92807630232278,12.245099544525145 60.7278039605813,9.781351089477539 60.718296868537124))"^^geo:wktLiteral as ?wkt) .
   ?psr2 geo:hasGeometry ?geo2 ; 
    cim:IdentifiedObject.name ?name2 . 
    ?geo2 geo:asWKT ?wkt2 .
    filter(geof:sfIntersects(?wkt,?wkt2))
}
```
[see result](https://api.triplydb.com/s/Up7ub_Rc9)

And here is a query ordering all geometries according to their distance from an arbitrary point:

```sparql
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
PREFIX uom: <http://www.opengis.net/def/uom/OGC/1.0/>
SELECT * WHERE {
  bind("POINT(10.221405029296875 59.129453854784)"^^geo:wktLiteral as ?my_pos) #Sandefjord
  
  ?psr a geo:Feature ; 
  		geo:hasGeometry ?loc ;
        cim:IdentifiedObject.name ?wktLabel .
  ?loc a geo:Geometry; geo:asWKT ?wkt .
    
  bind(geof:distance(?my_pos, ?wkt, uom:metre) as ?distance)
          
} order by ?distance
```
[see result](https://cim.ontotext.com/graphdb/sparql?name=Unnamed%203&query=PREFIX%20xsd%3A%20%3Chttp%3A%2F%2Fwww.w3.org%2F2001%2FXMLSchema%23%3E%0APREFIX%20cim%3A%20%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX%20geo%3A%20%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX%20geof%3A%20%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Ffunction%2Fgeosparql%2F%3E%0APREFIX%20uom%3A%20%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Fuom%2FOGC%2F1.0%2F%3E%0ASELECT%20*%20WHERE%20%7B%0A%20%20bind(%22POINT(10.221405029296875%2059.129453854784)%22%5E%5Egeo%3AwktLiteral%20as%20%3Fmy_pos)%20%23Sandefjord%0A%20%20%0A%20%20%3Fpsr%20a%20geo%3AFeature%20%3B%20%0A%20%20%09%09geo%3AhasGeometry%20%3Floc%20%3B%0A%20%20%20%20%20%20%20%20cim%3AIdentifiedObject.name%20%3FwktLabel%20.%0A%20%20%3Floc%20a%20geo%3AGeometry%3B%20geo%3AasWKT%20%3Fwkt%20.%0A%20%20%20%20%0A%20%20bind(geof%3Adistance(%3Fmy_pos%2C%20%3Fwkt%2C%20uom%3Ametre)%20as%20%3Fdistance)%0A%20%20%20%20%20%20%20%20%20%20%0A%7D%20order%20by%20%3Fdistance&infer=true&sameAs=true)

## Integrating third-party geospatial data

Another exciting feature of working with geospatial data in RDF 
is the possibility to integrate rich third-party resources and use them in conjunction with your private data. 
One such example is OpenStreetMap, which is readily [accessible as RDF](https://osm2rdf.cs.uni-freiburg.de/).

In the following example, we leverage the public OSM2RDF endpoint with SPARQL federation.
From it, we can fetch detailed geometries of any object in OpenStreetMap. 
Here, we retrieve the polygons corresponding to different administrative divisions of Norway, 
such as the polygion corresponding to the [county of Viken](https://www.openstreetmap.org/relation/10155539).
We can then directly the polygon query the features in CIM, selecting only those features which fall within a given polygon—that is, which are part of a certain administrative subdivision. 

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
PREFIX osmrel: <https://www.openstreetmap.org/relation/>
SELECT * WHERE {
  service <https://qlever.dev/api/osm-planet> {
    select ?wkt {
#      osmrel:1059668 geo:hasGeometry  ?geo .      #norway (country)
       osmrel:10155539 geo:hasGeometry  ?geo . #viken ADM1
#      osmrel:10143487 geo:hasGeometry  ?geo . #trondheim ADM3
      ?geo geo:asWKT ?wkt .
    }
  }
  ?psr2 geo:hasGeometry ?geo2 ;
        cim:IdentifiedObject.name ?name2 .
  ?geo2 geo:asWKT ?wkt2 .
  filter(geof:sfIntersects(?wkt,?wkt2))
}
```
[see result](https://api.triplydb.com/s/X2vctEQNo)

This query pattern can be extended to other sorts of features such as rivers and roads, and can be used not only for querying and displaying, but also to infer new information—such as systematically adding associations with the administrative territorial hierarchy for all geolocated objects. 

# Conclusion

Geospatial capabilities in CIM open up powerful possibilities for power system analysis. By leveraging the GeoSPARQL ontology, we can seamlessly integrate geospatial data with electrical infrastructure information, enabling everything from interactive visualization to complex spatial queries. The ability to combine private CIM data with public geospatial resources like OpenStreetMap further extends these capabilities, allowing for rich, context-aware analyses that bridge the gap between electrical engineering and geographic information.

