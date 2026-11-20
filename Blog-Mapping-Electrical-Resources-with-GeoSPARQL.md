Date: 2025-11-10.
Author: Nikola Tulechki

<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [Intro](#intro)
    - [Representing Geometries in RDF with GeoSPARQL](#representing-geometries-in-rdf-with-geosparql)
    - [Converting CIM PositionPoints to GeoSPARQL](#converting-cim-positionpoints-to-geosparql)
- [Visualizing Geospatial Information ](#visualizing-geospatial-information)
    - [Showing More Information](#showing-more-information)
- [Geospatial Queries and Functions](#geospatial-queries-and-functions)
- [Integrating Third-Party Geospatial Data](#integrating-third-party-geospatial-data)
- [Conclusion](#conclusion)

<!-- markdown-toc end -->

# Intro

Objects in CIM often have a geospatial component. 
Power stations have specific locations,
power lines follow defined routes across the landscape.
Being able to visualize these on a map
or query them based on their geometries (such as finding all objects within a bounding box) 
can provide valuable insights into the power system infrastructure.

## Representing Geometries in RDF with GeoSPARQL

To manipulate geospatial objects in GraphDB, we must use the "GeoSPARQL Ontology" to represent them
(see the GraphDB [documentation](https://graphdb.ontotext.com/documentation/11.0/geosparql-support.html) on GeoSPARQL support).
In working with CIM data, we strive to reuse existing RDF resources as much as possible, 
and they map nicely to the GeoSPARQL Ontology:
*  `cim:PowerSystemResource` nodes with geospatial information receive the type `geo:Feature`.
*  `cim:Location` objects receive the type `geo:Geometry` and hold the geospatial information in the form of a WKT (or [Well Known Text](https://en.wikipedia.org/wiki/Well-known_text_representation_of_geometry)) literal. 
*  The `geo:hasGeometry` relation connects Features and Geometries, parallel to the `cim:PowerSystemResource.Location` relation from CIM.

Below is an example of the geometry of the `300OSLO-ASKER` AC line segment [urn:uuid:f1769c68-9aeb-11e5-91da-b8763fd99c5f](https://cim.ontotext.com/graphdb/resource?uri=urn:uuid:f1769c68-9aeb-11e5-91da-b8763fd99c5f&role=subject):

```turtle
<urn:uuid:f1769c68-9aeb-11e5-91da-b8763fd99c5f> a cim:ACLineSegment, geo:Feature ;
      cim:IdentifiedObject.name        "300OSLO-ASKER" ;
      geo:hasGeometry                  urn:uuid:0ecda9c5-8ead-4a46-9c85-0ee083cff821 ;
      cim:PowerSystemResource.Location urn:uuid:0ecda9c5-8ead-4a46-9c85-0ee083cff821 .
<urn:uuid:0ecda9c5-8ead-4a46-9c85-0ee083cff821> a cim:Location, geo:Geometry ;
      geo:asWKT "LINESTRING(10.5884369676798 59.9186412503614, 10.7850931467799 59.9405454311513)"^^geo:wktLiteral
```

Note the WKT string defining the geospatial information. 
In this case, it's a simple line defined by two pairs of coordinates. 
Such geometries can become quite complex, and tools like the [WKT Playground](https://clydedacruz.github.io/openstreetmap-wkt-playground/) are useful for decoding and constructing them.

The following [query](https://cim.ontotext.com/graphdb/sparql?query=PREFIX%20sesame%3A%20%3Chttp%3A%2F%2Fwww.openrdf.org%2Fschema%2Fsesame%23%3E%0APREFIX%20geo%3A%20%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX%20cim%3A%20%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0ASELECT%20%3Ftype%20(COUNT(*)%20AS%20%3Fn)%20%7B%0A%20%20%20%20%3Fx%20sesame%3AdirectType%20%3Ftype%20%3B%20%0A%20%20%20%20cim%3AIdentifiedObject.name%20%3Fname%20%3B%20%0A%20%20%20%20geo%3AhasGeometry%20%5B%5D%20.%0A%20%20%20%20FILTER(%3Ftype!%3Dgeo%3AFeature)%0A%7D%20GROUP%20BY%20%3Ftype%20ORDER%20BY%20DESC(%3Fn)&infer=true&sameAs=true) counts all objects that currently have geometries on the public CIM endpoint.  

```sparql
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?type (COUNT(*) AS ?n) {
    ?x sesame:directType ?type ; 
    cim:IdentifiedObject.name ?name ; 
    geo:hasGeometry [] .
    FILTER(?type!=geo:Feature)
} GROUP BY ?type ORDER BY DESC(?n)
```

## Converting CIM PositionPoints to GeoSPARQL

Besides WKT, geospatial data can be represented  in CIM as `cim:PositionPoint` nodes, containing each a pair of coordinates, recorded with the `cim:PositionPoint.xPosition` and `cim:PositionPoint.yPosition` property.  
When part of a line, these nodes are sequenced using the `cim:PositionPoint.sequenceNumber` property. We convert it to WKT, as part of the loading procedure with the [this](https://github.com/statnett/Talk2PowerSystem/blob/main/data/queries/04-add-WKT.ru) SPARQL query.

```sparql
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
insert {
    graph ?g {
        ?psr a geo:Feature;
        geo:hasGeometry ?loc  .
        ?loc a geo:Geometry;
        geo:asWKT ?wkt .
    }
} where {
    select ?psr ?loc ?g (strdt(concat(?type,"(",group_concat(concat(str(?x)," ",str(?y)); separator=", "),")"),geo:wktLiteral) as ?wkt)
    where {
        graph ?g {
            ?loc cim:Location.PowerSystemResources ?psr .
            ?point cim:PositionPoint.Location ?loc ;
            cim:PositionPoint.sequenceNumber ?seq;
            cim:PositionPoint.xPosition ?x;
            cim:PositionPoint.yPosition ?y;
            .
        }
        bind(if(exists{
                    ?loc ^cim:PositionPoint.Location/cim:PositionPoint.sequenceNumber 2
                },
                "LINESTRING","POINT") as ?type)
    } group by ?g ?psr ?loc ?type order by ?seq
}
```

Note the logic choosing whether to emit a `LINESTRING` or `POINT` WKT literal, based on the existence of a second (hence line-forming)`cim:PositionPoint`.

# Visualizing Geospatial Information 

One of the most useful features of geospatial information is the ability to visualize it on a map. 11.4, GraphDB introduced mapping in [version 11.4](https://graphdb.ontotext.com/documentation/11.4/release-notes.html) and the examples here are visible in the "Geo" tab of the SPARQL results viewer. 

This [query](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+2&query=PREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0ASELECT+*+WHERE+%7B%0A++%3Fpsr+a+geo%3AFeature+%3B+%0A++%09%09+geo%3AhasGeometry+%3Floc+%3B%0A+++++++++cim%3AIdentifiedObject.name+%3Fgeo_tooltip+.%0A++%3Floc+a+geo%3AGeometry+%3B+geo%3AasWKT+%3Fgeo+.%0A%7D&infer=true&sameAs=true), for example, shows all the geometries present in the data on a map. 

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
SELECT * WHERE {
  ?psr a geo:Feature ; 
  		 geo:hasGeometry ?loc ;
         cim:IdentifiedObject.name ?geo_tooltip .
  ?loc a geo:Geometry ; geo:asWKT ?geo .
}
```

The geometries used for plotting are contained in the `?geo` variable and the label in the associated `?geo_tooltip`. 


![](img/geosparql-ac-lines-simple.png)

## Showing More Information

We can combine data from the graph and query-time SPARQL functions to construct more informational visualizations. 
This [query](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+2&query=PREFIX+afn%3A+%3Chttp%3A%2F%2Fjena.apache.org%2FARQ%2Ffunction%23%3E%0APREFIX+sesame%3A+%3Chttp%3A%2F%2Fwww.openrdf.org%2Fschema%2Fsesame%23%3E%0APREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0ASELECT+*+WHERE+%7B%0A++%3Fpsr+geo%3AhasGeometry%2Fgeo%3AasWKT+%3Fgeo%3B++++%0A++++sesame%3AdirectType+%3Ftype%3B%0A++++cim%3AIdentifiedObject.name+%3Fname+.%0A++filter%28%3Ftype%21%3Dgeo%3AFeature%29%0A++bind%28afn%3Alocalname%28%3Ftype%29+as+%3FtypeName%29%0A++bind%28concat%28%3FtypeName%2C%22%3A+%22%2C%3Fname%29+as+%3Fgeo_tooltip%29%0A++optional+%7B%0A++++%3Fpsr+cim%3AConductingEquipment.BaseVoltage%2Fcim%3ABaseVoltage.nominalVoltage+%3Fvoltage%0A++++bind%28if%28%3Fvoltage%3C%3D300%2C%22green%22%2C%22red%22%29+as+%3Fgeo_color%29%0A++%7D%0A%7D&infer=true&sameAs=true) displays the geometries in the graph while additionally:
* Adding a color to the AC Lines, based on their nominal voltage (variable `geo_color`). 
* Constructing richer tooltips by concatenating multiple strings into each tooltip (variables `geo_tooltip`) 

Note that any selected variable that contains data typed as `geo:wktLiteral` will be plotted on the map, regardless of how it is named, but will be styled according to the parameters contained in the `geo_` special variables returned on the same line of the result set. See the GraphDB [documentation](https://graphdb.ontotext.com/documentation/11.4/geo-plugin.html#styling-and-interaction-properties) for a ful list of styling possibilities.

```sparql
PREFIX afn: <http://jena.apache.org/ARQ/function#>
PREFIX sesame: <http://www.openrdf.org/schema/sesame#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
SELECT * WHERE {
  ?psr geo:hasGeometry/geo:asWKT ?geo;    
    sesame:directType ?type;
    cim:IdentifiedObject.name ?name .
  filter(?type!=geo:Feature)
  bind(afn:localname(?type) as ?typeName)
  bind(concat(?typeName,": ",?name) as ?geo_tooltip)
  optional {
    ?psr cim:ConductingEquipment.BaseVoltage/cim:BaseVoltage.nominalVoltage ?voltage
    bind(if(?voltage<=300,"green","red") as ?geo_color)
  }
}
```

![](img/geosparql-ac-lines-more-info.png)

# Geospatial Queries and Functions

Besides visualization, geospatial data can also be queried and reasoned upon directly in GraphDB.
The relationships between geospatial objects—such as intersection and overlap—and the distance between them,
as well as their geospatial characteristics (such as the area of a polygon), are accessible via a series of [SPARQL functions](https://graphdb.ontotext.com/documentation/11.1/geosparql-support.html).

Here are some example queries that fetch all geometries which intersect the Sandefjord business and industry area:

In this first example, we use the function `geof:sfIntersects` and fetch both geometries from the data:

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
[See result](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+1&query=PREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX+geof%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Ffunction%2Fgeosparql%2F%3E%0ASELECT+*+WHERE+%7B%0A++++bind%28%3Curn%3Auuid%3A4e51e598-8948-4c85-b151-f44ffddc5545%3E+as+%3Fpsr1%29+%23Sandefjord_business_and_industry_area%0A++++%3Fpsr1+a+geo%3AFeature+%3B%0A++++++++++geo%3AhasGeometry+%3Floc1+.%0A++++%3Floc1+a+geo%3AGeometry%3B%0A++++geo%3AasWKT+%3Fwkt1+.%0A++++%0A++++%3Fpsr2+a+geo%3AFeature+%3B+%0A++++++++++geo%3AhasGeometry+%3Floc2+%3B%0A++++%09++cim%3AIdentifiedObject.name+%3Fname2+.%0A++++%3Floc2+a+geo%3AGeometry%3B%0A++++%09++geo%3AasWKT+%3Fwkt2+%3B%0A++++%0A++++filter%28geof%3AsfIntersects%28%3Fwkt1%2C%3Fwkt2%29%29%0A%7D&infer=true&sameAs=true)

In the second example, we use the magic predicate `geo:sfIntersects`,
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
[see result](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+2&query=PREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX+geof%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Ffunction%2Fgeosparql%2F%3E%0ASELECT+*+WHERE+%7B%0A++++bind%28%3Curn%3Auuid%3A4e51e598-8948-4c85-b151-f44ffddc5545%3E+as+%3Fpsr1%29+%23Sandefjord_business_and_industry_area%0A++++%3Fpsr1+a+geo%3AFeature+%3B%0A++++++++++geo%3AhasGeometry+%3Floc1+.%0A++++%3Floc1+a+geo%3AGeometry%3B%0A++++geo%3AasWKT+%3Fwkt1+.%0A++++%0A++++%3Fpsr2+a+geo%3AFeature+%3B+%0A++++++++++geo%3AhasGeometry+%3Floc2+%3B%0A++++%09++cim%3AIdentifiedObject.name+%3Fname2+.%0A++++%3Floc2+a+geo%3AGeometry%3B%0A++++%09++geo%3AasWKT+%3Fwkt2+.%0A++++%0A++++%3Floc1+geo%3AsfIntersects+%3Floc2+.%0A%7D&infer=true&sameAs=true)

In this third example, instead of fetching the geometry from the data, we construct a rectangle directly in the query. 
This query construction pattern is useful for workflows where the user draws a bounding box, and the system should display all features within.

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
SELECT * WHERE {
  bind("POLYGON((9.781351089477539 60.718296868537124,9.816219806671143 59.94741379052206,12.15358257293701 59.92807630232278,12.245099544525145 60.7278039605813,9.781351089477539 60.718296868537124))"^^geo:wktLiteral as ?bbox) .
   ?psr geo:hasGeometry ?geo ; 
    cim:IdentifiedObject.name ?name . 
    ?geo geo:asWKT ?wkt .
    ?geo geo:sfIntersects ?bbox
}
```
[see result](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+2&query=PREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX+geof%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Ffunction%2Fgeosparql%2F%3E%0ASELECT+*+WHERE+%7B%0A++bind%28%22POLYGON%28%289.781351089477539+60.718296868537124%2C9.816219806671143+59.94741379052206%2C12.15358257293701+59.92807630232278%2C12.245099544525145+60.7278039605813%2C9.781351089477539+60.718296868537124%29%29%22%5E%5Egeo%3AwktLiteral+as+%3Fbbox%29+.%0A+++%3Fpsr+geo%3AhasGeometry+%3Fgeo+%3B+%0A++++cim%3AIdentifiedObject.name+%3Fname+.+%0A++++%3Fgeo+geo%3AasWKT+%3Fwkt+.%0A++++%3Fgeo+geo%3AsfIntersects+%3Fbbox%0A%7D&infer=true&sameAs=true)

And here is a query ordering all geometries according to their distance from an arbitrary point:

```sparql
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
PREFIX uom: <http://www.opengis.net/def/uom/OGC/1.0/>
SELECT * WHERE {
  BIND("POINT(10.221405029296875 59.129453854784)"^^geo:wktLiteral as ?my_pos) #Sandefjord
  
  ?psr a geo:Feature ; 
  		geo:hasGeometry ?loc ;
        cim:IdentifiedObject.name ?wktLabel .
  ?loc a geo:Geometry; geo:asWKT ?wkt .
    
  BIND(geof:distance(?my_pos, ?wkt, uom:metre) as ?distance)
  FILTER(LANG(?wktLabel) != "no")    
} ORDER BY ?distance
```
[see result](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+1&query=PREFIX+xsd%3A+%3Chttp%3A%2F%2Fwww.w3.org%2F2001%2FXMLSchema%23%3E%0APREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX+geof%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Ffunction%2Fgeosparql%2F%3E%0APREFIX+uom%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Fuom%2FOGC%2F1.0%2F%3E%0ASELECT+*+WHERE+%7B%0A++BIND%28%22POINT%2810.221405029296875+59.129453854784%29%22%5E%5Egeo%3AwktLiteral+as+%3Fmy_pos%29+%23Sandefjord%0A++%0A++%3Fpsr+a+geo%3AFeature+%3B+%0A++%09%09geo%3AhasGeometry+%3Floc+%3B%0A++++++++cim%3AIdentifiedObject.name+%3FwktLabel+.%0A++%3Floc+a+geo%3AGeometry%3B+geo%3AasWKT+%3Fwkt+.%0A++++%0A++BIND%28geof%3Adistance%28%3Fmy_pos%2C+%3Fwkt%2C+uom%3Ametre%29+as+%3Fdistance%29%0A++FILTER%28LANG%28%3FwktLabel%29+%21%3D+%22no%22%29++++%0A%7D+ORDER+BY+%3Fdistance&infer=true&sameAs=true)

# Integrating Third-Party Geospatial Data

Another exciting feature of working with geospatial data in RDF 
is the possibility to integrate rich third-party resources 
and use them in conjunction with your private data. 
One such example is [OpenStreetMap](openstreetmap.org), which is readily [accessible as RDF](https://osm2rdf.cs.uni-freiburg.de/).

In the following example, we leverage the public OSM2RDF endpoint with SPARQL federation.
From it, we can fetch detailed geometries of any object in OpenStreetMap 
In our case these are polygons corresponding to different administrative divisions of Norway (e.g the [county of Viken](https://www.openstreetmap.org/relation/10155539)).

We can then directly use the polygon to query the features in CIM 
and select only those, which fall within a given polygon—that is, 
which are part of a certain administrative subdivision. 

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX geo: <http://www.opengis.net/ont/geosparql#>
PREFIX geof: <http://www.opengis.net/def/function/geosparql/>
PREFIX osmrel: <https://www.openstreetmap.org/relation/>
PREFIX osmkey: <https://www.openstreetmap.org/wiki/Key:>
SELECT ?psr2 ?geo2 ?name2 ?wkt2 WHERE {
  service <https://qlever.dev/api/osm-planet> {
    select ?wkt {
        ?osm osmkey:name "Viken" ;
             osmkey:was:boundary "administrative" ;
             osmkey:was:admin_level "4" ;
             geo:hasGeometry  ?geo .
        ?geo geo:asWKT ?wkt .
     }
  }
  ?psr2 geo:hasGeometry ?geo2 ;
        cim:IdentifiedObject.name ?name2 .
  ?geo2 geo:asWKT ?wkt2 .
  filter(geof:sfIntersects(?wkt,?wkt2))
}
```
[see result](https://cim.ontotext.com/graphdb/sparql?repositoryId=cim&name=Unnamed+1&query=PREFIX+cim%3A+%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0APREFIX+geo%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Font%2Fgeosparql%23%3E%0APREFIX+geof%3A+%3Chttp%3A%2F%2Fwww.opengis.net%2Fdef%2Ffunction%2Fgeosparql%2F%3E%0APREFIX+osmrel%3A+%3Chttps%3A%2F%2Fwww.openstreetmap.org%2Frelation%2F%3E%0APREFIX+osmkey%3A+%3Chttps%3A%2F%2Fwww.openstreetmap.org%2Fwiki%2FKey%3A%3E%0ASELECT+%3Fpsr2+%3Fgeo2+%3Fname2+%3Fwkt2+WHERE+%7B%0A++service+%3Chttps%3A%2F%2Fqlever.dev%2Fapi%2Fosm-planet%3E+%7B%0A++++select+%3Fwkt+%7B%0A++++++++%3Fosm+osmkey%3Aname+%22Viken%22+%3B%0A+++++++++++++osmkey%3Awas%3Aboundary+%22administrative%22+%3B%0A+++++++++++++osmkey%3Awas%3Aadmin_level+%224%22+%3B%0A+++++++++++++geo%3AhasGeometry++%3Fgeo+.%0A++++++++%3Fgeo+geo%3AasWKT+%3Fwkt+.%0A+++++%7D%0A++%7D%0A++%3Fpsr2+geo%3AhasGeometry+%3Fgeo2+%3B%0A++++++++cim%3AIdentifiedObject.name+%3Fname2+.%0A++%3Fgeo2+geo%3AasWKT+%3Fwkt2+.%0A++filter%28geof%3AsfIntersects%28%3Fwkt%2C%3Fwkt2%29%29%0A%7D&infer=true&sameAs=true)

This query pattern can be extended to other sorts of features such as rivers and roads, and can be used not only for querying and displaying, but also to infer new information, such as:
* Systematically adding associations with the administrative territorial hierarchy for all geolocated objects.
* Finding power lines that pass in proximity to rivers or lakes
* Etc

# Conclusion

Integrating GeoSPARQL in CIM opens up new exciting possibilities for integrating power system analytics with geospatial analysis and visualizations. By leveraging the GeoSPARQL ontology, we can seamlessly integrate geospatial data with electrical infrastructure information, enabling everything from interactive visualization to complex spatial queries. The ability to combine private CIM data with public geospatial resources like OpenStreetMap further extends these capabilities, allowing for rich, context-aware analyses that bridge the gap between electrical engineering and geographic information.

