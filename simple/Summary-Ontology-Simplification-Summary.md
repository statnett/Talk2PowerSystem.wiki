# Simplifying Ontologies for LLMs: Lessons from the Field

![Ontology Simplification Header](./simple/img/ontology-simplification-gemini.png)

*Date: 2026-01-20*  
*Based on the detailed technical article by Vladimir Alexiev*

Large Language Models (LLMs) provide new ways to interact with knowledge graphs, but they have constraints. Their context window is limited, and providing them with large, verbose ontologies can lead to confusion or lost instructions.

We encountered this challenge while building the **Talk2PowerSystem** chatbot for Statnett. To enable the chatbot to reliably query the complex electrical grid data, we needed to make the underlying ontology "LLM-friendly." Here is a summary of our approach to optimizing schemas for better performance.

## The Challenge: Information Overload

Standard ontologies like CIM (Common Information Model) or ERA are designed for completeness. They often contain:
-   Long descriptions of regulations.
-   Administrative metadata (creation dates, XML mappings).
-   Translations in multiple languages.
-   Many unused classes and properties.

When an LLM processes this raw data, it consumes many tokens and can lose focus on the relevant structure.

## Strategies for Simplification

We used a pipeline to clean and simplify the ontology before presenting it to the AI.

### 1. Pruning Unnecessary Data
We used SPARQL updates to remove metadata irrelevant to query generation. This includes:
-   **Administrative Indices**: Internal references to regulation clauses or XML schemas.
-   **Version History**: `dct:created` and `dct:modified` timestamps.
-   **Redundant Descriptions**: Non-English comments and excessive metadata for external terms.

### 2. Shortening Descriptions
Descriptions help the LLM understand semantics, but some are too long. We applied filtering to shorten descriptions (e.g., to ~400 characters) while keeping key sentences.

### 3. Subsetting
Instead of using the entire standard (which might have 900+ classes), we query the data to find which classes and properties are *actually populated*. We then generate a subset ontology containing only those active terms.

### 4. Format Optimization
We also looked at optimizing the file format itself. While Turtle (TTL) is standard, it can be verbose. Converting the ontology to a cleaner, more compact representation (like a simplified YAML or compact Turtle) significantly reduces token usage.

## Outcomes

By removing noise and presenting a concise schema, we improved the LLM's ability to generate correct SPARQL and GraphQL queries. A cleaner schema saves tokens and helps the model focus on the relevant data structure.

For the complete technical breakdown, including specific queries and patterns, check out the [full technical article](./Blog-Ontology-Simplification-for-LLM.md).
