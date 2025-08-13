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
# Name: AC Lines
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
HAVING ((MAX(?connectivity_node_1) != MAX(?connectivity_node_2)) && (MAX(?connectivity_node_1) != "") && (MAX(?connectivity_node_2) != "") && (COUNT(*) > 1) && COALESCE(MAX(?analysis_enabled), True))```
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
        # Only included switches that has a "second" terminal. There are switches
        # that only have one terminal. These switches can not connect/disconnect anything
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
# Name: Base voltage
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

# borders.sparql

## Question
Which AC lines connect two different geographical regions (borders), and what are their terminal and market details—limited to lines touching a given `${region}`?

## TLDR;
Find ACLineSegments whose two terminals lie in **different** top-level regions, optionally return their market code, include terminal mRIDs, and restrict results to lines where **either end** matches `${region}`. Excludes HVDC and only includes equipment enabled for network analysis (or missing that flag).

## Explanation
- **Target equipment**  
  The query selects `cim:ACLineSegment` instances and extracts their identifiers and names:
    - `?acline a cim:ACLineSegment ; cim:IdentifiedObject.mRID ?mrid ; cim:IdentifiedObject.name ?name .`

- **Optional metadata**  
  Two optional lookups enrich the lines:
    - `?market_code`: via the equipment container to a `SN:Line` extension:  
      `cim:Equipment.EquipmentContainer / SN:Line.marketCode ?market_code`
    - `?_analysis_enabled`: Statnett extension flag on the equipment:  
      `SN:Equipment.networkAnalysisEnable ?_analysis_enabled`

- **Terminals and area derivation**  
  Each AC line should have two terminals. The query explicitly fetches both ends by **sequence number**:
    - For terminal 1 (`?terminal1`):  
      `(cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber) 1`
    - For terminal 2 (`?terminal2`):  
      `(cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber) 2`  
      The union `|` in the property path covers models where the sequence number may be stated on either `cim:Terminal` or `cim:ACDCTerminal`.

  From each terminal it climbs the network containment hierarchy to get the **top-level region name**:
  ```
  Terminal
    → cim:Terminal.ConnectivityNode
    → cim:ConnectivityNode.ConnectivityNodeContainer
    → cim:VoltageLevel.Substation
    → cim:Substation.Region
    → cim:SubGeographicalRegion.Region
    → cim:IdentifiedObject.name  → ?area_1 / ?area_2
  ```
  It also keeps each terminal’s mRID as `?t_mrid_1` and `?t_mrid_2`.

- **Border logic (different regions)**  
  `FILTER (?area_1 != ?area_2)` ensures the two terminal ends sit in different top-level regions—i.e., the line crosses a **regional border**.

- **Region scoping**  
  `FILTER (REGEX(?area_1,'${region}') || REGEX(?area_2,'${region}'))` limits results to lines that touch the user-supplied `${region}` on **either** end. (Regex is case-sensitive unless your engine defaults otherwise.)

- **Exclude HVDC lines**  
  `FILTER (!REGEX(?name,'HVDC'))` removes lines whose **name** contains “HVDC”, focusing the result set on **AC** interconnectors. (This relies on naming convention.)

- **Network-analysis enablement (default permissive)**  
  The flag is made **truthy-by-default** using:
  ```
  BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)
  FILTER (?analysis_enabled)
  ```
  If the `SN:Equipment.networkAnalysisEnable` property is missing, the line is treated as enabled; if present and `false`, the line is excluded.

- **Output columns**  
  The `SELECT` projects:
    - Line identity: `?mrid`, `?name`
    - Optional market: `?market_code`
    - Areas at each end: `?area_1`, `?area_2`
    - Terminal identities: `?t_mrid_1`, `?t_mrid_2`

Overall, the query returns AC inter-regional tie-lines (borders) relevant to a given `${region}`, with helpful terminal and market context.

## SPARQL

```sparql
# Name: Borders
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?name ?market_code ?area_1 ?area_2 ?t_mrid_1 ?t_mrid_2 WHERE {
    # Extract mRID, name and optionally market_code for aclines
    ?acline a cim:ACLineSegment ;
    cim:IdentifiedObject.mRID ?mrid ;
    cim:IdentifiedObject.name ?name .
    OPTIONAL {
        ?acline cim:Equipment.EquipmentContainer/SN:Line.marketCode ?market_code
    } .
    OPTIONAL {
        ?acline SN:Equipment.networkAnalysisEnable ?_analysis_enabled .
    }
    # Extract properties for the terminal connected to one end of the acline (sequenceNumber 1)
    ?terminal1 a cim:Terminal ;
    cim:Terminal.ConductingEquipment ?acline ;
    cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber 1 ;
    cim:Terminal.ConnectivityNode/cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area_1 ;
    cim:IdentifiedObject.mRID ?t_mrid_1 .
    # Extract properties for the terminal connected to the other end of the acline (sequenceNumber 2)
    ?terminal2 a cim:Terminal ;
    cim:Terminal.ConductingEquipment ?acline ;
    cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber 2 ;
    cim:Terminal.ConnectivityNode/cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area_2 ;
    cim:IdentifiedObject.mRID ?t_mrid_2 .
    FILTER (?area_1 != ?area_2)
    FILTER (REGEX(?area_1,'${region}') || REGEX(?area_2,'${region}'))
    FILTER (!REGEX(?name,'HVDC')) # Ignore HVDC
    BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)
    FILTER (?analysis_enabled)
}
```

# branch_node_withdraw.sparql

## Question
Which connected terminals of AC line segments, series compensators, and power transformers within a given region are associated with which topological nodes, and what are their instantaneous active/reactive power flows (p, q) and connectivity-node mRIDs—considering only equipment enabled for network analysis?

## TLDR;
Filters to ACLineSegment / SeriesCompensator / PowerTransformer terminals in a target region, pulls their SvPowerFlow (p, q), resolves the terminal’s topological node via either the connectivity node or the terminal, defaults `networkAnalysisEnable` to true, and returns only connected, analysis-enabled results.

## Explanation
1. **Equipment-scope subquery (inside `SERVICE ?eq_repo`)**
    - `?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .` locates the Equipment profile repository/graph IRI and binds it to `?eq_repo`.
    - `SERVICE ?eq_repo { ... }` runs the inner pattern specifically against that Equipment graph.
    - `VALUES ?rdf_type { cim:ACLineSegment cim:SeriesCompensator cim:PowerTransformer }` restricts the query to the three branch-like equipment classes.
    - `?component a ?rdf_type .` picks each equipment instance of those classes.
    - `OPTIONAL { ?component SN:Equipment.networkAnalysisEnable ?_analysis_enabled . }` captures a vendor/extension flag that can disable an equipment from analysis.
    - Each equipment’s **terminal** is retrieved:
        - `?terminal cim:Terminal.ConductingEquipment ?component ;`
        - `cim:IdentifiedObject.mRID ?mrid ;` — note: here `?mrid` is the **terminal’s** mRID (not the equipment’s).
        - `cim:Terminal.ConnectivityNode ?con_node .`
    - The terminal’s connectivity node mRID is exposed: `?con_node cim:IdentifiedObject.mRID ?connectivity_node .`
    - **Regional filter**: Navigates from the connectivity node up the container hierarchy to an area name:
      ```
      ?con_node
        cim:ConnectivityNode.ConnectivityNodeContainer/
        cim:VoltageLevel.Substation/
        cim:Substation.Region/
        cim:SubGeographicalRegion.Region/
        cim:IdentifiedObject.name ?area .
      ```
      Then `FILTER (REGEX(?area,'${region}'))` restricts results to the requested region (placeholder `${region}` is meant to be substituted by the caller).

2. **Status and state variables (outside the SERVICE block)**
    - `?terminal cim:ACDCTerminal.connected ?connected .` keeps only terminals currently in the connected state (later enforced by a filter).
    - Joins to the SV (state variables) profile to bring in the terminal’s power flow:
      ```
      ?_sv_t cim:SvPowerFlow.Terminal ?terminal ;
             cim:SvPowerFlow.p ?p ;
             cim:SvPowerFlow.q ?q .
      ```

3. **Resolving the topological node (two paths with `UNION`)**
    - Preferred path via connectivity node: `?con_node cim:ConnectivityNode.TopologicalNode ?topological_node .`
    - Fallback when CN→TN mapping is absent:
        - `FILTER NOT EXISTS { ?con_node cim:ConnectivityNode.TopologicalNode ?topological_node }`
        - Use terminal’s mapping instead: `?terminal cim:Terminal.TopologicalNode ?topological_node .`
    - Expose the topological node identifier: `?topological_node cim:IdentifiedObject.mRID ?node .`

4. **Analysis-enable defaulting and final filters**
    - `BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)` treats missing `networkAnalysisEnable` as `True`.
    - `FILTER (?analysis_enabled)` and `FILTER (?connected)` yield only analysis-enabled **and** currently connected terminals.

5. **Outputs**
    - `SELECT ?mrid ?node ?p ?q ?connectivity_node`
    - For each qualifying terminal:
        - `?mrid`: terminal mRID
        - `?node`: associated topological node mRID
        - `?p`, `?q`: active/reactive power flow from `SvPowerFlow`
        - `?connectivity_node`: the CN mRID the terminal is attached to

**Net effect:** The query “withdraws”/extracts branch-end (terminal-level) injections for specified branch equipment in a region, mapped to the operative topological nodes, constrained to equipment that is both analysis-enabled (or unspecified) and electrically connected.

## SPARQL

```sparql
# Name: Branch node withdraw
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?node ?p ?q ?connectivity_node WHERE {
  {
    SELECT * WHERE {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        # Specify components wer are interested in
        VALUES ?rdf_type { cim:ACLineSegment cim:SeriesCompensator cim:PowerTransformer } .
        ?component a ?rdf_type .
        OPTIONAL {
          ?component SN:Equipment.networkAnalysisEnable ?_analysis_enabled .
        }
        ?terminal cim:Terminal.ConductingEquipment ?component ;
                  cim:IdentifiedObject.mRID ?mrid ;
                  cim:Terminal.ConnectivityNode ?con_node .
        ?con_node cim:IdentifiedObject.mRID ?connectivity_node .
        # Find area for the connectivity node of the terminal
        ?con_node cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
        FILTER (REGEX(?area,'${region}'))
      }
    }
  }
  # Extract properties of each terminal from the SV/TP/SSH profile.
  # If exists, the mRID of the topological node associated with the terminal is etracted
  ?terminal cim:ACDCTerminal.connected ?connected .
  ?_sv_t cim:SvPowerFlow.Terminal ?terminal ;
         cim:SvPowerFlow.p ?p ;
         cim:SvPowerFlow.q ?q .
  {
    ?con_node cim:ConnectivityNode.TopologicalNode ?topological_node .
  }
  UNION {
    FILTER NOT EXISTS {
      ?con_node cim:ConnectivityNode.TopologicalNode ?topological_node
    }
    ?terminal cim:Terminal.TopologicalNode ?topological_node .
  }
  ?topological_node cim:IdentifiedObject.mRID ?node .
  # Assign analysis enabled (all True if not exist)
  BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)
  FILTER (?analysis_enabled)
  FILTER (?connected)
}
```

# bus.sparql

## Question
Which topological buses (nodes) exist in a given region, what are their names, voltages, substations, bidding zones, and state‑variable voltages, and which of them act as swing buses?

## TLDR;
Return one row per `TopologicalNode` (bus) filtered by region, enriched with equipment (EQ) data for nominal/base voltage and substation context, plus real‑time `SvVoltage`, island membership, bidding zone (if any), and a boolean flag indicating whether the bus is the island angle reference (swing bus).

## Explanation
This SPARQL query targets a Common Information Model (CIM) dataset with multiple profiles (TP/SV/EQ/SSH) and some profile extensions. It composes information primarily from the **Topology Processing** (TP) and **State Variables** (SV) profiles, and federates to the **Equipment** (EQ) repository to fetch nominal voltages and substation/region context.

### Prefixes
- `cim:` Core CIM 16 schema.
- `SN:` Statnett CIM extension.
- `entsoeSecretariat:` ENTSO‑E profile extension used for EIC codes.

### Core node selection (TP/SV)
```
?top_node
  cim:TopologicalNode.BaseVoltage ?base_voltage ;
  cim:TopologicalNode.ConnectivityNodeContainer ?container ;
  cim:IdentifiedObject.mRID ?mrid ;
  cim:IdentifiedObject.name ?busname ;
  ^cim:SvVoltage.TopologicalNode/cim:SvVoltage.v ?sv_voltage .
