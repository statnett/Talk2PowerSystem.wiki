# ac_lines.sparql

## Question
Which AC line segments (with electrical parameters, connectivity, status, limits, and loss assignment per terminal) exist in a given region, and what are their key properties?

## TLDR;
Returns one row per `cim:ACLineSegment` in the selected `${region}` with R/X/B/G, base voltage, length, connectivity nodes, terminal-connected flags, service status, optional active power limit named `${rate}`, and assigns total active power losses to the terminal with the lower export (via `SvPowerFlow.p`). Filters out self-loops, incomplete terminals, disabled-for-analysis equipment, and lines with fewer than two terminals.

## Explanation
**Scope & prefixes.**  
The query operates on IEC CIM v16 plus a Statnett extension (`SN:`) and XSD. It expects equipment data to be reachable via an ENTSO-E equipment graph IRI obtained from `?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo` and then accessed in a federated `SERVICE ?eq_repo { ... }` block.

**Core extraction (`SERVICE` block).**
- Selects each `?acline a cim:ACLineSegment` and reads its series/shunt parameters:
    - `cim:ACLineSegment.r` → `?r`
    - `cim:ACLineSegment.x` → `?x`
    - `cim:ACLineSegment.bch` → `?b`
    - Optional `cim:ACLineSegment.gch` → `?g`
- Identifiers: `cim:IdentifiedObject.mRID` (`?mrid`) and `cim:IdentifiedObject.name` (`?name`).
- Nominal voltage via the base voltage chain:
  `cim:ConductingEquipment.BaseVoltage / cim:BaseVoltage.nominalVoltage` → `?un`.
- Physical length: `cim:Conductor.length` → `?length`.
- Terminals & topology:
    - `?terminal cim:Terminal.ConductingEquipment ?acline`
    - `?terminal cim:Terminal.ConnectivityNode ?con_node`
    - Terminal sequence number `?nr` from `cim:Terminal.sequenceNumber` or `cim:ACDCTerminal.sequenceNumber` (covers AC/DC terminal property alternatives).
- Topology → Substation → Area:
    - `?con_node cim:ConnectivityNode.ConnectivityNodeContainer / cim:VoltageLevel.Substation ?substation`
    - `?substation cim:Substation.Region / cim:SubGeographicalRegion.Region / cim:IdentifiedObject.name ?area`
- Optional equipment-level flag: `SN:Equipment.networkAnalysisEnable ?analysis_enabled`
  (used later to exclude equipment unless analysis is enabled; defaults to `True` if absent).
- Optional active power limit:
  Finds an `cim:ActivePowerLimit` that belongs to a set attached to this `?acline`, **with a specific name `${rate}`**, and returns its `cim:ActivePowerLimit.value` as `?rate`.

**State & flows (outside `SERVICE`).**
- Optional steady-state service status: inverse path from `cim:SvStatus`:
  `?acline ^cim:SvStatus.ConductingEquipment / cim:SvStatus.inService ?in_service`.
- Terminal online flag and active power:
    - `?terminal cim:ACDCTerminal.connected ?connected`
    - Optional flow `?p` via `?terminal ^cim:SvPowerFlow.Terminal / cim:SvPowerFlow.p ?p`.

**Terminal-specific splitting (node 1 vs. node 2).**
Using `BIND` with the terminal sequence number `?nr`:
- For `?nr = 1`, populate `?p_1` (as string), `?connected_1`, and `?connectivity_node_1`; otherwise set empty string (`''`) or `False`.
- For `?nr = 2`, similarly populate `?p_2`, `?connected_2`, and `?connectivity_node_2`.
  This pattern lets later `MAX()` aggregation recover the single non-empty value among grouped rows.

**Regional filter.**
`FILTER (REGEX(?area, '${region}'))` keeps only equipment whose area name matches the provided `${region}` regex.

**Aggregation & computed outputs.**
Grouping key is `?acline`, so results collapse to one row per line segment. The `SELECT` uses extensive `MAX()` aggregation to pick the single meaningful value from each group:
- Scalar picks: `?mrid`, `?name`, `?r`, `?x`, `?b`, `?g`, `?un`, `?length`, `?rate`, `?connectivity_node_1`, `?connectivity_node_2`.
- Status: `?status` is `COALESCE(MAX(?in_service), MAX(?connected_1) && MAX(?connected_2), True)`:
    1) Prefer explicit `SvStatus.inService`;
    2) Else, both terminals must be connected;
    3) Else default `True` (assume in service if no info).
