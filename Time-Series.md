# Time-series handling

## Time-series in Cognite

There are three types of time series in Cognite 
for a total of 39 records 

* Price-Actual, 28 time-series of actual prices in EUR and NOK
* ThreePhaseActivePower-Flow-Estimated. 8 time-series of power flow 
* CurrencyExchange-Actual: 3 time-series with exchange rates

The records in Cognite are described with json metadata.

```json
    {
        "external_id": "Kraftpriser_NO3_NOK_13",
        "name": "Kraftpriser_NO3_NOK",
        "is_string": false,
        "metadata": {
            "PRIS_TYPE": "PRI7004",
            "measurementType": "Price",
            "PRIS_OMRAADE_TYPE": "1.0",
            "PRIS_OMRAADE": "NO3",
            "timeseriesType": "value",
            "table": "MMS.RAPPORT_KRAFTPRIS_ELSPOT_NO",
            "PRIS_VALUTA": "NOK"
        },
        "unit": "NOK per MWh",
        "asset_id": 2149735182077095,
        "is_step": false,
        "description": "Kraftpriser for prisomrade NO3 (NOK)",
        "security_categories": [],
        "data_set_id": 7519740957219860,
        "id": 2896958021852,
        "created_time": "2020-05-05 20:11:02.889+00:00",
        "last_updated_time": "2024-12-02 15:41:40.072+00:00"
    }
```
We use this metadata to create the RDF objects. 

## Time-series in RDF 

* In the RDF the time-series are nodes of type `cim:Analog` . 
* They are connected to the rest of the graph via the `cim:Measurement.PowerSystemResource`
and `cim:PowerSystemResource.Measurements` predicates.
* the `cimr:Measurement.isInCognite` boolean flag indicates if the record is in Cognite. 
* The mapping to the cognite record is done via the shared `mRIDs` (`cim:IdentifiedObject.mRID` in GrapDB and `mRID` in Cognite)

```ttl
<urn:uuid:3d972481-ddff-4e7a-bec7-d581a6e4b36a> a cim:IdentifiedObject, cim:Measurement,
    cim:Analog;
  cim:IdentifiedObject.description "Kraftpriser for prisområde NO3 (NOK)";
  cim:IdentifiedObject.mRID "3d972481-ddff-4e7a-bec7-d581a6e4b36a";
  cim:IdentifiedObject.name "Kraftpriser_NO3_NOK";
  <http://qudt.org/schema/qudt/hasUnit> <http://qudt.org/vocab/unit/CCY_NOK-PER-MegaW-HR>;
  cim:Measurement.PowerSystemResource <urn:uuid:0f094148-164b-427a-a8e8-0c5f334688ae>;
  cim:Measurement.unitSymbol cim:UnitSymbol.NOKperMWh;
  cim:Measurement.measurementType "Price-Actual";
  cimr:mridSignificantPart "3d972481";
  cimr:Measurement.isInCognite true .

<urn:uuid:0f094148-164b-427a-a8e8-0c5f334688ae> a cim:IdentifiedObject, cim:PowerSystemResource, nc:BiddingZone;
    cim:IdentifiedObject.description "Norwegian Area Elspot Area 3";
    cim:IdentifiedObject.name "NO3";
    cim:PowerSystemResource.Measurements <urn:uuid:3d972481-ddff-4e7a-bec7-d581a6e4b36a> .
```

Query to retrieve the list of all time-series referenced in the KG 

```sparql
PREFIX cimr: <https://cim.ucaiug.io/rules#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
select * where {
    ?x a cim:Analog ; 
    cimr:Measurement.isInCognite true ;
    cim:Measurement.measurementType ?measurementType ;
    cim:IdentifiedObject.name ?name ;
    cim:IdentifiedObject.description ?desc ;
    .
}
```
[QUERY](https://cim.ontotext.com/graphdb/sparql?name=Unnamed%206&query=PREFIX%20cimr%3A%20%3Chttps%3A%2F%2Fcim.ucaiug.io%2Frules%23%3E%0APREFIX%20cim%3A%20%3Chttps%3A%2F%2Fcim.ucaiug.io%2Fns%23%3E%0Aselect%20*%20where%20%7B%0A%20%20%20%20%3Fx%20a%20cim%3AAnalog%20%3B%20%0A%20%20%20%20cimr%3AMeasurement.isInCognite%20true%20%3B%0A%20%20%20%20cim%3AMeasurement.measurementType%20%3FmeasurementType%20%3B%0A%20%20%20%20cim%3AIdentifiedObject.name%20%3Fname%20%3B%0A%20%20%20%20cim%3AIdentifiedObject.description%20%3Fdesc%20%3B%0A%20%20%20%20.%0A%7D&infer=true&sameAs=true)

## Cognite query tools

The chatbot can use the folowing tow tools to query coginte data.
* [retrieve-time-series-tool](https://github.com/statnett/Talk2PowerSystem/wiki/Talk2PowerSystem-Chat#retrieve-time-series-tool) to acces the Cognite id of a particular record based on a mRID 
and the 
* [retrieve-datapoints-tool](https://github.com/statnett/Talk2PowerSystem/wiki/Talk2PowerSystem-Chat#retrieve-datapoints-tool) to do operations on the data in a given Cognite recod≥

## Competency questions for time-series data

These are example quesitons that can be handled by the chatbot, using the query tool 

* "Power flow from NO1 to NO3; for 2025, weekly average, min, max"
* "Power flow from NO3 to NO1; for 2025, weekly average, min, max."
* "Energy prices in EUR for NO1; for the second half of 2024, monthly average and standard deviation"
* "Energy prices in NOK for NO1; for the second half of 2024, monthly average and standard deviation"
* "Energy prices for NO1; for the second half of 2024, monthly average and standard deviation" - according to Olav data-streams for prices in NOK are obsolete, hence the implied currency here is EUR
* "What is the EIC code of zone NO1; and its energy price for last year (monthly average)"
* "Give me the percentage of time for the past month, where the Voltage readings on the line ARENDAL-KRISTIANSAND are above its operational limit"

see also issue [#117](https://github.com/statnett/Talk2PowerSystem_PM/issues/117)

## Issues
* issues in Talk2PowerSystem accessible with label [timeseries](https://github.com/statnett/Talk2PowerSystem_PM/issues?q=label%3A%22timeseries%22)
* issues in Inst4CIM-KG
    * [how to represent fractional units (Price and CurrencyExchange) #168](https://github.com/Sveino/Inst4CIM-KG/issues/168)
    * [How to represent direction of flow between two zones #169](https://github.com/Sveino/Inst4CIM-KG/issues/169)
    * [measurementType, MeasurementValueSource structure (feature of interest, qualifier) #170](https://github.com/Sveino/Inst4CIM-KG/issues/170)