```
- Selects each `TopologicalNode` (a bus).
- Captures its:
    - `BaseVoltage` link (`?base_voltage`).
    - Owning container (`?container`), typically a `VoltageLevel`.
    - CIM identifiers/name (`?mrid`, `?busname`).
    - Current **state variable voltage magnitude** (`?sv_voltage`) via a **reverse property path**:
      `^cim:SvVoltage.TopologicalNode` finds the `SvVoltage` tied to this node, then `cim:SvVoltage.v` gets the value.

### Optional island context (TP)
```
OPTIONAL {
  ?top_node ^cim:TopologicalIsland.TopologicalNodes/cim:IdentifiedObject.name ?island_name .
}
OPTIONAL {
  ?top_node ^cim:TopologicalIsland.AngleRefTopoligicalNode ?angle_ref .
}
```
- First block: gets the **topological island** name that contains the node (reverse path from island to its nodes).
- Second block: checks whether this node is the **angle reference** of its island (i.e., the swing bus). If the triple is present, `?angle_ref` is bound.

### Dynamic federation to the EQ repository
```
?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
SERVICE ?eq_repo { ... }
```
- The dataset contains a triple that binds `?eq_repo` to the **SPARQL endpoint** (or service graph IRI) for the **Equipment** profile.
- `SERVICE ?eq_repo { ... }` uses this dynamically discovered endpoint/graph to pull equipment‑side metadata:
    - From the node’s `BaseVoltage`:
      ```
      ?base_voltage cim:BaseVoltage.nominalVoltage ?un ;
                    cim:IdentifiedObject.mRID ?base_voltage_mrid .
      ```
      Retrieves nominal voltage (`?un`) and the BaseVoltage mRID.
    - From the node’s container (`VoltageLevel`) up to its **Substation**:
      ```
      ?container cim:VoltageLevel.Substation ?_substation .
      ?_substation
        cim:IdentifiedObject.mRID ?substation_mrid ;
        cim:IdentifiedObject.name ?substation_name ;
        cim:Substation.Region/
          cim:SubGeographicalRegion.Region/
          cim:IdentifiedObject.name ?area .
      ```
        - Finds the hosting **Substation**, its mRID/name, and the enclosing **Geographical/SubGeographical Region** name (`?area`).
    - Optional **bidding area** via Statnett + ENTSO‑E extensions:
      ```
      OPTIONAL {
        ?_substation SN:Substation.MarketDeliveryPoint/
                     SN:MarketDeliveryPoint.BiddingArea/
                     entsoeSecretariat:IdentifiedObject.energyIdentCodeEIC ?bidzone
      }
      ```
        - If present, returns the EIC code of the bidding zone (`?bidzone`).

### Regional filter
```
FILTER REGEX(?area,'${region}')
```
- Keeps only rows whose `?area` matches the supplied **`region` parameter** (string/regex). This parameter is intended to be injected by the client at runtime.

### Derived flags and defaults
```
BIND (IF(BOUND(?angle_ref),True,False) AS ?is_swing_bus)
BIND (COALESCE(?island_name, "Unknown") AS ?island)
```
- `?is_swing_bus`: `True` if the optional `AngleRefTopoligicalNode` triple existed for the node (node is the island’s angle reference), else `False`.
- `?island`: uses the island name if found; otherwise the literal `"Unknown"`.

### Output columns (SELECT)
- `?node` — the TopologicalNode mRID (`?mrid` as `?node`).
- `?busname` — Topological node (bus) name.
- `?substation` — Substation name.
- `?un` — Nominal voltage (from `BaseVoltage.nominalVoltage`).
- `?base_voltage_mrid` — BaseVoltage mRID.
- `?substation_mrid` — Substation mRID.
- `?bidzone` — Optional EIC code of the bidding area for the substation.
- `?sv_voltage` — Measured/estimated SV voltage magnitude at the bus.
- `?island` — Topological island name (or `"Unknown"`).
- `?is_swing_bus` — Boolean flag indicating swing bus status.

### Notes & assumptions
- The reverse paths (`^...`) are used to traverse from `TopologicalNode` back to related resources defined in other classes.
- The federation pattern assumes your dataset exposes a triple that maps to a valid EQ `SERVICE` target; without it, the `SERVICE ?eq_repo { ... }` block would not execute.
- The filter uses a regex over `?area`; tune it (e.g., anchors / case‑insensitive flag) as needed for your region strings.

## SPARQL

```sparql
# Name: Bus
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX entsoeSecretariat: <http://entsoe.eu/Secretariat/ProfileExtension/1#>
SELECT (?mrid AS ?node) ?busname (?substation_name AS ?substation) ?un ?base_voltage_mrid ?substation_mrid ?bidzone ?sv_voltage ?island ?is_swing_bus WHERE {
  # Extract propertoes from the TP/SV/SSH profile for each topological node
  ?top_node cim:TopologicalNode.BaseVoltage ?base_voltage ;
            cim:TopologicalNode.ConnectivityNodeContainer ?container ;
            cim:IdentifiedObject.mRID ?mrid ;
            cim:IdentifiedObject.name ?busname ;
            ^cim:SvVoltage.TopologicalNode/cim:SvVoltage.v ?sv_voltage .
  OPTIONAL {
    ?top_node ^cim:TopologicalIsland.TopologicalNodes/cim:IdentifiedObject.name ?island_name .
  }
  OPTIONAL {
    ?top_node ^cim:TopologicalIsland.AngleRefTopoligicalNode ?angle_ref .
  }
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    # Find the nominal voltage from the base voltage associated with the topological node
    ?base_voltage cim:BaseVoltage.nominalVoltage ?un ;
                  cim:IdentifiedObject.mRID ?base_voltage_mrid .
    # Extract properties from the connectivity node container associated with each topoligical node
    ?container cim:VoltageLevel.Substation ?_substation .
    # Extract information about the substation associated with the connectivity node container
    ?_substation cim:IdentifiedObject.mRID ?substation_mrid ;
                 cim:IdentifiedObject.name ?substation_name ;
                 cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
    # Extract the bidzone of each substation if it exists
    OPTIONAL {
      ?_substation SN:Substation.MarketDeliveryPoint/SN:MarketDeliveryPoint.BiddingArea/entsoeSecretariat:IdentifiedObject.energyIdentCodeEIC ?bidzone
    }
  } .
  FILTER REGEX(?area,'${region}')
  BIND (IF(BOUND(?angle_ref),True,False) AS ?is_swing_bus)
  BIND (COALESCE(?island_name, "Unknown") AS ?island)
}
```

# connectivity_nodes.sparql

## Question
Which active connectivity nodes exist in the network, along with their container (substation or line), voltage level, bidding zone, and related identifiers?

## TLDR;
This query retrieves all active connectivity nodes and details about their associated container (either a substation or a line), including voltage level, bidding zone, container name, and IDs.

## Explanation
The query identifies **active connectivity nodes** in the CIM model and collects metadata about their context within the network.

1. **Active Connectivity Nodes**
    - The inner subquery checks if each connectivity node is linked to any conducting equipment with `SN:Equipment.networkAnalysisEnable` set to `True` (supports both typed and string `"true"` values).
    - Only nodes with at least one such active link (`?num_active > 0`) are included.

2. **Connectivity Node Container**
    - Every connectivity node belongs to a `ConnectivityNodeContainer`, which can be either:
        - A **Substation** (via a VoltageLevel)
        - A **Line** (directly)

3. **Substation branch (first block)**
    - For substations:
        - Retrieves the **BaseVoltage** and its nominal voltage (`?un`) and `mRID`.
        - Retrieves substation metadata: `mRID`, `name`, and the geographical region (`?area`).
        - Attempts to find the **bidding zone**:
            - First tries to get it directly from the substation's `MarketDeliveryPoint`.
            - If none exists, runs another subquery to find it from *nearby substations* connected via conducting equipment.
        - Assigns container type `"Substation"`.

4. **Line branch (second block)**
    - For lines:
        - Retrieves line metadata: name, `mRID`, and `area`.
        - Since lines have no direct `BaseVoltage`, it searches for voltage via connected equipment and picks the **highest nominal voltage** found (by ordering in descending numeric value and limiting to 1).
        - Assigns container type `"Line"`.

5. **Common output fields**
    - `?mrid`: Connectivity node ID
    - `?container`: ID of the containing substation or line
    - `?container_name`: Name of the container
    - `?un`: Nominal voltage (kV)
    - `?base_voltage_mrid`: Voltage level ID
    - `?bidzone`: Bidding zone EIC code
    - `?container_type`: Either `"Substation"` or `"Line"`

6. **Filtering**
    - The `FILTER REGEX(?area,'.*')` ensures that `?area` is bound, effectively requiring a geographical area to be associated with the node.

Overall, this query is useful for network analysis and market integration, as it links the physical network topology (connectivity nodes) with market and voltage information.


## SPARQL

```sparql
# Name: Connectivity nodes
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX entsoeSecretariat: <http://entsoe.eu/Secretariat/ProfileExtension/1#>
SELECT ?mrid (?container_mrid AS ?container) ?container_name ?un ?base_voltage_mrid ?bidzone ?container_type WHERE {
  ?con_node cim:ConnectivityNode.ConnectivityNodeContainer ?con_node_container ;
            cim:IdentifiedObject.mRID ?mrid .
  {
    SELECT ?con_node (COUNT(*) AS ?num_active) {
      # Support both typed and not typed networkAnalysisEnable flag
      VALUES ?true { True "true" }
      ?con_node ^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment/SN:Equipment.networkAnalysisEnable ?true
    }
    GROUP BY ?con_node
  }
  FILTER (?num_active > 0)
  # Extract properties from the connectivity node container associated with each topoligical node
  {
    ?con_node_container cim:VoltageLevel.BaseVoltage ?base_voltage ;
                        cim:VoltageLevel.Substation ?_substation .
    ?base_voltage cim:BaseVoltage.nominalVoltage ?un ;
                  cim:IdentifiedObject.mRID ?base_voltage_mrid .
    # Extract information about the substation associated with the connectivity node container
    ?_substation cim:IdentifiedObject.mRID ?container_mrid ;
                 cim:IdentifiedObject.name ?container_name ;
                 cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
    # Extract the bidzone of each substation if it exists
    OPTIONAL {
      ?_substation SN:Substation.MarketDeliveryPoint/SN:MarketDeliveryPoint.BiddingArea/entsoeSecretariat:IdentifiedObject.energyIdentCodeEIC ?direct_bidzone
    } .
    {
      FILTER (!BOUND(?bidzone))
      # When an EIC code does not exist, look for an EIC code in neighbouring nodes
      {
        SELECT (MAX(?related_bidzone) AS ?nearby_bidzone) WHERE {
          # Collect bidzones from substations connected to the current substation via a ConductingEquipment
          ?con_node ^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment/^cim:Terminal.ConductingEquipment/cim:Terminal.ConnectivityNode/cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation/SN:Substation.MarketDeliveryPoint/SN:MarketDeliveryPoint.BiddingArea/entsoeSecretariat:IdentifiedObject.energyIdentCodeEIC ?related_bidzone .
        }
      }
    }
    BIND ("Substation" AS ?container_type)
    BIND (COALESCE(?direct_bidzone, ?nearby_bidzone) AS ?bidzone)
  }
  UNION {
    ?con_node_container cim:Line.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area ;
                        cim:IdentifiedObject.name ?container_name ;
                        cim:IdentifiedObject.mRID ?container_mrid
    # Extract voltage levels connectivity nodes related via a conducting equipment (cim:Line has no cim:VoltageLeve.BaseVoltage)
    {
      SELECT ?base_voltage_mrid ?un {
        ?con_node ^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment/^cim:Terminal.ConductingEquipment/cim:Terminal.ConnectivityNode/cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.BaseVoltage ?base_voltage .
        ?base_voltage cim:IdentifiedObject.mRID ?base_voltage_mrid ;
                      cim:BaseVoltage.nominalVoltage ?un
      }
      ORDER BY DESC(xsd:double(STR(?un)))
      LIMIT 1
    }
    BIND ("Line" AS ?container_type)
  }
  FILTER REGEX(?area,'.*')
}
```

# converter_hvdc_bidzones.sparql

## Question
For each HVDC converter, which two bidding zones (market codes) are connected by the DC line that starts at the converter’s associated market delivery point?

## TLDR;
Find each converter’s pole, get its substation’s market delivery point and bidding zone (bidzone_1), then follow the DC line that departs from that delivery point to the opposite end’s bidding zone (bidzone_2), and return pairs where the zones differ.

## Explanation
This query maps HVDC converters to the pair of bidding zones they bridge, using Statnett (SN) and Alstom (ALG) CIM extensions alongside the CIM core namespace (`cim`).

**1) Namespaces**
- `cim:` — core IEC CIM (e.g., `IdentifiedObject`, `Equipment`, `EquipmentContainer`).
- `SN:` — Statnett CIM extension (e.g., `Substation.MarketDeliveryPoint`, `BiddingArea.marketCode`, `Line.FromMarketDeliveryPoint`).
- `ALG:` — Alstom CIM extension for DC converters (e.g., `DCConverter.DCPole`, `VoltageSourceConverter.DCPole`).

**2) Selecting converters and their poles**
```sparql
?converter ALG:DCConverter.DCPole | ALG:VoltageSourceConverter.DCPole ?pole ;
           cim:IdentifiedObject.mRID ?mrid .
