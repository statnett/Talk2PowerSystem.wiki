# Talk2PowerSystem: Democratizing Access to Power System Data

## Context and Motivation

Power system data is increasingly complex, modeled using the Common Information Model (CIM) and CGMES profiles—comprehensive standards that represent the complete electrical enterprise including generation, transmission, distribution, and market operations. Meanwhile, the average experience of power engineers is decreasing due to retirements, and electrical data must be used not only by domain experts with deep CIM knowledge, but also by other stakeholders and decision-makers.

The **Talk2PowerSystem** project (Q1/2025 - Q2/2026), a collaboration between Statnett and Graphwise, addresses this by leveraging semantic web, knowledge graph, and Large Language Model (LLM) technologies to enable intuitive Natural Language Querying (NLQ) of CIM-based data. The goal is to empower users to interact with power system data without deep knowledge of CIM or SPARQL, facilitating faster decision-making and operational efficiency during the renewable and digital transition.

## Architecture and Implementation

The system provides a chatbot API and web interface where users ask questions in natural language. The LLM interprets queries, generates SPARQL, executes them against the knowledge graph, and composes responses. LangChain orchestrates the LLM with external systems including Cognite for time series data.

Core containers:
- **Chatbot UI** (NGINX): web interface for conversational interaction
- **Chatbot Agent** (Python/LangChain): processes requests, integrates with OpenAI and data sources
- **RDF Data** (GraphDB 11): triplestore with SPARQL/GraphQL endpoints holding CIM datasets
- **Chatbot Memory** (Redis): maintains session context

External integrations: OpenAI GPT models, Statnett time series (Cognite), and EntraID for authentication. Deployed on Azure Kubernetes Service (AKS).

The agent has access to several tools:
- `sparql_query`: executes LLM-generated SPARQL queries with validation and prefix correction
- `autocomplete_search`: uses GraphDB's Autocomplete index to identify named entities mentioned in user questions
- `sample_sparql_queries` (N-Shot tool): retrieves similar questions and their SPARQL queries from a vector store to guide query generation
- `display_graphics`: renders electrical diagrams (PowSyBl, Visual Graph)
- `retrieve_time_series` / `retrieve_data_points`: queries Cognite for time series data

## Datasets

The project uses several datasets for testing and experimentation:
- **Nordic44**: A simplified model of the Norwegian grid aligned with market information, including cross-border resources with Sweden and Finland
- **Telemark-120**: A Norwegian dataset including aviation obstacles, assets, and time series data

## Evaluation Methodology

The system is evaluated using an automatically generated KGQA (Knowledge Graph Question Answering) corpus. The generation process has two steps:

1. **Template Generation**: Starting from the ontology and dataset statistics, the system explores valid graph patterns to produce question templates. These cover simple list queries ("list all lines"), single-parameter queries ("list all switches in {substation}"), and multi-hop combinations with filters.

2. **Question Instantiation**: Templates are populated with actual parameter values from the knowledge graph to create concrete question-answer pairs. Each question has a corresponding SPARQL query and expected results.

The corpus covers 107 CIM classes with 1600+ templates and 5600+ questions, split into train (for N-Shot learning), dev (for iterative improvement), and test (for independent measurement) sets.

Evaluation compares the agent's generated SPARQL results against expected answers using Micro/Macro F1 scores. Error analysis categorizes failures (e.g., autocomplete tool misuse, ontology misunderstanding, data issues) to guide systematic improvements.

The latest evaluation (Jan 2026, GPT-5.2) achieved **0.93 Micro F1** on dev and **0.89 on test**. The dynamic N-Shot tool proved to be the single biggest performance factor.

## Demo and further Reading

A public demo of the chatbot is available at https://cim.ontotext.com/chat/ — try asking questions about the Nordic44 power grid in natural language.

The project has produced detailed technical documentation on specific challenges encountered along the way. The following blog posts cover topics from ontology engineering to SPARQL optimization to LLM-assisted data validation:

*   **[Using Semantic Reasoning to Help LLM with SPARQL Generation in Electrical CIM](../Blog-Using-Semantic-Reasoning-to-Help-LLM-with-SPARQL-Generation-in-Electrical-CIM.md)**: Demonstrates how adding inferred relations to the complex Electrical CIM ontology significantly simplifies SPARQL queries, enabling LLMs to generate them more accurately.
*   **[Mapping Electrical Resources with GeoSPARQL](../Blog-Mapping%20Electrical-Resources-with-GeoSPARQL.md)**: Explains how to represent and visualize electrical infrastructure on maps by integrating CIM data with GeoSPARQL and third-party sources like OpenStreetMap.
*   **[Using Double Optional to Select Preferred Value in SPARQL](../Blog-Using-Double-Optional-to-Select-Preferred-Value-in-SPARQL.md)**: Describes a "Double OPTIONAL" SPARQL pattern to efficiently select a single preferred value from multiple possibilities without using complex aggregation logic.
*   **[Trying ChatGPT for Electrical CIM Data Validation](../Blog-Trying-ChatGPT-for-Electrical-CIM-Data-Validation.md)**: Evaluates ChatGPT's ability to identify syntax and modeling errors in Electrical CIM RDF data, finding it helpful but prone to imprecise suggestions compared to expert analysis.
*   **[Ontology Simplification for LLM](../Blog-Ontology-Simplification-for-LLM.md)**: Discusses techniques for simplifying large ontologies like CIM/CGMES for LLM consumption, including shortening descriptions and using simplified schema representations.