- Loss allocation per terminal:
  Convert the (string-bounded) `?p_1`/`?p_2` to doubles via `xsd:double(MAX(?p_1))`, etc.
    - Compute total active power loss as `MAX(?p_1) + MAX(?p_2)`.
    - If `p_1 < p_2`, assign this sum to `?ploss_1`, else 0.
    - If `p_1 > p_2`, assign the sum to `?ploss_2`, else 0.
      This ensures only one terminal receives the loss number (ties yield 0 on both sides).
- Rationale for `MAX()` on strings/booleans:
    - For strings, the non-empty string is lexicographically greater than `''`, so `MAX()` selects the populated one.
    - For booleans, `True > False`, so `MAX()` returns `True` if any grouped row has it.

**Post-aggregation filters (`HAVING`).**
The result keeps only “valid” line segments:
1) Not a self-loop: `MAX(?connectivity_node_1) != MAX(?connectivity_node_2)`
2) Both terminals present and non-empty.
3) At least two grouped rows (two terminals): `COUNT(*) > 1`.
4) Equipment is enabled for analysis if the flag exists:
   `COALESCE(MAX(?analysis_enabled), True)`.

**Parameters you supply:**
- `${region}` — a regex to match area names (e.g., `^NO[12]$`).
- `${rate}` — the *name* of the `ActivePowerLimit` to fetch (e.g., `"NTC summer"`).

Overall, this produces a clean, one-row-per-ACLineSegment table with electrical characteristics, topology endpoints, operational status, optional limits, and a deterministic loss allocation to one of the two terminals.

## SPARQL

```sparql
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT
# Below a lot of max aggregation is performed. For variables without any suffix (_1 og _2) all values within the
# group are equal and we might as well just pick the maximum value. For variables with the suffix _1 og _2, the
# value we want to extract either exist as one entry in the group. The other entry is an empty string. Since
# all strings are greater than the empty string, max-aggregation will pick the value we want. For the boolan
# value ?connected_1 (or_2), the default value is False. By a similar argument True is larger than False,
# thus max-aggregation will pick True if it exists in the group
(MAX(?mrid) AS ?mrid) (MAX(?name) AS ?name)
# If SvPower at node 1 is smaller than SvPower at node 2, we assign the loss (sum of the two) to node_1. In case
# SvPower at node 1 is larger than on node 2, the loss is assigned to node_2
(IF(xsd:double(MAX(?p_1)) < xsd:double(MAX(?p_2)),xsd:double(MAX(?p_1)) + xsd:double(MAX(?p_2)),xsd:double(0.0)) AS ?ploss_1) (IF(xsd:double(MAX(?p_1)) > xsd:double(MAX(?p_2)),xsd:double(MAX(?p_1)) + xsd:double(MAX(?p_2)),xsd:double(0.0)) AS ?ploss_2) (MAX(?r) AS ?r) (MAX(?rate) AS ?rate) (COALESCE(MAX(?in_service), MAX(?connected_1) && MAX(?connected_2), True) AS ?status) (MAX(?un) AS ?un) (MAX(?x) AS ?x) (MAX(?b) AS ?b) (MAX(?g) AS ?g) (MAX(?length) AS ?length) (MAX(?connectivity_node_1) AS ?connectivity_node_1) (MAX(?connectivity_node_2) AS ?connectivity_node_2) WHERE {
  # TODO: Check if SN:Equipment.networkAnalysisEnable is on it's way into the standard
  # Assume π equivalent with at least r,x and b shunt.
  # Extract properties for ACLineSegments
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo
  SERVICE ?eq_repo {
    ?acline cim:ACLineSegment.r ?r ;
            cim:ACLineSegment.x ?x ;
            cim:ACLineSegment.bch ?b ;
            cim:IdentifiedObject.mRID ?mrid ;
            cim:IdentifiedObject.name ?name ;
            cim:ConductingEquipment.BaseVoltage/cim:BaseVoltage.nominalVoltage ?un ;
            cim:Conductor.length ?length .
    ?terminal cim:Terminal.ConductingEquipment ?acline ;
              cim:Terminal.ConnectivityNode ?con_node ;
              cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber ?nr .
    # Find substation of each connectivity node of the terminals above
    ?con_node cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation ?substation ;
              cim:IdentifiedObject.mRID ?connectivity_node .
    # Find area and optionally bidzone for each substation
    ?substation cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
    OPTIONAL {
      ?acline cim:ACLineSegment.gch ?g .
    }
    OPTIONAL {
      ?acline SN:Equipment.networkAnalysisEnable ?analysis_enabled .
    }
    # If exists, extract active power limit for acline
    OPTIONAL {
      ?_lim cim:OperationalLimit.OperationalLimitSet/cim:OperationalLimitSet.Equipment ?acline ;
            a cim:ActivePowerLimit ;
            cim:IdentifiedObject.name '${rate}' ;
            cim:ActivePowerLimit.value ?rate .
    }
  } .
  OPTIONAL {
    # Search for acline SV status will be combined with SSH connected
    ?acline ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service .
  }
  # Find properties in TP/SV/SSH profile for each terminal.
  ?terminal cim:ACDCTerminal.connected ?connected .
  OPTIONAL {
    ?terminal ^cim:SvPowerFlow.Terminal/cim:SvPowerFlow.p ?p .
  }
  # Create variables for node 1 and node 2
  BIND (IF(?nr = 1,STR(?p),'') AS ?p_1)
  BIND (IF(?nr = 1,?connected,False) AS ?connected_1)
  BIND (IF(?nr = 2,STR(?p),'') AS ?p_2)
  BIND (IF(?nr = 2,?connected,False) AS ?connected_2)
  BIND (IF(?nr = 1,?connectivity_node,'') AS ?connectivity_node_1)
  BIND (IF(?nr = 2,?connectivity_node,'') AS ?connectivity_node_2)
  FILTER (REGEX(?area,'${region}'))
}
GROUP BY ?acline
# Filtration rules
# 1) We don't need lines connecting nodes to themselves
# 2) Only extract lines where at least two nodes exist
# 3) Only extract lines where SN:Equipment.networkAnalysisEnable is True (if the field exists)
HAVING ((MAX(?connectivity_node_1) != MAX(?connectivity_node_2)) && (MAX(?connectivity_node_1) != "") && (MAX(?connectivity_node_2) != "") && (COUNT(*) > 1) && COALESCE(MAX(?analysis_enabled), True))
```