````

* Uses a **property path union** (`|`) to cover two model variants: classical DC converters and voltage‑source converters, both linking a converter to its `?pole`.
* Retrieves the converter’s external identifier `?mrid`.

**3) From the pole to its market delivery point and bidding zone**

```sparql
?pole cim:Equipment.EquipmentContainer/SN:Substation.MarketDeliveryPoint ?delivery_point .
?delivery_point SN:MarketDeliveryPoint.BiddingArea/SN:BiddingArea.marketCode ?bidzone_1 .
```

* Uses a **chained property path** (`/`) to traverse:

    * `cim:Equipment.EquipmentContainer` → the container (typically a **Substation**) that holds the pole.
    * `SN:Substation.MarketDeliveryPoint` → the substation’s **MarketDeliveryPoint** (`?delivery_point`).
* From that delivery point, it reaches its **BiddingArea** and extracts the **market code** as `?bidzone_1`.

**4) Following the outgoing line to the opposite bidding zone**

```sparql
?line SN:Line.FromMarketDeliveryPoint ?delivery_point ;
      SN:Line.ToMarketDeliveryPoint/SN:MarketDeliveryPoint.BiddingArea/SN:BiddingArea.marketCode ?bidzone_2
```

* Finds a **Line** where the **FromMarketDeliveryPoint** equals the converter’s `?delivery_point`.
* Traverses the **ToMarketDeliveryPoint** end to its **BiddingArea** and captures that end’s **market code** as `?bidzone_2`.

**5) Ensuring cross-zone connections and uniqueness**

```sparql
FILTER (?bidzone_1 != ?bidzone_2)
```

* Keeps only inter‑zone connections (i.e., the two ends are in different bidding zones).
* `SELECT DISTINCT` removes duplicates that could arise from multiple modelling paths, multiple poles per converter, or multiple lines starting from the same delivery point.

**6) Output**

```sparql
SELECT DISTINCT ?mrid ?bidzone_1 ?bidzone_2
```

* Returns the converter’s identifier and the pair of market codes representing the two bidding zones bridged by the line originating at that converter’s market delivery point.

**Notes & assumptions**

* The pole’s `EquipmentContainer` is a Substation that has exactly one `SN:Substation.MarketDeliveryPoint`; if several exist, `DISTINCT` will deduplicate results.
* Directionality is taken from `SN:Line.FromMarketDeliveryPoint` → `SN:Line.ToMarketDeliveryPoint`. If the dataset also models the reverse direction or multiple lines per delivery point, you may see multiple `?bidzone_2` values (still deduplicated).
* The union on ALG properties makes the query resilient to different converter modelling styles (LCC vs VSC).

## SPARQL

```sparql
# Name: Converter HVDC bidzones
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX ALG: <http://www.alstom.com/grid/CIM-schema-cim15-extension#>
SELECT DISTINCT ?mrid ?bidzone_1 ?bidzone_2 WHERE {
  ?converter ALG:DCConverter.DCPole | ALG:VoltageSourceConverter.DCPole ?pole ;
             cim:IdentifiedObject.mRID ?mrid .
  ?pole cim:Equipment.EquipmentContainer/SN:Substation.MarketDeliveryPoint ?delivery_point .
  ?delivery_point SN:MarketDeliveryPoint.BiddingArea/SN:BiddingArea.marketCode ?bidzone_1 .
  # Extract the destination point from the line that has one end matching bidzone_1
  ?line SN:Line.FromMarketDeliveryPoint ?delivery_point ;
        SN:Line.ToMarketDeliveryPoint/SN:MarketDeliveryPoint.BiddingArea/SN:BiddingArea.marketCode ?bidzone_2
  FILTER (?bidzone_1 != ?bidzone_2)
}
```

# converters.sparql

## Question
Which converters exist in the system, along with their key electrical parameters, connectivity details, substation associations, control factors, and loss characteristics?

## TLDR;
This SPARQL query retrieves detailed information about all converters in the network, including identifiers, names, alias names, power values (P, Q), substation details, status, connectivity nodes, controllers and participation factors, pole and converter losses, and voltage ratings.

## Explanation
The query is structured to gather comprehensive converter-related data by combining multiple nested queries, optional patterns, and bindings. Here’s how it works step-by-step:

1. **Repository Setup**  
   It starts by locating the relevant CIM equipment repository via:
   ```sparql
   ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
    ```

Then it uses a `SERVICE` call to query that repository for the actual converter data.

2. **Core Converter Details**
   Inside the service, it identifies converters by matching:

    * `cim:IdentifiedObject.mRID` → unique ID (`?mrid`)
    * `cim:IdentifiedObject.name` → human-readable name (`?name`)
    * Associated poles via either `ALG:VoltageSourceConverter.DCPole` or `ALG:DCConverter.DCPole`.

3. **Controller & Participation Factor**
   It fetches the pole’s controller mRID and calculates the average participation factor:

   ```sparql
   MAX(xsd:float(STR(?controller_factor))) / COUNT(*) AS ?controller_factor
   ```

   grouped per pole.

4. **Alias Name (Optional)**
   If available, `cim:IdentifiedObject.aliasName` is retrieved.

5. **Terminal & Connectivity**
   It finds the converter’s terminal with `sequenceNumber = 1` and traces its connectivity node:

    * Node mRID (`?connectivity_node`)
    * Container → VoltageLevel → Substation → Region (`?substation_mrid`, `?un` voltage level, `?area` region name).

6. **Optional Network Analysis Enable Flag**
   From `SN:Equipment.networkAnalysisEnable`, defaults to `True` if missing.

7. **Loss Parameters (Optional)**
   Retrieves converter loss coefficients (`loss0`, `loss1`, `loss2`) and DC nominal voltage (`vdcn`) from poles, defaulting to 0.0 when absent.

8. **Filtering**
   Only converters with `analysis_enabled = True` are kept.

9. **Active & Reactive Power**
   Retrieves `cim:ACDCConverter.p` (active power) and `cim:ACDCConverter.q` (reactive power).

10. **Pole Loss & Status**
    Optional `poleLossP` is retrieved.
    Status is determined by coalescing `SvStatus.inService` with terminal connection status.

