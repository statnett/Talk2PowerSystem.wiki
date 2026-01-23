# Blog: Using Semantic Reasoning to Simplify LLM SPARQL Generation for Electrical CIM

*This is a summary of the detailed technical report: [Using Semantic Reasoning to Help LLM with SPARQL Generation in Electrical CIM](Blog-Using-Semantic-Reasoning-to-Help-LLM-with-SPARQL-Generation-in-Electrical-CIM.md).*

## The Challenge: Complexity in Electrical CIM

The Common Information Model (CIM) for electricity is a robust standard for representing the entire electrical enterprise. However, its granularity makes querying difficult. A simple request like "List all substations connected via an AC-line to substation X" requires navigating a deep hierarchy of objects:
*   Substations contain VoltageLevels, which contain Bays, which contain Equipment.
*   Equipment connects via Terminals to ConnectivityNodes, which connect to other Terminals.

A raw SPARQL query for this traversal involves multiple unions, transitive closures, and property paths. While execution is fast (approx. 0.1s), the query structure is too complex for Large Language Models (LLMs) to generate reliably. LLMs often produce syntactically correct but semantically inefficient or incorrect queries when faced with such deep nesting.

## The Solution: Semantic Reasoning and Inference

To address this, we implemented standard OWL2 RL rules to introduce "shortcut" relations that simplify the graph structure for the LLM without altering the underlying data model.

![Semantic Reasoning Simplification](./simple/img/semantic-reasoning-simplification.png)

We defined a new namespace `cimr:` (CIM Rules) and added the following inferences:
1.  **Union Properties:** `cimr:hasPart` aggregates various containment relations (e.g., `EquipmentContainer.Equipments`, `Substation.VoltageLevels`).
2.  **Transitive Closure:** `cimr:hasPartTransitive` allows querying parts at any depth.
3.  **Property Paths:** `cimr:connectedTo` shortcuts the Terminal-ConnectivityNode-Terminal path.
4.  **Composite Paths:** `cimr:connectedThroughPart` links containers directly if their internal components are connected.

## Outcomes

### 1. Simplified Queries
The complex SPARQL query was reduced to a few readable lines. The LLM can now simply ask for `cimr:connectedThroughPart` rather than constructing a multi-line property path.

**Before (simplified snippet):**
```sparql
(cim:EquipmentContainer.Equipments|...)+ / cim:ConductingEquipment.Terminals / ... / cim:Equipment.EquipmentContainer ?line
```

**After:**
```sparql
cimr:connectedThroughPart ?line
```

### 2. Performance and Efficiency
We created a custom `cim.pie` ruleset with custom optimizations like `transitiveOver` and fixed-arity property chains to keep reasoning efficient. The inferred triples increased the knowledge graph size by approximately 1.95x, a manageable expansion that enables significantly easier querying with negligible impact on query speed.

## Conclusion

By applying semantic reasoning, we bridge the gap between complex domain ontologies and LLM capabilities. Documenting these inferred properties allows the LLM to discover and use them, transforming a prone-to-error generation task into a reliable one.

*For full technical details, including query examples and inference rule definitions, see the [original document](Blog-Using-Semantic-Reasoning-to-Help-LLM-with-SPARQL-Generation-in-Electrical-CIM.md).*