# associated_switches.sparql

## Question
For each non-switch piece of conducting equipment, which nearby switches share a connectivity node with it (i.e., are associated at the same node), and what are their mRIDs and names?

## TLDR;
Finds, per non-switch ConductingEquipment, all connected switches that have at least two terminals (so they can actually connect/disconnect), then aggregates the switches’ mRIDs and names into comma‑separated lists.

## Explanation
- **Core idea:** Start from a piece of `cim:ConductingEquipment` (`?equipment`), walk to its terminals and the shared `cim:ConnectivityNode`, then back out to other conducting equipment on that same node. Among those neighbors, keep only those that are `cim:Switch` instances.
- **Graph path:**  
  `?equipment ^cim:Terminal.ConductingEquipment / cim:Terminal.ConnectivityNode / ^cim:Terminal.ConnectivityNode / cim:Terminal.ConductingEquipment ?switch`  
  This means: from `?equipment` ←(has Terminal)— go to its `ConnectivityNode` — then to all other Terminals on that node — and finally to their `ConductingEquipment` (`?switch`). This finds equipment that is co‑incident at the same node as `?equipment`.
- **Ensure the neighbor is a switch:** `?switch cim:Switch.normalOpen ?_normalOpen` leverages the `Switch`-specific property to both type‑narrow to switches and capture their normal open state.
- **Require a usable (two-terminal) switch:**  
  `?switch ^cim:Terminal.ConductingEquipment / cim:ACDCTerminal.sequenceNumber 2` ensures the switch has a terminal numbered `2`, excluding single‑terminal switches that cannot actually connect/disconnect circuits.
- **Exclude the starting equipment if it’s a switch:**  
  `MINUS { ?equipment cim:Switch.normalOpen ?_open }` removes any `?equipment` that is itself a switch; the query is about switches *associated to* other equipment.
- **Outputs & aggregation:**
    - `SAMPLE(?equipment_mrid)` and `SAMPLE(?name)` pick a representative mRID and name for the grouped `?equipment` (since we `GROUP BY ?equipment` these are stable per group).
    - `GROUP_CONCAT(?switch_mrid)` and `GROUP_CONCAT(?switch_name)` aggregate all associated switches’ identifiers and names into comma‑separated strings.