11. **Final Output Variables**
    Returns:

    * IDs: `mrid`, `substation_mrid`, `connectivity_node`, `controller`
    * Names: `name`, `alias`
    * Electrical: `p`, `q`, `un`, `vdcn`
    * Losses: `pole_loss`, `loss0`, `loss1`, `loss2`
    * Control: `controller_factor`
    * Status: `status`

## SPARQL

```sparql
# Name: Converters
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX ALG: <http://www.alstom.com/grid/CIM-schema-cim15-extension#>
SELECT ?mrid ?name ?alias ?p ?q ?substation_mrid ?status ?connectivity_node ?controller ?controller_factor ?pole_loss ?loss0 ?loss1 ?loss2 ?vdcn ?un WHERE {
  {
    SELECT * WHERE {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        # Extract mrid, name, substation and optionally aliasName of the converter
        ?converter cim:IdentifiedObject.mRID ?mrid ;
                   cim:IdentifiedObject.name ?name ;
                   ALG:VoltageSourceConverter.DCPole | ALG:DCConverter.DCPole ?pole .
        ?pole ALG:DCPole.DCController/cim:IdentifiedObject.mRID ?controller .
        {
          SELECT ?pole (MAX(xsd:float(STR(?controller_factor))) / COUNT(*) AS ?controller_factor) {
            ?converter ALG:VoltageSourceConverter.DCPole | ALG:DCConverter.DCPole ?pole .
            ?pole ALG:DCPole.participationFactor ?controller_factor .
          }
          GROUP BY ?pole
        }
        OPTIONAL {
          ?converter cim:IdentifiedObject.aliasName ?alias .
        }
        # Extract properties for the terminals for the converter
        ?terminal cim:Terminal.ConductingEquipment ?converter ;
                  cim:Terminal.ConnectivityNode ?con_node ;
                  cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber 1 .
        ?con_node cim:IdentifiedObject.mRID ?connectivity_node ;
                  cim:ConnectivityNode.ConnectivityNodeContainer ?con_node_container .
        ?con_node_container cim:VoltageLevel.Substation ?substation ;
                            cim:VoltageLevel.BaseVoltage/cim:BaseVoltage.nominalVoltage ?un .
        ?substation cim:IdentifiedObject.mRID ?substation_mrid ;
                    cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
        OPTIONAL {
          ?converter SN:Equipment.networkAnalysisEnable ?_analysis_enabled .
        }
        OPTIONAL {
          ?converter ALG:VoltageSourceConverter.loss0 ?_loss0 ;
                     ALG:VoltageSourceConverter.loss1 ?_loss1 ;
                     ALG:VoltageSourceConverter.loss2 ?_loss2 .
          ?pole cim:ConductingEquipment.BaseVoltage/cim:BaseVoltage.nominalVoltage ?_vdcn ;
        }
        BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)
        BIND (COALESCE(?_loss0, 0.0) AS ?loss0)
        BIND (COALESCE(?_loss1, 0.0) AS ?loss1)
        BIND (COALESCE(?_loss2, 0.0) AS ?loss2)
        BIND (COALESCE(?_vdcn, 0.0) AS ?vdcn)
        FILTER (?analysis_enabled)
      }
    }
  }
  # Extract active and reactive power for the converter
  ?converter cim:ACDCConverter.p ?p ;
             cim:ACDCConverter.q ?q .
  OPTIONAL {
    ?converter cim:ACDCConverter.poleLossP ?_pole_loss .
  }
  OPTIONAL {
    ?converter ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service .
  }
  # Extract connected and optionally the mrid for the topological node associated with the terminal
  ?terminal cim:ACDCTerminal.connected ?connected .
  BIND (COALESCE(?in_service, ?connected) AS ?status)
  BIND (COALESCE(?_pole_loss, 0.0) AS ?pole_loss)
}
```

# coordinates.sparql

## Question
For each substation and AC line segment, what are the (x, y) coordinates of their position points, which EPSG code are those coordinates in, and what is the resource’s mRID and RDF type?

## TLDR;
Returns every `PositionPoint` (x/y) tied to a `Location` that belongs to either a `cim:Substation` or a `cim:ACLineSegment`, along with the resource mRID, the parsed EPSG code from the coordinate system URN, and the string form of the resource’s RDF class.

## Explanation
- **Core pattern (position points):**
  ```sparql
  ?s cim:PositionPoint.Location ?location ;
     cim:PositionPoint.sequenceNumber ?nr ;
     cim:PositionPoint.xPosition ?x ;
     cim:PositionPoint.yPosition ?y .
  ```

This finds each `cim:PositionPoint` (`?s`) with its parent `?location`, its ordinal `?nr`, and its coordinates `?x`/`?y`.

* **From location to the owning resource(s):**

  ```sparql
  ?location cim:Location.PowerSystemResources ?resource .
  VALUES ?resource_type { cim:Substation cim:ACLineSegment }
  ?resource a ?resource_type ;
            cim:IdentifiedObject.mRID ?mrid .
  ```

  Each `Location` may be shared by multiple resources. The `VALUES` clause restricts results to resources whose RDF type is either `cim:Substation` or `cim:ACLineSegment`. For the chosen resource, the query retrieves its `mRID`.

* **Coordinate reference system → EPSG:**

  ```sparql
  ?location cim:Location.CoordinateSystem/cim:CoordinateSystem.crsUrn ?co .
  BIND (STRAFTER(?co,'EPSG::') AS ?epsg)
  ```

  The path `cim:Location.CoordinateSystem/cim:CoordinateSystem.crsUrn` gets a CRS URN like `urn:ogc:def:crs:EPSG::4326`. `STRAFTER` extracts the EPSG code (`"4326"`) as `?epsg`.

* **Readable RDF type column:**

  ```sparql
  (STR(?resource_type) AS ?rdf_type)
  ```

  Converts the class IRI (`cim:Substation` or `cim:ACLineSegment`) to its lexical string (typically the full IRI) for display.

* **Intended sequencing:**

  ```sparql
  BIND (CONCAT(STR(?mrid), STR(?nr)) AS ?sequence)
  ORDER BY (?sequece)
  ```

  The query appears to create a sort key combining the resource `mRID` with the position point’s sequence number, so points for the same resource sort by `?nr`.
  **However, there are two issues:**

    1. **Typo in ORDER BY** — it uses `?sequece` instead of `?sequence`, so ordering won’t apply.
    2. **`?sequence` not selected** — it’s only used for ordering; that’s fine, but if you want to inspect it you’d need to add it to `SELECT`.

  **Better approach:** sort by the actual variables without concatenation:

  ```sparql
  ORDER BY ?mrid xsd:integer(?nr)
  ```

  (Cast `?nr` if it’s a string to ensure numeric ordering.)

* **What the result rows look like:**
  Each row corresponds to one `PositionPoint` of a qualifying resource and contains:

    * `?mrid` — the mRID of the `Substation` or `ACLineSegment`
    * `?x`, `?y` — the point’s coordinates
    * `?epsg` — EPSG code parsed from the CRS URN
    * `?rdf_type` — string form of the resource’s RDF class

**Quick fixed version (minimal changes):**

```sparql
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid ?x ?y ?epsg (STR(?resource_type) AS ?rdf_type) WHERE {
  ?s cim:PositionPoint.Location ?location ;
     cim:PositionPoint.sequenceNumber ?nr ;
     cim:PositionPoint.xPosition ?x ;
     cim:PositionPoint.yPosition ?y .
  ?location cim:Location.PowerSystemResources ?resource ;
            cim:Location.CoordinateSystem/cim:CoordinateSystem.crsUrn ?co .
  VALUES ?resource_type { cim:Substation cim:ACLineSegment }
  ?resource a ?resource_type ;
            cim:IdentifiedObject.mRID ?mrid .
  BIND (STRAFTER(?co,'EPSG::') AS ?epsg)
}
ORDER BY ?mrid xsd:integer(?nr)
```

This preserves the intent, avoids the typo, and ensures a stable, numeric ordering of points per resource.

## SPARQL

```sparql
# Name: Coordinates
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid ?x ?y ?epsg (STR(?resource_type) AS ?rdf_type) WHERE {
  ?s cim:PositionPoint.Location ?location ;
     cim:PositionPoint.sequenceNumber ?nr ;
     cim:PositionPoint.xPosition ?x ;
     cim:PositionPoint.yPosition ?y .
  ?location cim:Location.PowerSystemResources ?resource ;
            cim:Location.CoordinateSystem/cim:CoordinateSystem.crsUrn ?co .
  VALUES ?resource_type { cim:Substation cim:ACLineSegment }
  ?resource a ?resource_type ;
            cim:IdentifiedObject.mRID ?mrid .
  BIND (STRAFTER(?co,'EPSG::') AS ?epsg)
  BIND (CONCAT(STR(?mrid), STR(?nr)) AS ?sequence)
}
ORDER BY (?sequece)
```

# dc_active_power_flow.sparql

## SPARQL

```sparql
# Name: DC Active Power Flow
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?mrid ?p ?direction WHERE {
  ?terminal ^cim:SvPowerFlow.Terminal/cim:SvPowerFlow.p ?p .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    {
      {
        # Declare components we are interested in
        VALUES ?rdf_type { cim:ACLineSegment cim:SeriesCompensator } .
        ?component a ?rdf_type ;
                   cim:Equipment.EquipmentContainer/(cim:Line.Region | cim:VoltageLevel.Substation/cim:Substation.Region) ?region .
        # Extract properties for the terminal associated with the component
        ?terminal cim:Terminal.ConductingEquipment ?component ;
                  cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber ?nr .
      }
      UNION {
        # Extract the region for the transformer
        ?p_transformer cim:Equipment.EquipmentContainer/cim:Substation.Region ?region .
        # For each power transformer extract all windngs and terminal
        ?component cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
                   cim:TransformerEnd.Terminal ?terminal .
        BIND (1 AS ?nr)
      }
    } .
    ?region cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?regionName .
    # Extract the mRID for the component
    ?component cim:IdentifiedObject.mRID ?mrid .
    FILTER (REGEX(?regionName,'${region}'))
    BIND (IF(?nr = 1,1,-1) AS ?direction)
  }
}
```

# disconnected.sparql

## SPARQL

```sparql
# Name: Disconnected
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid WHERE {
  {
    ?mrid a cim:Disconnector ;
          cim:Switch.open True .
  }
  UNION {
    ?mrid a cim:Terminal ;
          cim:Terminal.connected | cim:ACDCTerminal.connected False .
  }
}
```

# exchange.sparql

## SPARQL

