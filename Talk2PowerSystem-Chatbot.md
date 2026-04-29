## Implementation

### General Overview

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

### Tools

#### SPARQL Query Tool

The SPARQL Query Tool orchestrates the execution of agent-generated queries against the knowledge graph.

To mitigate common LLM failures, such as namespace hallucination or syntax errors, the tool implements a multi-stage pre-execution validation and sanitization pipeline. Before transmitting a query to the GraphDB server, the following operations are performed:

- **Syntax and Operation Validation**: The query is parsed to verify compliance with SPARQL syntax and to enforce security constraints, restricting execution to read-only operations (`SELECT`, `ASK`, `CONSTRUCT`, or `DESCRIBE`).
- **Namespace Reconciliation**: The tool dynamically retrieves the authoritative namespaces for the repository via the GraphDB [`/repositories/\{repositoryID\}/namespaces`](https://rdf4j.org/documentation/reference/rest-api/#tag/Namespaces/paths/~1repositories~1%7BrepositoryID%7D~1namespaces/get) endpoint.
    - If the generated query contains prefix definitions that conflict with the repository's known namespaces, they are automatically reconciled to the correct IRI.
    - If the query utilizes prefixes that are not explicitly defined but exist in the repository's namespace registry, the tool automatically injects the requisite `PREFIX` headers.
- **IRI Existence Verification**: To ensure the query doesn't contain non-existing IRIs, the tool verifies that all included IRIs are present in the repository using the high-performance [`http://www.ontotext.com/owlim/entity\#id`](https://graphdb.ontotext.com/documentation/11.3/query-behavior.html#how-to-access-internal-identifiers-for-entities) predicate. A whitelist of exceptions is maintained for standard system and plugin namespaces, including XML Schema (`http://www.w3.org/2001/XMLSchema#`), Graphwise plugins (`http://www.ontotext.com/owlim/RDFRank#`, `http://www.ontotext.com/plugins/autocomplete#`, `http://www.ontotext.com/connectors/`, `http://www.ontotext.com/fts`, `http://www.ontotext.com/describe/outgoing`), and standard RDF frameworks (`http://www.openrdf.org/schema/sesame#`, `http://spinrdf.org/spif#`). For IRIs starting with these namespaces, this verification is omitted.  

The ontology schema definition is added to the agent instructions upon creation of the agent. 
If the ontology schema changes, the agent must be re-created / re-initialized. 
The schema is configured using a turtle file, which is the output of the procedure described [here](https://github.com/statnett/Talk2PowerSystem/blob/main/data/subset-ontology/README.md).

Source code: https://github.com/Ontotext-AD/ttyg-langgraph/blob/main/ttyg/tools/graphdb_tools/sparql_query_tool.py

#### Autocomplete search tool

The tool provides means to the LLM agent to identify named entities mentioned in the users' question. 
The implementation uses the GraphDB Autocomplete index whereas the LLM can search by name and class.
To identify which properties to include in the autocomplete index, we use the following query
```sparql
SELECT DISTINCT ?predicate (COUNT (DISTINCT ?object) AS ?uniq) {
    ?subject a cim:IdentifiedObject;
    ?predicate ?object .
    FILTER (DATATYPE(?object) = xsd:string)
}
GROUP BY ?predicate
ORDER BY DESC(?uniq)
```
and manually select the relevant ones based on the count and the use cases.
 
Currently in the autocomplete index we add the following properties\[[4]\]:
- `cim:IdentifiedObject.name`
- `cim:IdentifiedObject.aliasName`
- `cim:CoordinateSystem.crsUrn`

Note: Talk2PowerSystem uses the CIM ontology, in which about 90% of instances inherit from `cim:IdentifiedObject`.
You can see this in GraphDB> Explore> Class Hierarchy, e.g. here's the one for [Nordic44](Datasets#nordic44):
![image](https://github.com/user-attachments/assets/c371b7f2-215f-495d-a7b9-ed32aa378c49)

Resources without `name` and `mRID` include enumerations and simpler "value objects" like `PositionPoint`, `DiagramPositionPoint`, `SvVoltage`, etc

Source code: https://github.com/Ontotext-AD/ttyg-langgraph/blob/main/ttyg/tools/graphdb_tools/autocomplete_search_tool.py

#### Display Graphics tool

Currently, the chatbot can display [the static pre-generated PowSyBl electrical diagrams](https://github.com/statnett/Talk2PowerSystem/wiki/Electrical-Diagrams) and [embedded GraphDB Visual Graph diagrams](https://github.com/statnett/Talk2PowerSystem/wiki/Visual-Graph).

The tool returns [content and artifact](https://reference.langchain.com/python/langchain/tools/#langchain.tools.BaseTool.response_format). The content describes the diagram using text, which includes the diagram name and optionally the description, the diagram kind and the node IRI (in case of saved GraphDB configurations). The artifact describes the diagram to be rendered including the link to it. If the diagram format is different from the known ones ("image/svg+xml" for PowSyBl and "text/html" for Visual Graph), the content is "Found a diagram with unknown format {format}. Can't render it!" and the artifact is None. In case the diagram doesn't exist, the content is "No diagram found" and the artifact is None.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/graphics_tool.py

#### Sample SPARQL queries (or N-Shot) tool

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

#### Retrieve time series tool

The time series can be filtered using the `mrid` argument. The value can be a single mrid or a list of multiple mrids. The time series can also be limited using the `limit` parameter with default value of `25`. Limit of `-1` means to return all time series.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/cognite/retrieve_time_series.py

#### Retrieve datapoints tool

The `external_id` is a mandatory argument, and it value must be a single external ID or a list of multiple IDs. `start` and `end` arguments are used to filter datapoints based on the timestamp. `aggregates` and `granularity` allow for retrieving of aggregation statistics over the datapoints. `limit` can be used to limit the results, if the query is not an aggregate query.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/cognite/retrieve_data_points.py

#### Now tool

The tool returns the user's current date time in `yyyy-mm-ddTHH:MM:SS±hhmm` format (ISO 8601).
This is useful for users' questions involving some sort of temporality relative to the time the question is posed.
When the chat bot is running as a REST API, this information is provided by a header from the UI component. When the chat bot is running in a Jupyter notebook, the date time and zone from the Jupyter server are used.

Source code: https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/src/talk2powersystemllm/tools/now_tool.py

## Relevant issues

[1]: https://github.com/statnett/Talk2PowerSystem_PM/issues/71

\[1\][https://github.com/statnett/Talk2PowerSystem_PM/issues/71](https://github.com/statnett/Talk2PowerSystem_PM/issues/71)

[2]: https://github.com/statnett/Talk2PowerSystem_PM/issues/70

\[2\][https://github.com/statnett/Talk2PowerSystem_PM/issues/70](https://github.com/statnett/Talk2PowerSystem_PM/issues/70)

[3]: https://github.com/statnett/Talk2PowerSystem_PM/issues/69

\[3\][https://github.com/statnett/Talk2PowerSystem_PM/issues/69](https://github.com/statnett/Talk2PowerSystem_PM/issues/69)

[4]: https://github.com/statnett/Talk2PowerSystem_PM/issues/68

\[4\][https://github.com/statnett/Talk2PowerSystem_PM/issues/68](https://github.com/statnett/Talk2PowerSystem_PM/issues/68)