- **Result:** One row per non-switch conducting equipment, listing all co‑located (same node) operational switches with at least two terminals.

## SPARQL

```sparql
# Name: Associated switches
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT (SAMPLE(?equipment_mrid) AS ?mrid) (SAMPLE(?name) AS ?name) (GROUP_CONCAT(?switch_mrid; SEPARATOR=',') AS ?switch_mrids) (GROUP_CONCAT(?switch_name; SEPARATOR=',') AS ?switch_names) WHERE {
  {
    ?equipment ^cim:Terminal.ConductingEquipment/cim:Terminal.ConnectivityNode/^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment ?switch ;
               cim:IdentifiedObject.name ?name ;
               cim:IdentifiedObject.mRID ?equipment_mrid .
    ?switch cim:Switch.normalOpen ?_normalOpen ;
            cim:IdentifiedObject.mRID ?switch_mrid ;
            cim:IdentifiedObject.name ?switch_name ;
            # Only include switches that have a "second" terminal (exclude single-terminal switches)
            ^cim:Terminal.ConductingEquipment/cim:ACDCTerminal.sequenceNumber 2 .
  }
  MINUS {
    ?equipment cim:Switch.normalOpen ?_open
  }
}
GROUP BY ?equipment
```

# base_voltage.sparql

## Question
What is the average operating voltage observed on each BaseVoltage and what are the corresponding BaseVoltage mRID and nominal voltage (Un)?

## TLDR;
For each `cim:BaseVoltage`, compute the average of positive `SvVoltage.v` values on its topological nodes, then return that average alongside the BaseVoltage’s `mRID` and nominal voltage `Un` via a federated lookup.

## Explanation
The query is structured in two parts:

1. **Aggregation subquery (operating voltage per BaseVoltage)**
    - It starts from each **TopologicalNode** (`?top_node`) and walks **backwards** along the property path `^cim:SvVoltage.TopologicalNode` to find all `cim:SvVoltage` state variables that reference that node.
    - For each such `SvVoltage`, it reads the measured/estimated voltage `cim:SvVoltage.v` as `?voltage` and the node’s associated `cim:TopologicalNode.BaseVoltage` as `?base_voltage`.
    - It filters out non‑positive readings: `FILTER (xsd:double(STR(?voltage)) > 0.0)`. The `STR(...)` then `xsd:double(...)` casts ensure a numeric comparison regardless of the literal’s original datatype.
    - It groups by `?base_voltage` and computes `AVG(...)` across all included `SvVoltage.v` values to produce `?operating_voltage`. The result is one row per BaseVoltage with its average observed operating voltage.

2. **Federated enrichment (nominal Un and identifiers)**
    - The triple `?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo` provides the **endpoint IRI** of an equipment repository in `?eq_repo`.
    - A `SERVICE ?eq_repo { ... }` block then dereferences each `?base_voltage` to:
        - fetch its nominal voltage `cim:BaseVoltage.nominalVoltage` as `?un`, and
        - fetch its identifier `cim:IdentifiedObject.mRID` as `?mrid`.
    - The outer `SELECT` returns `?mrid` (BaseVoltage ID), `?un` (nominal), and the aggregated `?operating_voltage` side by side, letting you compare actual average operating voltage against the BaseVoltage’s nominal Un.

**Result semantics:** Each result row corresponds to a single `cim:BaseVoltage` resource: its unique `mRID`, its nominal voltage `Un`, and the average of positive `SvVoltage.v` values observed on all topological nodes that reference that BaseVoltage.

## SPARQL

```sparql
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?mrid ?un ?operating_voltage {
  {
    SELECT ?base_voltage (AVG(xsd:double(STR(?voltage))) AS ?operating_voltage) {
      ?top_node ^cim:SvVoltage.TopologicalNode/cim:SvVoltage.v ?voltage ;
                cim:TopologicalNode.BaseVoltage ?base_voltage .
      FILTER (xsd:double(STR(?voltage)) > 0.0)
    }
    GROUP BY ?base_voltage
  }
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    # Find the nominal voltage from the base voltage associated with the topological node
    ?base_voltage cim:BaseVoltage.nominalVoltage ?un ;
                  cim:IdentifiedObject.mRID ?mrid
  }
}
```