```sparql
# Name: Exchange
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?name ?node ?mrid ?status ?p ?market_code WHERE {
  ?terminal1 ^cim:SvPowerFlow.Terminal/cim:SvPowerFlow.p ?p ;
             cim:ACDCTerminal.connected ?connected_1 .
  ?terminal2 cim:ACDCTerminal.connected ?connected_2 .
  {
    ?con_node cim:ConnectivityNode.TopologicalNode ?topological_node .
  }
  UNION {
    FILTER NOT EXISTS {
      ?con_node cim:ConnectivityNode.TopologicalNode ?topological_node
    }
    ?terminal1 cim:Terminal.TopologicalNode ?topological_node .
  }
  ?topological_node cim:IdentifiedObject.mRID ?node .
  # Extract a connection flag that is composed of the inService flag for all conducting equipment connected
  # to an acline.
  OPTIONAL {
    ?acline ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service
  } .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    # Extract name and mrid for aclines
    ?acline a cim:ACLineSegment ;
            cim:IdentifiedObject.name ?name ;
            cim:IdentifiedObject.mRID ?mrid .
    FILTER (!REGEX(?name,'HVDC')) .
    OPTIONAL {
      ?acline cim:Equipment.EquipmentContainer/SN:Line.marketCode ?market_code .
    }
    # Extract properties for the terminal at sequenceNumber 1 for the acline
    ?terminal1 cim:Terminal.ConductingEquipment ?acline ;
               cim:ACDCTerminal.sequenceNumber 1 ;
               cim:Terminal.ConnectivityNode ?con_node .
    # Extract from the connectivity node of terminal1
    ?con_node cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area_1 .
    # Extract propertoes for the terminal at squenceNumber 2 for the acline
    ?terminal2 cim:Terminal.ConductingEquipment ?acline ;
               cim:ACDCTerminal.sequenceNumber 2 ;
               cim:Terminal.ConnectivityNode/cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area_2 .
    # When a region is provided: only keep results that satisfy either
    # 1) area_1 = region and area_2 != region
    # 2) area_2 = region and area_1 != region
    FILTER ((REGEX(?area_1,'${region}') && !REGEX(?area_2,'${region}')) || (REGEX(?area_1,'${region}') && !REGEX(?area_2,'${region}')))
    OPTIONAL {
      ?acline SN:Equipment.networkAnalysisEnable ?_analysis_enabled .
    }
  }
  BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)
  FILTER (?analysis_enabled)
  # Assign an overall status. The status is derived from the first existing entry of
  # 1) The computed in_service flag for each acline
  # 2) The connected status for the terminals. If one of the terminals is off, the status is False
  BIND (COALESCE(?in_service, ?connected_1 && ?connected_2) AS ?status)
}
```

# full_model.sparql

## SPARQL

```sparql
# Name: Full model
PREFIX md: <http://iec.ch/TC57/61970-552/ModelDescription/1#>
SELECT ?model ?time ?profile ?version ?description WHERE {
  {
    ?model md:Model.profile ?profile ;
           md:Model.scenarioTime ?time ;
           md:Model.version ?version ;
           md:Model.description ?description .
    {
      SELECT ?model (MIN(?dependency_exists) AS ?all_dependencies_exist) {
        ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
        ?model md:Model.DependentOn ?depend_on .
        # Extract created time from both tp/sv/ssh profile and eq.
        OPTIONAL {
          {
            ?depend_on md:Model.created ?created
          }
          UNION {
            SERVICE ?eq_repo {
              ?depend_on md:Model.created ?created
            }
          }
        }
        BIND (BOUND(?created) AS ?dependency_exists)
      }
      GROUP BY ?model
    }
    FILTER (?all_dependencies_exist)
  }
  UNION {
    ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
    SERVICE ?eq_repo {
      ?model md:Model.description ?description ;
             md:Model.created ?time .
      OPTIONAL {
        ?model md:Model.profile ?nullable_profile
      }
      OPTIONAL {
        ?model md:Model.version ?nullable_version
      }
      BIND (COALESCE(?nullable_profile, "http://entsoe.eu/CIM/EquipmentCore/3/1") AS ?profile)
      BIND (COALESCE(?nullable_version, "") AS ?version)
    }
  }
}
```

# gen_unit_and_sync_machine_mapping.sparql

## SPARQL

```sparql
# Name: GeneratingUnit mrid to physical equipment mrid
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?gen_unit_mrid ?sync_machine_mrid WHERE {
  ?s cim:SynchronousMachine.GeneratingUnit/cim:IdentifiedObject.mRID ?gen_unit_mrid ;
     cim:IdentifiedObject.mRID ?sync_machine_mrid
}
```

# hvdc.sparql

## SPARQL

```sparql
# Name: HVDC
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX ALG: <http://www.alstom.com/grid/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?converter_mrid_1 ?converter_mrid_2 (GROUP_CONCAT(?name; SEPARATOR="--") AS ?name) (SUM(xsd:float(STR(?r))) AS ?r) WHERE {
  ?converter_1 a ALG:VoltageSourceConverter ;
               cim:IdentifiedObject.mRID ?converter_mrid_1 .
  ?converter_2 a ALG:VoltageSourceConverter ;
               cim:IdentifiedObject.mRID ?converter_mrid_2 .
  ?t_1 cim:Terminal.ConnectivityNode/^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment ?converter_1 ;
       cim:Terminal.ConductingEquipment ?line ;
       cim:ACDCTerminal.sequenceNumber 1 .
  ?t_2 cim:Terminal.ConnectivityNode/^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment ?converter_2 ;
       cim:Terminal.ConductingEquipment ?line ;
       cim:ACDCTerminal.sequenceNumber 2 .
  ?line a ALG:DCLineSegment ;
        ALG:DCLineSegment.dcSegmentResistance ?r ;
        cim:IdentifiedObject.name ?name .
}
GROUP BY ?converter_mrid_1 ?converter_mrid_2
HAVING (COUNT(*) > 1)
```

# loads.sparql

## SPARQL

```sparql
# Name: Loads
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?name ?substation_mrid ?status ?p ?q ?station_group ?connectivity_node WHERE {
  {
    # Appears to be significantly faster to run the query if the EQ part is executed within its own sub-query
    SELECT * WHERE {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        # Extract mRID, name and substation for each load
        VALUES ?load_type { cim:ConformLoad cim:NonConformLoad cim:EnergyConsumer }
        ?load a ?load_type ;
              cim:IdentifiedObject.mRID ?mrid ;
              cim:IdentifiedObject.name ?name ;
              cim:Equipment.EquipmentContainer/cim:VoltageLevel.Substation ?substation .
        # Extract area and mRID (referred to as 'station') for the substation of each load
        ?substation cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area ;
                    cim:IdentifiedObject.mRID ?substation_mrid .
        FILTER REGEX(?area,'${region}')
        OPTIONAL {
          ?load cim:NonConformLoad.LoadGroup/SN:NonConformLoadGroup.ScheduleResource/SN:ScheduleResource.marketCode ?station_group
        } .
        OPTIONAL {
          ?load SN:Equipment.networkAnalysisEnable ?_network_analysis
        } .
        BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
        FILTER (?network_analysis)
        # Extract mRID and connectivity node for each terminal associated with a load
        ?terminal cim:Terminal.ConductingEquipment ?load ;
                  cim:Terminal.ConnectivityNode ?con_node .
        ?con_node cim:IdentifiedObject.mRID ?connectivity_node .
      } .
    }
  }
  # Extrcact connected flag and optionally the mRID of the topological node associated with the terminal
  ?terminal cim:ACDCTerminal.connected ?connected .
  # Optionally extract in_service flag and active and reactive energy consumption for each load
  OPTIONAL {
    ?load ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service
  } .
  ?sv_power_flow cim:SvPowerFlow.Terminal ?terminal ;
                 cim:SvPowerFlow.p ?p ;
                 cim:SvPowerFlow.q ?q .
  # Assign status flag for load. The status flag is set to the first existing of
  # 1) in_service flag
  # 2) connected flag the terminal
  BIND (COALESCE(?in_service, ?connected) AS ?status)
}
```

# market_dates.sparql

## SPARQL

```sparql
# Name: Market dates
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?name ?activation_date WHERE {
  ?_set a SN:MarketDefinitionSet ;
        cim:IdentifiedObject.mRID ?mrid ;
        cim:IdentifiedObject.name ?name ;
        SN:MarketDefinitionSet.activationDate ?activation_date
}
```

# phase_tap_changer.sparql

## SPARQL

```sparql
# Name: Phase tap changer
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid ?phase_shift_increment ?enabled ?neutral_step ?high_step ?low_step ?mode ?target_value ?monitored_winding WHERE {
  ?tap_changer cim:TapChanger.controlEnabled ?enabled_1 .
  ?tap_changer_control cim:RegulatingControl.enabled ?enabled_2 ;
                       cim:RegulatingControl.targetValue ?target_value .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?tap_changer cim:PhaseTapChangerLinear.stepPhaseShiftIncrement ?phase_shift_increment ;
                 cim:TapChanger.TapChangerControl ?tap_changer_control ;
                 cim:TapChanger.neutralStep ?neutral_step ;
                 cim:TapChanger.highStep ?high_step ;
                 cim:TapChanger.lowStep ?low_step ;
                 ^cim:TransformerEnd.PhaseTapChanger ?winding .
    ?winding cim:IdentifiedObject.mRID ?mrid .
    ?tap_changer_control cim:RegulatingControl.mode ?control_mode ;
                         cim:RegulatingControl.Terminal/^cim:TransformerEnd.Terminal/cim:IdentifiedObject.mRID ?monitored_winding .
  }
  BIND (replace(STR(?control_mode), STR(cim:), "") AS ?mode)
  BIND (?enabled_1 && ?enabled_2 AS ?enabled)
}
```

# power_flow.sparql

## SPARQL

```sparql
# Name: Power flow
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid ?p ?q ?in_service WHERE {
  ?_s a cim:SvPowerFlow ;
      cim:SvPowerFlow.Terminal ?terminal ;
      cim:SvPowerFlow.p ?p ;
      cim:SvPowerFlow.q ?q .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?terminal cim:IdentifiedObject.mRID ?mrid .
  }
  OPTIONAL {
    ?terminal cim:Terminal.ConductingEquipment/^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?_in_service
  }
  BIND (COALESCE(?_in_service, True) AS ?in_service)
}
```

# ras_equipment.sparql

## SPARQL

```sparql
# Name: RAS Equipment
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX alg: <http://www.alstom.com/grid/CIM-schema-cim15-extension#>
SELECT ?mrid ?equipment_mrid ?name WHERE {
  ?rpact (alg:ProtectiveActionEquipment.Equipment | alg:ProtectiveActionAdjustmentAC.ConductingEquipment | alg:ProtectiveActionAdjustmentDCController.DCController)/cim:IdentifiedObject.mRID ?equipment_mrid ;
         cim:IdentifiedObject.mRID ?mrid ;
         cim:IdentifiedObject.name ?name .
}
```

# regions.sparql

## SPARQL

