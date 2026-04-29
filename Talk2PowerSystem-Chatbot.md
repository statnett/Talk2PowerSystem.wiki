## General Overview

The Talk2PowerSystem chatbot is implemented using [the LangChain ReAct (Reasoning + Acting) agent framework](https://docs.langchain.com/oss/python/langchain/agents) in conjunction with the [ttyg-langgraph](https://github.com/Ontotext-AD/ttyg-langgraph) library. LangChain is a widely-adopted open-source [Python](https://www.python.org/) platform designed for the rapid development of Large Language Model (LLM) applications. A core advantage of this implementation is its LLM-agnostic design, which facilitates seamless transitions between diverse commercial services and local open-source models, as well as various execution APIs (e.g., [OpenAI Completions API](https://developers.openai.com/api/reference/resources/chat) vs. [OpenAI Responses API](https://developers.openai.com/api/reference/responses/overview)).

The agent system prompt defines its role and a reasoning flow including general guidance of the available tools usage. The simplified ontology schema, resulting from [the simplification procedure](https://github.com/statnett/Talk2PowerSystem/tree/main/data/subset-ontology), is read from a [Turtle-formatted](https://www.w3.org/TR/turtle/) file and injected into the agent’s system instructions. This ensures that the agent's generative process is grounded in the specific classes and properties present in the target knowledge graph.

The chatbot utilizes [the LangGraph Redis Checkpoint](https://github.com/redis-developer/langgraph-redis) to manage conversation-based [memory](#history-vs-memory), but it doesn't support [history](#history-vs-memory).

To navigate and resolve complex power system queries, the agent utilizes a specialized suite of tools:

* **SPARQL Query Tool**: Executes agent-generated SPARQL queries against the knowledge graph.
* **Autocomplete Search Tool**: Uses [the GraphDB Autocomplete index](https://graphdb.ontotext.com/documentation/11.3/autocomplete-index.html) to search by name and class for Internationalized Resource Identifiers (IRIs) of named entities mentioned in the users' questions.
* **N-shot Tool**: Implements a dynamic In-Context Learning (ICL) mechanism. Upon receiving a user question, the tool retrieves semantically similar questions, indexed in a vector store, and their corresponding SPARQL queries, and provides them as examples to the LLM agent.
* **Display Graphics Tool**: Generates dynamic links to pre-generated [PowSyBl](https://www.powsybl.org/) SVG diagrams or [GraphDB Visual Graphs](https://graphdb.ontotext.com/documentation/11.3/visualize-and-explore.html#explore-resources), enabling interactive visual feedback in the chatbot UI.
* **Cognite Query Tools**:
    * **Retrieve Time Series Tool**: Retrieves one or more time series from [Cognite](https://www.cognite.com/en) and facilitates the mapping of the Master Resource Identifiers (mRIDs) for the analog measurements (`cim:Analog`) from the knowledge graph to the `external_id`, which is required by Cognite in order to retrieve datapoints.
    * **Retrieve Datapoints Tool**: Retrieves datapoints from Cognite for one or more time series, supporting temporal filtering and statistical aggregation.
* **Now Tool**: Provides the agent with the current timestamp to anchor and resolve time-relative user queries.

### History vs memory

**History** keeps all messages between the user and AI intact. History is what the user sees in the UI. It represents what was actually said. 
**Memory** keeps some information, which is presented to the LLM to make it behave as if it "remembers" the conversation. Memory is quite different from history. Depending on the memory algorithm used, it can modify history in various ways: evict some messages, summarize multiple messages, summarize separate messages, remove unimportant details from messages, inject extra information (e.g., for RAG) or instructions (e.g., for structured outputs) into messages, and so on. Memory can also be shared between users.

## Tools

### SPARQL Query Tool

The SPARQL Query Tool orchestrates the execution of agent-generated queries against the knowledge graph.

To mitigate common LLM failures, such as namespace hallucination or syntax errors, the tool implements a multi-stage pre-execution validation and sanitization pipeline. Before transmitting a query to the GraphDB server, the following operations are performed:

- **Syntax and Operation Validation**: The query is parsed to verify compliance with SPARQL syntax and to enforce security constraints, restricting execution to read-only operations (`SELECT`, `ASK`, `CONSTRUCT`, or `DESCRIBE`).
- **Namespace Reconciliation**: The tool dynamically retrieves the authoritative namespaces for the repository via the GraphDB [`/repositories/{repositoryID}/namespaces`](https://rdf4j.org/documentation/reference/rest-api/#tag/Namespaces/paths/~1repositories~1%7BrepositoryID%7D~1namespaces/get) endpoint.
    - If the generated query contains prefix definitions that conflict with the repository's known namespaces, they are automatically reconciled to the correct IRI.
    - If the query utilizes prefixes that are not explicitly defined but exist in the repository's namespace registry, the tool automatically injects the requisite `PREFIX` headers.
- **IRI Existence Verification**: To ensure the query doesn't contain non-existing IRIs, the tool verifies that all included IRIs are present in the repository using the high-performance [`http://www.ontotext.com/owlim/entity#id`](https://graphdb.ontotext.com/documentation/11.3/query-behavior.html#how-to-access-internal-identifiers-for-entities) predicate. A whitelist of exceptions is maintained for standard system and plugin namespaces, including XML Schema (`http://www.w3.org/2001/XMLSchema#`), Graphwise plugins (`http://www.ontotext.com/owlim/RDFRank#`, `http://www.ontotext.com/plugins/autocomplete#`, `http://www.ontotext.com/connectors/`, `http://www.ontotext.com/fts`, `http://www.ontotext.com/describe/outgoing`), and standard RDF frameworks (`http://www.openrdf.org/schema/sesame#`, `http://spinrdf.org/spif#`). For IRIs starting with these namespaces, this verification is omitted.  

Source code: https://github.com/Ontotext-AD/ttyg-langgraph/blob/main/ttyg/tools/graphdb_tools/sparql_query_tool.py

### Autocomplete search tool

The Autocomplete Search Tool enables the agent to resolve mentions of named entities to their corresponding IRIs. This component facilitates entity linking by interfacing with the GraphDB Autocomplete index, allowing the agent to perform targeted searches based on entity labels and class types. 

The index is constructed using a specific subset of CIM properties that hold naming and identifier metadata:
- `cim:IdentifiedObject.name`
- `cim:IdentifiedObject.aliasName`
- `cim:CoordinateSystem.crsUrn`

Within the CIM ontology, approximately 61% of instances inherit from cim:Ident`ifiedObject`, making this index highly effective for primary entity discovery. However, certain resources lack explicit naming properties, including enumerations such as `cim:Currency` and "value objects" like `cim:DiagramObjectPoint`, `cim:SvStatus`, and `cim:SvPowerFlow`. To resolve enumerations, the agent relies on the ontology schema definition provided during initialization, which contains a complete export of enumeration values. For value objects, explicit reference in user queries is not anticipated, and they are typically accessed via their relationships to named entities.

Source code: https://github.com/Ontotext-AD/ttyg-langgraph/blob/main/ttyg/tools/graphdb_tools/autocomplete_search_tool.py

### Sample SPARQL queries (or N-Shot) tool

This tool is like a cheat sheet for the LLM agent and helps it to write SPARQL queries. In the future it can be extended to support other sample queries like ones to Cognite.

Instead of providing a limited number of sample SPARQL queries in the agent prompt, given a specific user question at run time, the agent is able to fetch similar questions and their corresponding SPARQL queries from the Q&A dataset.

##### Tool arguments and output

* Arguments
  * Query: A natural language question
  * Limit: limit the results, defaults to 5
  * Score: filter the results by similarity score, defaults to 0
* Tool output: Pairs of similar questions and their corresponding SPARQL queries from the Q&A dataset

###### Parametrization

* Question: “Which linear shunt compensators in HALDEN have a susceptance per section value of -0.0055238095?”
* Same question with different “parameters”: “Which linear shunt compensators in SYLLING have a susceptance per section value of -2.8345E-06?”
* Parametrized question: “Which linear shunt compensators in <<<0, cim:Substation\>>> have a susceptance per section value of <<<float\>>>?”

##### Tool arguments and output*

* Arguments
  * Query: A **parametrized** question
  * Limit: limit the results, defaults to 5
  * Score: filter the results by similarity score, defaults to 0
* Tool output: Pairs of similar **parametrized** questions and their corresponding SPARQL queries from the Q&A dataset

At runtime the agent is responsible for parameterizing the users’ questions. This is part of the prompt:
```
… 4. Retrieve sample SPARQL queries:
 Given a specific user question you must always use the `sample_sparql_queries` tool, which will return similar questions and their corresponding SPARQL queries, which you must use for guidance.
Retrieve at least 10 similar questions. You must replace in the given user question:
- the identified named entities form the previous step with their corresponding classes without the prefix.
  Since an entity can belong to multiple classes, you must replace it with all of its classes from the hierarchy without the prefixes, separated with | and wrapped in brackets <<<>>>.
  For example, `<<<Substation|EquipmentContainer|ConnectivityNodeContainer|PowerSystemResource|IdentifiedObject>>>`
- dates and numbers in the question must also be replaced with a placeholder, like <<<float>>>, <<<integer>>>, <<<date>>>, etc. …
```
We hint the agent to add the class hierarchy, because sample questions for class C are applicable for its sub-classes as well.

##### Implementation

The templates from the Q&A dataset are split into train, dev and test. 
The paraphrases of the templates from the train and dev splits are serialized as RDF using [this code]( https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/qa_dataset/qa_dataset2rdf.py). Sample RDF can be found [here](https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/evaluation_results/version_2/qa_dataset.ttl). The RDF is loaded into a dedicated GraphDB repository (qa_dataset). The ontology schema is [here](https://github.com/statnett/Talk2PowerSystem/blob/main/qa-dataset-ontology-schema/ontology.trig). We index the paraphrases into a vector store ([Weaviate](https://weaviate.io/)) using [GraphDB Retrieval Connector plugin](https://graphdb.ontotext.com/documentation/11.3/retrieval-graphdb-connector.html) with [this connector configuration](https://github.com/statnett/Talk2PowerSystem/blob/main/qa-dataset-ontology-schema/connector.rq). [ChatGPT Retrieval Plugin](https://github.com/openai/chatgpt-retrieval-plugin) is deprecated, but Graphwise has custom implementation supporting open-source LLMs for the embeddings.
The source code of the tool is [here](https://github.com/Ontotext-AD/ttyg-langgraph/blob/main/ttyg/tools/graphdb_tools/retrieval_query_tool.py), example configuration is given [here](https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/config/dev%2Bretrieval.yaml#L25).

##### Evaluation results and error analysis

One should refer to the [Evaluation Results Wiki Page](https://github.com/statnett/Talk2PowerSystem/wiki/Evaluation-Results). Detailed error analysis for the second iteration are in [this issue](https://github.com/statnett/Talk2PowerSystem_PM/issues/228).

### Display Graphics tool

The chatbot UI can display [the static pre-generated PowSyBl SVG electrical diagrams](https://github.com/statnett/Talk2PowerSystem/wiki/Electrical-Diagrams) and [embedded GraphDB Visual Graphs](https://github.com/statnett/Talk2PowerSystem/wiki/Visual-Graph).

The tool returns [content and artifact](https://reference.langchain.com/python/langchain/tools/#langchain.tools.BaseTool.response_format). The content describes the diagram using text, which includes the diagram name and optionally the description, the diagram kind and the node IRI (in case of saved GraphDB configurations). The artifact describes the diagram to be rendered including the link to it. If the diagram format is different from the known ones (`image/svg+xml` for PowSyBl and `text/html` for Visual Graph), the content is `Found a diagram with unknown format {format}. Can't render it!` and the artifact is None. In case the diagram doesn't exist, the content is `No diagram found` and the artifact is None.

The tool has the following arguments:
- `diagram_iri` - for PowSyBl SVG electrical diagrams or Saved GraphDB Visual Graphs
- `diagram_configuration_iri` and `node_iri` - for advanced GraphDB Visual Graph configurations

It uses the following SPARQL template for fetch the data from the knowledge graph:

```
PREFIX dct: <http://purl.org/dc/terms/>
PREFIX cimd: <https://cim.ucaiug.io/diagrams#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?link ?name ?format ?description ?kind {
    <{iri}> cimd:Diagram.link|cimd:DiagramConfiguration.link ?link;
        cim:IdentifiedObject.name ?name;
        dct:format ?format.
    OPTIONAL {
        <{iri}> cimd:Diagram.kind / rdfs:label ?kind
    }
    OPTIONAL {
        <{iri}> cim:IdentifiedObject.description ?description
    }
}
```

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/graphics_tool.py

### Cognite Query Tools

#### Retrieve Time Series Tool

The Retrieve Time Series Tool utilizes the Cognite Python SDK to bridge the gap between the knowledge graph and the telemetry platform. Its primary purpose is to facilitate the mapping, performed by the LLM agent, of the mRIDs associated with analog measurements (`cim:Analog`) to their corresponding Cognite `external_id`. This mapping is essential, as the `external_id` is the required identifier for fetching specific datapoints from the Cognite platform.

The tool retrieves time series having metadata "RNDP_mrid" field. It also accepts an `mrid` argument (a single identifier or a list of multiple mRIDs) to filter the time series based on the metadata "RNDP_mrid" field. Results can be managed via the `limit` parameter; this defaults to 25, while a value of -1 removes the limit.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/cognite/retrieve_time_series.py

#### Retrieve Datapoints Tool

The Retrieve Datapoints Tool interfaces with the Cognite Python SDK to extract datapoints from one or more time series based on their `external_id`. The tool supports granular data retrieval through several key arguments:
- `start` and `end`: Used to filter the datapoints based on specific timestamps.
- `aggregates` and `granularity`: Allow for the retrieval of statistical aggregation (e.g., average, sum, etc.).
- `limit`: Constrains the number of returned results, applicable only to non-aggregate queries.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/cognite/retrieve_data_points.py

### Now Tool

The Now Tool provides the agent with the current timestamp in [ISO 8601 format](https://en.wikipedia.org/w/index.php?title=ISO_8601&oldid=1349234218) to facilitate temporal grounding for user queries. This is essential for resolving questions that involve relative time references (e.g., "last hour" or "yesterday") based on the moment the query is submitted. Depending on the execution environment, the tool sources the timestamp either from the chatbot UI headers in REST REST:2026 mode or from the local server environment when operating in Jupyter mode.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/now_tool.py
