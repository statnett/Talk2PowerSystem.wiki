This page is a collection of particularly complex templates that represent interesting kinds of questions which are beyond the ability of the KGQA Dataset Generation method to create at this point. These will be organized by the kind of new functionality whenever possibly with the goal of eventually being incorporated in the automatic generation.

When complete, each question will need:
* At least five natural language paraphrases
* List of outputs, each given a unique name and identified by object type (e.g. "line": "cim:Line")
* List of parameters and filters. Each parameter and filter must be used at least once in finding an answer to the question.
* A template for a SPARQL where clause 
* An input for any other tool calls expected in the template (e.g. IRI discovery tool call, Cognite data retrieval call, etc.)

# 1. Multi-output questions

# 2. Time-series questions

### T2.1 Aggregated price over period for nc:BiddingZone

**Questions**: 
* Which is the EIC for Norwegian Elspot Area 4, and what is the average EUR price per month for the last 12 months

**Outputs**:
* 

**Parameters**:
* area - nc:BiddingZone

**Filters**:
* aggregation_type - one of min, max, average, mean?
* period - int in range [1,18]?

**IRI Discovery call**:
???

**SPARQL query**:
n/a

**Cognite query**:
???

# 3. GeoSPARQL questions