```sparql
# Name: Regions
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?region ?short_name ?name ?alias_name ?region_name WHERE {
  ?subGeoRegion a cim:SubGeographicalRegion ;
                cim:IdentifiedObject.mRID ?mrid ;
                cim:IdentifiedObject.name ?name ;
                cim:SubGeographicalRegion.Region ?subgeoreg .
  OPTIONAL {
    ?subGeoRegion SN:IdentifiedObject.shortName ?short_name
  } .
  OPTIONAL {
    ?subGeoRegion cim:IdentifiedObject.aliasName ?alias_name
  } .
  ?subgeoreg cim:IdentifiedObject.name ?region .
  OPTIONAL {
    ?subgeoreg cim:IdentifiedObject.aliasName ?region_name
  }
}
```

# series_compensators.sparql

## SPARQL

```sparql
# Name: Series compensators
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT (MAX(?mrid) AS ?mrid) (MAX(?name) AS ?name) (IF(xsd:double(MAX(?p_1)) < xsd:double(MAX(?p_2)),xsd:double(MAX(?p_1)) + xsd:double(MAX(?p_2)),xsd:double(0.0)) AS ?ploss_1) (IF(xsd:double(MAX(?p_1)) > xsd:double(MAX(?p_2)),xsd:double(MAX(?p_1)) + xsd:double(MAX(?p_2)),xsd:double(0.0)) AS ?ploss_2) (MAX(?r) AS ?r) (MAX(?rate) AS ?rate) (COALESCE(MAX(?in_service), MAX(?connected_1) && MAX(?connected_2)) AS ?status) (MAX(?un) AS ?un) (MAX(?x) AS ?x) (MAX(?connectivity_node_1) AS ?connectivity_node_1) (MAX(?connectivity_node_2) AS ?connectivity_node_2) WHERE {
  # Assume π equivalent with at least r,x and b shunt.
  # Extract properties for series compensator
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?compensator cim:SeriesCompensator.r ?r ;
                 cim:SeriesCompensator.x ?x ;
                 cim:IdentifiedObject.mRID ?mrid ;
                 cim:IdentifiedObject.name ?name ;
                 cim:ConductingEquipment.BaseVoltage/cim:BaseVoltage.nominalVoltage ?un ;
                 ^cim:Terminal.ConductingEquipment ?terminal .
    # Extract terminal properties
    ?terminal cim:Terminal.ConnectivityNode ?con_node ;
              cim:ACDCTerminal.sequenceNumber ?nr .
    ?con_node cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.Substation ?substation ;
              cim:IdentifiedObject.mRID ?connectivity_node .
    ?substation cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
    OPTIONAL {
      ?compensator SN:Equipment.networkAnalysisEnable ?network_analysis
    }
    FILTER (REGEX(?area,'${region}'))
    # Optionally extract current limits
    OPTIONAL {
      ?_lim cim:OperationalLimit.OperationalLimitSet/cim:OperationalLimitSet.Equipment ?compensator ;
            a cim:CurrentLimit ;
            cim:IdentifiedObject.name '${rate}' ;
            cim:CurrentLimit.value ?_rate .
      # Convert rate from current to power using √3 * U [kV] * I [A] / 1000.0 [MVA]
      BIND (1.7320508075688772 * xsd:double(xsd:string(?un)) * xsd:double(xsd:string(?_rate)) / 1000.0 AS ?rate)
    } .
  }
  # Optionally extract in_service associated with compensator
  OPTIONAL {
    ?compensator ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service
  } .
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
}
GROUP BY ?compensator
HAVING ((COUNT(*) > 1) && (MAX(?connectivity_node_1) != MAX(?connectivity_node_2)) && COALESCE(MAX(?analysis_enabled), True))
```

# station_group_code_and_names.sparql

## SPARQL

```sparql
# Name: Station group code and names
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?station_group ?name ?alias_name WHERE {
  # SN is not made optional here because then there is no filtering left.
  # TODO: Is ScheduleResource available in a another namespace?
  ?s SN:ScheduleResource.marketCode ?station_group ;
     cim:IdentifiedObject.name ?name ;
  OPTIONAL {
    ?s cim:IdentifiedObject.aliasName ?alias_name
  }
}
```

# station_group_for_power_unit.sparql

## SPARQL

```sparql
# Name: station group for power resource
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?power_system_model_mrid ?market_unit_mrid ?resource_name ?market_code WHERE {
  ?resource SN:ScheduleResource.marketCode ?market_code .
  ?unit ?p ?resource ;
        cim:IdentifiedObject.name ?resource_name ;
        cim:IdentifiedObject.mRID ?market_unit_mrid ;
  VALUES ?physical_model_predicate { cim:SynchronousMachine.GeneratingUnit cim:NonConformLoad.LoadGroup }
  ?physical_object ?physical_model_predicate ?unit ;
                   cim:IdentifiedObject.mRID ?power_system_model_mrid .
}
```

# substation_voltage_level.sparql

## SPARQL

```sparql
# Name: Substation voltage level
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?container ?substation ?v WHERE {
  ?volt_level a cim:VoltageLevel ;
              cim:IdentifiedObject.mRID ?container ;
              cim:VoltageLevel.BaseVoltage/cim:BaseVoltage.nominalVoltage ?v ;
              cim:VoltageLevel.Substation ?_substation .
  {
    SELECT (MAX(?volt) AS ?v) ?_substation WHERE {
      ?volt_level a cim:VoltageLevel ;
                  cim:VoltageLevel.BaseVoltage/cim:BaseVoltage.nominalVoltage ?volt ;
                  cim:VoltageLevel.Substation ?_substation .
    }
    GROUP BY ?_substation
  } .
  ?_substation cim:IdentifiedObject.mRID ?substation
}
```

# sv_branch.sparql

## SPARQL

```sparql
# Name: SV branch
#
# Extract data from both EQ/TP/SV for ACLineSegment used to verify
# results from state estimator where both current and voltage has been
# defined as state variables.
#
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?name ?r ?x ?bch ?gch ?status ?length ?un ?p_1 ?q_1 ?p_2 ?q_2 ?v_1 ?angle_1 ?v_2 ?angle_2 WHERE {
  # Extract key properties for ACLineSegment
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?acline cim:ACLineSegment.r ?r ;
            cim:ACLineSegment.x ?x ;
            cim:ACLineSegment.bch ?bch ;
            cim:ACLineSegment.gch ?gch ;
            cim:IdentifiedObject.mRID ?mrid ;
            cim:IdentifiedObject.name ?name ;
            cim:ConductingEquipment.BaseVoltage/cim:BaseVoltage.nominalVoltage ?un .
    ?terminal_1 a cim:Terminal ;
                cim:Terminal.ConductingEquipment ?acline ;
                cim:Terminal.ConnectivityNode ?con_node_1 ;
                cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber 1 .
    ?terminal_2 a cim:Terminal ;
                cim:Terminal.ConductingEquipment ?acline ;
                cim:Terminal.ConnectivityNode ?con_node_2 ;
                cim:Terminal.sequenceNumber | cim:ACDCTerminal.sequenceNumber 2 .
  }
  # Extract in_service flag for each acline
  ?acline ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service .
  # Extract connectivity node, topological node, voltage ang angle
  ?con_node_1 cim:ConnectivityNode.TopologicalNode ?node_1 .
  OPTIONAL {
    ?_sv_n_1 cim:SvVoltage.TopologicalNode ?node_1 ;
             cim:SvVoltage.v ?v_1 ;
             cim:SvVoltage.angle ?angle_1 .
  }
  # Extract conencted flag and active and reactive power for each terminal
  ?terminal_1 cim:Terminal.connected | cim:ACDCTerminal.connected ?connected_1 .
  OPTIONAL {
    ?_sv_t_1 cim:SvPowerFlow.Terminal ?terminal_1 ;
             cim:SvPowerFlow.p ?p_1 ;
             cim:SvPowerFlow.q ?q_1 .
  } .
  ?con_node_2 cim:ConnectivityNode.TopologicalNode ?node_2 .
  OPTIONAL {
    ?_sv_n_2 cim:SvVoltage.TopologicalNode ?node_2 ;
             cim:SvVoltage.v ?v_2 ;
             cim:SvVoltage.angle ?angle_2 .
  }
  ?terminal_2 cim:Terminal.connected | cim:ACDCTerminal.connected ?connected_2 .
  OPTIONAL {
    ?_sv_t_2 cim:SvPowerFlow.Terminal ?terminal_2 ;
             cim:SvPowerFlow.p ?p_2 ;
             cim:SvPowerFlow.q ?q_2 .
  }
  OPTIONAL {
    ?acline SN:Equipment.networkAnalysisEnable ?_network_analysis
  }
  FILTER (?network_analysis)
  BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
  # Assign status flag for each branch. It is set to the first that exist of
  # 1) in_service flag for each acline
  # 2) Connected flags of the two terminals. Status is set to False if at least one of the terminals are disconnected
  BIND (COALESCE(?in_service, ?connected_1 && ?connected_2) AS ?status) .
}
```

# sv_injection.sparql

## SPARQL

```sparql
# Name: SvInjection
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?node ?p ?q WHERE {
  ?sv_injection cim:SvInjection.TopologicalNode/cim:IdentifiedObject.mRID ?node ;
                cim:SvInjection.pInjection ?p ;
                cim:SvInjection.qInjection ?q .
}
```

# sv_power_deviation.sparql

## SPARQL

```sparql
# Name: Sv power deviation
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?node (SUM(xsd:double(STR(?p))) AS ?sum_terminal_flow) (MAX(xsd:double(STR(?p_inj))) AS ?reported_sv_injection) (GROUP_CONCAT(DISTINCT (?con_node_mrid); SEPARATOR=",") AS ?connectivity_nodes) (GROUP_CONCAT(?terminal_name; SEPARATOR=",") AS ?terminal_names) WHERE {
  {
    SELECT * {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        ?terminal cim:Terminal.ConnectivityNode ?con_node ;
                  cim:Terminal.ConductingEquipment ?equipment ;
                  cim:IdentifiedObject.name ?terminal_name .
        ?con_node cim:IdentifiedObject.mRID ?con_node_mrid
      }
    }
  }
  {
    ?sv_power_flow cim:SvPowerFlow.Terminal ?terminal ;
                   cim:SvPowerFlow.p ?p
  }
  UNION {
    ?equipment cim:ACDCConverter.p ?p
    FILTER NOT EXISTS {
      ?sv_power_flow cim:SvPowerFlow.Terminal ?terminal
    }
  }
  {
    ?con_node cim:ConnectivityNode.TopologicalNode ?tp_node
  }
  UNION {
    FILTER NOT EXISTS {
      ?con_node cim:ConnectivityNode.TopologicalNode ?tp_node
    }
    ?terminal cim:Terminal.TopologicalNode ?tp_node
  }
  ?tp_node cim:IdentifiedObject.mRID ?node ;
           cim:IdentifiedObject.name ?name ;
           ^cim:SvInjection.TopologicalNode/cim:SvInjection.pInjection ?p_inj
}
GROUP BY ?node
```

# switches.sparql

## SPARQL

```sparql
# Name: Switches
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid ?is_open (STRAFTER(STR(?type),"#") AS ?equipment_type) ?connectivity_node_1 ?connectivity_node_2 ?name WHERE {
  {
    SELECT * {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        {
          # Extract the maximum terminal number per switch. This number is used to deduce the second terminal
          # Normally this equals 2, but occasionally it can be one. In that case it means that the switch
          # has only one termainal. A switch with only one terminal can not connect or disconnect anything
          # which is equivalent of setting terminal 2 equal to terminal 1
          SELECT (?internal_switch AS ?switch) (MAX(?nr) AS ?max_terminal_number) {
            ?internal_switch cim:Switch.normalOpen ?_unused_normal_open ;
                             ^cim:Terminal.ConductingEquipment/cim:ACDCTerminal.sequenceNumber ?nr
          }
          GROUP BY ?internal_switch
        }
        VALUES ?type { cim:Breaker cim:Disconnector cim:GroundDisconnector cim:LoadBreakSwitch cim:Recloser cim:MktSwitch cim:Fuse cim:Sectionaliser cim:Cut cim:Jumper }
        ?switch cim:IdentifiedObject.mRID ?mrid ;
                a ?type ;
                cim:Switch.normalOpen ?normal_open ;
                ^cim:Terminal.ConductingEquipment ?terminal1 ;
                ^cim:Terminal.ConductingEquipment ?terminal2 ;
                cim:IdentifiedObject.name ?name .
        ?terminal1 cim:ACDCTerminal.sequenceNumber 1 ;
                   cim:Terminal.ConnectivityNode/cim:IdentifiedObject.mRID ?connectivity_node_1 .
        ?terminal2 cim:ACDCTerminal.sequenceNumber ?max_terminal_number ;
                   cim:Terminal.ConnectivityNode/cim:IdentifiedObject.mRID ?connectivity_node_2 .
      }
    }
  }
  OPTIONAL {
    ?switch cim:Switch.open ?ssh_is_open
  }
  BIND (COALESCE(?ssh_is_open, ?normal_open) AS ?is_open)
}
```

# synchronous_machines.sparql

## SPARQL

```sparql
# Name: Synchronous machines
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?mrid ?name ?market_code ?status ?station_group ?station_group_name ?substation_mrid ?max_p ?min_p ?merit_order ?sn ?p ?q ?connectivity_node ?generator_type ?schedule_resource ?afrr_prequalified WHERE {
  # Extract properties for synchronous machines.
  {
    SELECT * WHERE {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        ?machine a cim:SynchronousMachine ;
                 cim:IdentifiedObject.mRID ?machine_mrid ;
                 cim:IdentifiedObject.name ?name ;
                 cim:RotatingMachine.ratedS ?sn ;
                 ^cim:Terminal.ConductingEquipment ?terminal ;
                 cim:Equipment.EquipmentContainer/cim:VoltageLevel.Substation ?substation .
        # TODO: Seems like cim15 uses SynchronousMachine while cim16 uses RotatingMachine. Will fix this when we have a proper cim16 model
        OPTIONAL {
          VALUES ?gen_type { cim:NuclearGeneratingUnit cim:MktGeneratingUnit cim:HydroGeneratingUnit cim:WindGeneratingUnit cim:ThermalGeneratingUnit cim:SolarGeneratingUnit }
          ?machine cim:SynchronousMachine.GeneratingUnit | cim:RotatingMachine.GeneratingUnit ?nullable_gen_unit .
          ?nullable_gen_unit a ?gen_type
        }
        BIND (COALESCE(?nullable_gen_unit, URI("http://no-gen-unit")) AS ?gen_unit)
        ?terminal cim:Terminal.ConnectivityNode ?con_node .
        ?con_node cim:IdentifiedObject.mRID ?connectivity_node .
        # Extract area and mrid for the substation associated with a sync machine
        ?substation cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area ;
                    cim:IdentifiedObject.mRID ?substation_mrid .
        # Optionally extract min/max operating power for each machin
        OPTIONAL {
          ?gen_unit cim:IdentifiedObject.mRID ?gen_unit_mrid ;
                    cim:GeneratingUnit.minOperatingP ?nullable_minP ;
                    cim:GeneratingUnit.maxOperatingP ?nullable_maxP .
          OPTIONAL {
            ?gen_unit SN:GeneratingUnit.marketCode ?market_code ;
                      SN:GeneratingUnit.groupAllocationWeight ?merit_order ;
                      SN:GeneratingUnit.ScheduleResource ?ScheduleResource .
            ?ScheduleResource SN:ScheduleResource.marketCode ?station_group ;
                              cim:IdentifiedObject.mRID ?schedule_resource ;
                              cim:IdentifiedObject.name ?station_group_name .
          }
        }
        FILTER REGEX(?area,'${region}')
        # Opionally extract non-CIM standard properties generating units
        OPTIONAL {
          ?machine SN:Equipment.networkAnalysisEnable ?_network_analysis
        }
        BIND (IF(BOUND(?gen_type),replace(STR(?gen_type), STR(cim:), ""),"unknown") AS ?generator_type)
        BIND (COALESCE(?gen_unit_mrid, ?machine_mrid) AS ?mrid)
        BIND (EXISTS {
          ?gen_unit SN:GeneratingUnit.ScheduleFRRResource []
        } AS ?afrr_prequalified)
      }
    }
  }
  ?terminal cim:ACDCTerminal.connected ?connected .
  OPTIONAL {
    ?machine ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service
  } .
  ?sv_power_flow cim:SvPowerFlow.Terminal ?terminal ;
                 cim:SvPowerFlow.p ?p ;
                 cim:SvPowerFlow.q ?q .
  BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
  BIND (COALESCE(?in_service, ?connected) AS ?status)
  BIND (COALESCE(?nullable_maxP, IF(xsd:double(STR(?p)) >= 0.0,?p,0.0), 0.0) AS ?max_p)
  BIND (COALESCE(?nullable_minP, IF(xsd:double(STR(?p)) < 0.0,?p,0.0), 0.0) AS ?min_p)
  FILTER (?network_analysis)
}
```

# transformer_branches.sparql

## SPARQL

```sparql
# Name: Transformer branches
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
# Name: Transformer branches
SELECT ?status ?name ?mrid ?un ?r ?x ?b ?g ?rate ?angle ?ratio ?connectivity_node_1 (?node_2 AS ?connectivity_node_2) WHERE {
  {
    SELECT * WHERE {
      ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
      SERVICE ?eq_repo {
        # Use mrid of transformer as dummy node
        ?p_transformer cim:IdentifiedObject.mRID ?node_2 ;
                       cim:Equipment.EquipmentContainer ?Substation .
        ?Substation cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
        FILTER (REGEX(?area,'${region}'))
        # Extract properties for the windings associated with p_transformer
        ?winding cim:TransformerEnd.Terminal ?terminal ;
                 cim:IdentifiedObject.mRID ?mrid ;
                 cim:IdentifiedObject.name ?name ;
                 cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
                 cim:PowerTransformerEnd.ratedU ?ubase ;
                 cim:PowerTransformerEnd.r ?r ;
                 cim:PowerTransformerEnd.x ?x ;
                 cim:PowerTransformerEnd.b ?b ;
                 cim:PowerTransformerEnd.g ?g .
        OPTIONAL {
          ?winding cim:PowerTransformerEnd.phaseAngleClock ?aclock .
        }
        BIND (COALESCE(?aclock, 0.0) AS ?angleclock)
        # Extract the connectivity node for each termina, and find the nominal voltage from the connectivity node
        ?terminal cim:Terminal.ConnectivityNode ?con_node .
        ?con_node cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.BaseVoltage/cim:BaseVoltage.nominalVoltage ?un ;
                  cim:IdentifiedObject.mRID ?connectivity_node_1 .
        # Optionally extract active power limits
        OPTIONAL {
          ?_lim a cim:ActivePowerLimit ;
                cim:OperationalLimit.OperationalLimitSet/cim:OperationalLimitSet.Terminal ?terminal ;
                cim:IdentifiedObject.name '${rate}' ;
                cim:ActivePowerLimit.value ?rate .
        }
        OPTIONAL {
          ?p_transformer SN:Equipment.networkAnalysisEnable ?_network_analysis
        } .
        OPTIONAL {
          ?tap_changer cim:RatioTapChanger.TransformerEnd ?winding ;
                       cim:RatioTapChanger.stepVoltageIncrement ?inc ;
                       cim:TapChanger.neutralStep ?neutral_step ;
                       cim:TapChanger.normalStep ?normal_step
        } .
        BIND (COALESCE(?tap_changer, <http://non-existing-tap-changer>) AS ?ratio_tap_changer)
      }
    }
  }
  ?terminal cim:ACDCTerminal.connected ?connected .
  OPTIONAL {
    ?winding ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?in_service
  } .
  OPTIONAL {
    ?ratio_tap_changer cim:TapChanger.step ?ssh_step
  } .
  BIND (COALESCE(?ssh_step, ?normal_step) AS ?step)
  BIND (IF(BOUND(?inc),1 + (xsd:integer(STR(?step)) - xsd:integer(STR(?neutral_step))) * xsd:double(STR(?inc)) / 100.0,1.0) AS ?tau)
  BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
  FILTER (?network_analysis)
  # Assign status flag to the transformer. The first that exists is used
  # 1) in_service flag on the transformer
  # 2) Connected flag for the terminal
  BIND (COALESCE(?in_service, ?connected) AS ?status)
  BIND (xsd:double(STR(?un)) * ?tau / xsd:double(STR(?ubase)) AS ?ratio)
  BIND (xsd:double(30.0) * ?angleclock AS ?angle)
}
```

# transformer_center_nodes.sparql

## SPARQL

```sparql
# Name: Transformer center nodes
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX entsoeSecretariat: <http://entsoe.eu/Secretariat/ProfileExtension/1#>
SELECT ?node ?busname (?container_name AS ?substation) ?un ?base_voltage_mrid (?container_mrid AS ?substation_mrid) ?bidzone ?island ( False as ?is_swing_bus) ?connectivity_node (?un AS ?sv_voltage) WHERE {
  OPTIONAL {
    ?con_node cim:ConnectivityNode.TopologicalNode ?top_node .
    ?top_node ^cim:TopologicalIsland.TopologicalNodes/cim:IdentifiedObject.name ?island_name
  } .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?p_transformer cim:IdentifiedObject.mRID ?node ;
                   cim:IdentifiedObject.name ?busname ;
                   cim:Equipment.EquipmentContainer ?container .
    ?winding cim:TransformerEnd.endNumber 1 ;
             cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
             cim:TransformerEnd.Terminal ?terminal .
    ?terminal cim:Terminal.ConnectivityNode ?con_node .
    ?con_node cim:IdentifiedObject.mRID ?connectivity_node ;
              cim:ConnectivityNode.ConnectivityNodeContainer/cim:VoltageLevel.BaseVoltage ?base_voltage .
    ?container cim:IdentifiedObject.mRID ?container_mrid ;
               cim:IdentifiedObject.name ?container_name .
    ?container SN:Substation.MarketDeliveryPoint/SN:MarketDeliveryPoint.BiddingArea/entsoeSecretariat:IdentifiedObject.energyIdentCodeEIC ?bidzone
    OPTIONAL {
      ?p_transformer SN:Equipment.networkAnalysisEnable ?_network_analysis
    }
    ?base_voltage cim:IdentifiedObject.mRID ?base_voltage_mrid ;
                  cim:BaseVoltage.nominalVoltage ?un
  }
  FILTER (?network_analysis)
  BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
  BIND (COALESCE(?island_name, "Unknown") AS ?island)
}
```

# transformer_winding_angle.sparql

## SPARQL

```sparql
# Name: Winding transformer angle
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?mrid ?angle WHERE {
  ?tap_changer cim:TapChanger.step ?ssh_position .
  OPTIONAL {
    ?tap_changer ^cim:SvTapStep.TapChanger/cim:SvTapStep.position ?sv_position
  } .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?tap_changer cim:PhaseTapChangerLinear.stepPhaseShiftIncrement ?inc ;
                 cim:TapChanger.neutralStep ?neutralstep ;
                 ^cim:TransformerEnd.PhaseTapChanger/cim:IdentifiedObject.mRID ?mrid .
  }
  BIND (COALESCE(?sv_position, ?ssh_position) AS ?position)
  BIND ((xsd:double(STR(?position)) - xsd:double(STR(?neutralstep))) * xsd:double(STR(?inc)) AS ?angle)
}
```

# transformer_windings.sparql

## SPARQL

```sparql
# Name: Transformer Windings
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?mrid ?end_number ?w_mrid WHERE {
  ?power_transformer a cim:PowerTransformer ;
                     cim:IdentifiedObject.mRID ?mrid .
  ?winding cim:IdentifiedObject.mRID ?w_mrid ;
           cim:PowerTransformerEnd.PowerTransformer ?power_transformer ;
           cim:TransformerEnd.endNumber ?end_number
}
```

# transformers.sparql

## SPARQL

```sparql
# Name: Transformers
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?name ?p_mrid ?w_mrid ?end_number ?un ?t_mrid ?r ?x ?rate WHERE {
  # Extract mRID for each power transformer
  ?p_transformer a cim:PowerTransformer ;
                 cim:IdentifiedObject.mRID ?p_mrid ;
                 cim:Equipment.EquipmentContainer/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
  ?winding cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
           cim:PowerTransformerEnd.ratedU ?un ;
           cim:PowerTransformerEnd.r ?r ;
           cim:PowerTransformerEnd.x ?x ;
           cim:IdentifiedObject.mRID ?w_mrid ;
           cim:IdentifiedObject.name ?name ;
           cim:TransformerEnd.endNumber ?end_number ;
           cim:TransformerEnd.Terminal/cim:IdentifiedObject.mRID ?t_mrid ;
  FILTER REGEX(?area,'${region}') .
  OPTIONAL {
    ?p_lim cim:OperationalLimit.OperationalLimitSet/cim:OperationalLimitSet.Equipment ?winding ;
           a cim:ActivePowerLimit ;
           cim:IdentifiedObject.name '${rate}' ;
           cim:ActivePowerLimit.value ?rate
  }
  OPTIONAL {
    ?p_transformer SN:Equipment.networkAnalysisEnable ?_analysis_enabled .
  }
  FILTER (?analysis_enabled)
  BIND (COALESCE(?_analysis_enabled, True) AS ?analysis_enabled)
}
```

# transformers_connected_to_converter.sparql

## SPARQL

```sparql
# Name: Transforers connected to converter
PREFIX ALG: <http://www.alstom.com/grid/CIM-schema-cim15-extension#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
# TODO: We probably need distinct since we get a hit on cim:VsConverter in SSH-profile and ALG:VoltageSourceConverter
# in EQ-repo. This was caused by correcting the ALG-namespace which lacked # at the end
SELECT DISTINCT ?mrid ?name ?t_mrid ?p_mrid WHERE {
  VALUES ?converter_type { cim:VsConverter cim:CsConverter cim:DCConvertUnit ALG:VoltageSourceConverter ALG:DCConverter }
  # Extract mRID for the converters
  ?converter a ?converter_type ;
             cim:IdentifiedObject.mRID ?mrid .
  # Extract mRID name for the power transformer associated with the converter
  ?p_transformer a cim:PowerTransformer ;
                 cim:IdentifiedObject.mRID ?p_mrid ;
                 cim:IdentifiedObject.aliasName ?name ;
                 cim:Equipment.EquipmentContainer/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area ;
                 ^cim:Terminal.ConductingEquipment/cim:Terminal.ConnectivityNode/^cim:Terminal.ConnectivityNode/cim:Terminal.ConductingEquipment ?converter .
  # Extract the mRID of the terminal associated with the first winding on each power transformer
  ?winding cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
           cim:TransformerEnd.endNumber 1 ;
           cim:TransformerEnd.Terminal/cim:IdentifiedObject.mRID ?t_mrid .
  FILTER REGEX(?area,'${region}')
  OPTIONAL {
    ?p_transformer SN:Equipment.networkAnalysisEnable ?_transformer_analysis_enabled .
  }
  OPTIONAL {
    ?converter SN:Equipment.networkAnalysisEnable ?_converter_analysis_enabled .
  }
  BIND (COALESCE(?_transformer_analysis_enabled, True) AS ?transformer_analysis_enabled)
  BIND (COALESCE(?_converter_analysis_enabled, True) AS ?converter_analysis_enabled)
  FILTER (?transformer_analysis_enabled)
  FILTER (?converter_analysis_enabled)
}
```

# type_mapper.sparql

## SPARQL

```sparql
# Name: Type mapper
PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX cims: <http://iec.ch/TC57/1999/rdf-schema-extensions-19990926#>
SELECT DISTINCT ?sparql_type ?range WHERE {
  {
    ?sparql_type ^rdfs:domain/cims:dataType ?range .
    ?range cims:stereotype "Primitive"
  }
  UNION {
    ?sparql_type ^rdfs:domain/cims:dataType ?_dtype .
    ?_dtype cims:stereotype "CIMDatatype" .
    ?_dtype_value rdfs:domain ?_dtype ;
                  rdfs:label "value"@en ;
                  cims:dataType ?range
  }
}
```

# wind_generating_units.sparql

## SPARQL

```sparql
# Name: Wind generating units
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
SELECT ?mrid ?name ?market_code ?station_group ?min_p ?max_p ?plant_mrid WHERE {
  ?wind_gen_unit a cim:WindGeneratingUnit ;
                 cim:IdentifiedObject.mRID ?mrid ;
                 cim:IdentifiedObject.name ?name ;
                 cim:GeneratingUnit.maxOperatingP ?max_p ;
                 cim:GeneratingUnit.minOperatingP ?min_p .
  OPTIONAL {
    ?wind_gen_unit SN:WindGeneratingUnit.WindPowerPlant/cim:IdentifiedObject.mRID ?plant_mrid ;
                   SN:GeneratingUnit.marketCode ?market_code ;
                   SN:GeneratingUnit.ScheduleResource/SN:ScheduleResource.marketCode ?station_group .
  }
  OPTIONAL {
    ?wind_gen_unit SN:Equipment.networkAnalysisEnable ?_network_analysis
  }
  FILTER (?network_analysis)
  BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
}
```

# winding.sparql

## SPARQL

```sparql
# Name: Windings
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?p_transformer (SUM(?_count) AS ?count) (MAX(?_name) AS ?name) (SUM(?in_service) AS ?nr_on) (SUM(xsd:double(STR(?sv_p))) AS ?p) WHERE {
  OPTIONAL {
    ?winding ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?_in_service .
  } .
  OPTIONAL {
    ?terminal cim:ACDCTerminal.connected ?_connected .
  }
  OPTIONAL {
    ?terminal ^cim:SvPowerFlow.Terminal/cim:SvPowerFlow.p ?_sv_p .
  }
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    ?winding cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
             cim:TransformerEnd.Terminal ?terminal .
    ?p_transformer cim:IdentifiedObject.name ?_name .
  }
  BIND (COALESCE(?_connected, 1) AS ?connected)
  BIND (IF(COALESCE(?_in_service, ?connected),1,0) AS ?in_service) .
  BIND (COALESCE(?_sv_p, xsd:double(0.0)) AS ?sv_p)
  BIND (1 AS ?_count)
}
GROUP BY ?p_transformer
```

# winding_loss.sparql

## SPARQL

```sparql
# Name: Transformer branches loss
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
PREFIX SN: <http://www.statnett.no/CIM-schema-cim15-extension#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?mrid (SUM(xsd:double(STR(?sv_p))) / SUM(?in_service) AS ?ploss_2) WHERE {
  ?terminal cim:ACDCTerminal.connected ?connected .
  OPTIONAL {
    ?terminal ^cim:SvPowerFlow.Terminal/cim:SvPowerFlow.p ?_sv_p .
  }
  OPTIONAL {
    ?winding ^cim:SvStatus.ConductingEquipment/cim:SvStatus.inService ?_in_service
  } .
  ?_eq_subject <http://entsoe.eu/CIM/EquipmentCore/3/1> ?eq_repo .
  SERVICE ?eq_repo {
    # Extract mRID and area for each power transformer
    ?winding cim:PowerTransformerEnd.PowerTransformer ?p_transformer ;
             cim:TransformerEnd.Terminal ?terminal .
    ?p_transformer cim:IdentifiedObject.mRID ?mrid ;
                   cim:Equipment.EquipmentContainer/cim:Substation.Region/cim:SubGeographicalRegion.Region/cim:IdentifiedObject.name ?area .
    FILTER (REGEX(?area,'.*'))
    OPTIONAL {
      ?p_transformer SN:Equipment.networkAnalysisEnable ?_network_analysis
    }
  }
  BIND (IF(COALESCE(?_in_service, ?connected),1,0) AS ?in_service) .
  BIND (COALESCE(?_sv_p, xsd:double(0.0)) AS ?sv_p)
  BIND (COALESCE(?_network_analysis, True) AS ?network_analysis)
  FILTER (?network_analysis)
}
GROUP BY ?mrid
```
